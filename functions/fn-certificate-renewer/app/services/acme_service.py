#
# app/services/acme_service.py
#

from datetime import datetime, timedelta
from typing import Any

import josepy

from acme import challenges
from acme import client
from acme import errors
from acme import messages

from cryptography import x509
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric import rsa
from cryptography.x509.oid import NameOID

from app.config.settings import Settings


class AcmeService:
    """Coordena a criação de ordens e desafios no serviço ACME."""

    def __init__(self, settings: Settings) -> None:
        """
        Inicializa o serviço com as configurações da Function.

        Args:
            settings: Configurações validadas da Function.
        """

        self.settings = settings

    def create_order(self, account: dict[str, str]) -> dict[str, Any]:
        """
        Cria uma ordem ACME para o domínio configurado.

        A chave da conta recebida do Vault é reutilizada para autenticar a
        solicitação. Uma nova chave é criada somente para o certificado TLS.

        Args:
            account: Dados retornados pelo `AcmeAccountService`.

        Returns:
            Contexto da ordem com o cliente ACME, a ordem, os desafios DNS-01,
            a CSR e a chave privada que será usada pelo certificado.

        Raises:
            ValueError: Quando a chave da conta não é uma chave RSA válida.
            acme.errors.Error: Quando o serviço ACME rejeita a solicitação.
        """

        # Cria o cliente ACME autenticado com a chave da conta do Vault.
        acme_client, account_key = self._create_client(account)

        # Gera uma chave exclusiva e a CSR que identificará o certificado TLS.
        certificate_key, csr_pem = self._create_csr()

        # Envia a CSR ao Let's Encrypt para criar a ordem do domínio.
        order = acme_client.new_order(csr_pem)

        # Seleciona um desafio DNS-01 para cada domínio da ordem.
        dns_challenges = self._get_dns_challenges(order, account_key)

        return {
            'client': acme_client,
            'order': order,
            'challenges': dns_challenges,
            'account_key': account_key,
            'certificate_key': certificate_key,
            'csr_pem': csr_pem
        }

    def validate_challenges(
            self,
            order_context: dict[str, Any]
    ) -> Any:
        """
        Envia as respostas DNS-01 e aguarda as autorizações ACME.

        Args:
            order_context: Contexto retornado por `create_order`.

        Returns:
            Ordem ACME com as autorizações validadas.

        Raises:
            acme.errors.ValidationError: Quando o Let's Encrypt rejeita algum
                desafio.
            acme.errors.TimeoutError: Quando as autorizações não são validadas
                dentro do prazo configurado.
        """

        acme_client = order_context['client']
        account_key = order_context['account_key']

        # Envia ao Let's Encrypt a resposta assinada de cada desafio DNS-01.
        for challenge_context in order_context['challenges']:
            challenge_body = challenge_context['challenge']
            challenge_response = challenge_body.chall.response(account_key)
            
            acme_client.answer_challenge(
                challenge_body,
                challenge_response
            )

        # Define o limite para o Let's Encrypt validar todas as autorizações.
        deadline = datetime.now() + timedelta(
            seconds=self.settings.dns_propagation_timeout_seconds
        )

        # Consulta o estado das autorizações até que sejam válidas ou expire o
        # prazo definido.
        validated_order = acme_client.poll_authorizations(
            order_context['order'],
            deadline
        )
        
        order_context['order'] = validated_order

        return validated_order

    def finalize_order(self, order_context: dict[str, Any]) -> Any:
        """
        Finaliza a ordem e obtém o certificado emitido pelo Let's Encrypt.

        Args:
            order_context: Contexto da ordem com as autorizações validadas.

        Returns:
            Ordem finalizada contendo o certificado completo em
            `fullchain_pem`.

        Raises:
            acme.errors.IssuanceError: Quando o Let's Encrypt não emite o
                certificado solicitado.
            acme.errors.TimeoutError: Quando a emissão não termina dentro do
                prazo configurado.
        """

        deadline = datetime.now() + timedelta(
            seconds=self.settings.dns_propagation_timeout_seconds
        )
        acme_client = order_context['client']

        # Envia a CSR da ordem validada e aguarda o certificado emitido.
        finalized_order = acme_client.finalize_order(
            order_context['order'],
            deadline
        )
        order_context['order'] = finalized_order

        return finalized_order

    def _create_client(
            self, 
            account: dict[str, str]
    ) -> tuple[client.ClientV2, josepy.JWKRSA]:
        """
        Inicializa o cliente ACME e carrega o endpoint configurado.

        A função prepara a chave para o formato JOSE, configura a rede para
        assinar as solicitações e consulta a URL do serviço ACME para carregar
        seus endpoints. O registro da conta ocorre posteriormente.

        Args:
            account: URL do serviço ACME e chave privada da conta.

        Returns:
            Cliente ACME autenticado e a chave usada pela conta.

        Raises:
            ValueError: Quando a chave armazenada não é uma chave RSA PEM.
            acme.errors.Error: Quando a conta não pode ser registrada ou
                recuperada pelo serviço ACME.
        """

        account_key = serialization.load_pem_private_key(
            account['private_key_pem'].encode('utf-8'),
            password=None
        )

        if not isinstance(account_key, rsa.RSAPrivateKey):
            raise ValueError(
                'A chave privada da conta ACME deve ser uma chave RSA.'
            )

        # Adapta a chave RSA para o formato JOSE exigido pelo protocolo ACME.
        account_jwk = josepy.JWKRSA(key=account_key)

        # Configura a rede para assinar as solicitações ACME com essa chave.
        network = client.ClientNetwork(
            account_jwk,
            user_agent=self.settings.function_name
        )

        # Carrega a URL do serviço ACME e cria o cliente para esse ambiente.
        acme_client = client.ClientV2.get_directory(
            account['directory_url'],
            network
        )

        # Registra a conta na primeira execução ou localiza a conta existente
        # quando a mesma chave já foi registrada no Let's Encrypt.
        registration = messages.NewRegistration.from_data(
            email=self.settings.acme_email,
            terms_of_service_agreed=True
        )

        # Tenta criar uma conta nova; se a chave já estiver registrada
        # no Let's Encrypt, o tratamento abaixo recupera e reutiliza 
        # essa conta existente.
        try:
            account_resource = acme_client.new_account(registration)
        except errors.ConflictError as error:
            existing_registration = messages.RegistrationResource(
                body=messages.Registration.from_data(
                    email=self.settings.acme_email,
                    terms_of_service_agreed=True
                ),
                uri=error.location
            )

            account_resource = acme_client.query_registration(
                existing_registration
            )

        acme_client.net.account = account_resource

        return acme_client, account_jwk

    def _create_csr(self) -> tuple[bytes, bytes]:
        """
        Cria a chave privada e a CSR do certificado TLS.

        Returns:
            Chave privada PEM e CSR PEM do certificado solicitado.
        """

        certificate_key = rsa.generate_private_key(
            public_exponent=65537,
            key_size=2048
        )

        certificate_key_pem = certificate_key.private_bytes(
            encoding=serialization.Encoding.PEM,
            format=serialization.PrivateFormat.PKCS8,
            encryption_algorithm=serialization.NoEncryption()
        )

        domain = self.settings.certificate_domain

        subject = x509.Name([
            x509.NameAttribute(NameOID.COMMON_NAME, domain)
        ])

        subject_alternative_names = x509.SubjectAlternativeName([
            x509.DNSName(domain)
        ])

        csr = (
            x509.CertificateSigningRequestBuilder()
            .subject_name(subject)
            .add_extension(
                subject_alternative_names,
                critical=False
            )
            .sign(certificate_key, hashes.SHA256())
        )

        return certificate_key_pem, csr.public_bytes(serialization.Encoding.PEM)

    def _get_dns_challenges(
            self,
            order: Any,
            account_key: josepy.JWKRSA
    ) -> list[dict[str, Any]]:
        """
        Seleciona o desafio DNS-01 e calcula seu valor TXT.

        Args:
            order: Ordem criada pelo cliente ACME.
            account_key: Chave usada para calcular as respostas dos desafios.

        Returns:
            Lista de desafios com nome do registro, valor TXT e objeto ACME.

        Raises:
            ValueError: Quando algum domínio não oferece desafio DNS-01.
        """

        dns_challenges: list[dict[str, Any]] = []

        for authorization in order.authorizations:
            dns_challenge = next(
                (
                    challenge_body
                    for challenge_body in authorization.body.challenges
                    if isinstance(challenge_body.chall, challenges.DNS01)
                ),
                None
            )

            if dns_challenge is None:
                domain = authorization.body.identifier.value
                raise ValueError(
                    f'Nenhum desafio DNS-01 foi oferecido para {domain}.'
                )

            domain = authorization.body.identifier.value
            
            dns_challenges.append({
                'domain': domain,
                'record_name': f'_acme-challenge.{domain}',
                'record_value': dns_challenge.validation(account_key),
                'challenge': dns_challenge,
                'authorization': authorization
            })

        return dns_challenges


def get_acme_service(settings: Settings) -> AcmeService:
    """
    Monta o serviço responsável pela comunicação com o Let's Encrypt.

    Args:
        settings: Configurações validadas da Function.

    Returns:
        Serviço ACME configurado para o ambiente selecionado.
    """

    return AcmeService(settings)
