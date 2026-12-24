#
# app/services/certificate_service.py
#

from datetime import datetime, timedelta, timezone
import logging
import re
from typing import Any

import oci

from cryptography import x509
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric import rsa
from cryptography.x509.oid import NameOID

from app.config.settings import Settings
from app.dependencies.oci_credentials import get_oci_credentials
from app.models.certificate_renewal_result import CertificateRenewalResult

from app.services.acme_account_service import (
    AcmeAccountService,
    get_acme_account_service
)

from app.services.acme_service import (
    AcmeService,
    get_acme_service
)

from app.services.dns_service import (
    DnsService,
    get_dns_service
)


logger = logging.getLogger(__name__)


class CertificateService:
    """Coordena o ciclo de vida do certificado no OCI Certificates."""

    def __init__(
            self,
            settings: Settings,
            oci_certificates_client: Any,
            acme_account_service: AcmeAccountService,
            acme_service: AcmeService,
            dns_service: DnsService
    ) -> None:
        """
        Inicializa o serviço com configurações e cliente OCI.

        Args:
            settings: Configurações validadas da Function.
            oci_certificates_client: Cliente do OCI Certificates injetado para
                permitir testes e evitar criação de clientes em cada operação.
            acme_account_service: Serviço responsável por obter e validar a
                conta ACME armazenada no OCI Vault.
            acme_service: Serviço responsável por criar a ordem ACME e seus
                desafios DNS-01.
            dns_service: Serviço responsável por publicar e remover os
                registros TXT temporários no OCI DNS.
        """

        self.settings = settings
        self.oci_certificates_client = oci_certificates_client
        self.acme_account_service = acme_account_service
        self.acme_service = acme_service
        self.dns_service = dns_service

    def renew(self) -> CertificateRenewalResult:
        """
        Executa o fluxo de criação, renovação ou manutenção do certificado.

        Quando não existe certificado elegível, a Function cria o primeiro.
        Quando o certificado ainda está válido, a operação é encerrada sem
        alteração. Quando a renovação é necessária, a Function atualiza o
        certificado. Se a exclusão estiver pendente, ela é cancelada antes da
        atualização para preservar o mesmo OCID.

        Returns:
            Resultado da criação, renovação ou manutenção do certificado.

        Raises:
            ValueError: Quando a configuração não possui domínio.
            RuntimeError: Quando há mais de um certificado elegível.
            acme.errors.Error: Quando o Let's Encrypt rejeita a emissão.
            oci.exceptions.ServiceError: Quando o OCI Certificates rejeita a
                criação ou atualização da versão.
        """

        # Sem domínio, não existe um certificado válido para solicitar.
        if not self.settings.certificate_domain.strip():
            raise ValueError('Um domínio deve ser configurado.')

        # Busca o certificado atual para avaliar sua validade e seu estado.
        certificate = self._find_certificate()

        # Na primeira execução, cria o certificado no OCI Certificates.
        if certificate is None:
            return self._create_certificate()

        # Preserva o certificado e seu OCID quando a exclusão foi agendada.
        if certificate.lifecycle_state == 'PENDING_DELETION':
            certificate = self._cancel_certificate_deletion(certificate)
            return self._renew_certificate(certificate)

        renewal_is_required = self._renewal_is_required(certificate)

        if not renewal_is_required:
            expires_at = getattr(certificate, 'time_of_expiry', None)

            return CertificateRenewalResult(
                status='skipped',
                certificate_name=self.settings.oci_certificate_name,
                changed=False,
                message='O certificado ainda está dentro da validade.',
                expires_at=expires_at
            )

        # O certificado ativo está na janela de renovação.
        return self._renew_certificate(certificate)

    def _create_certificate(self) -> CertificateRenewalResult:
        """
        Cria o primeiro certificado no OCI Certificates.

        Returns:
            Resultado da criação do certificado.

        Raises:
            acme.errors.Error: Quando o Let's Encrypt rejeita a emissão.
            oci.exceptions.ServiceError: Quando o OCI Certificates rejeita a
                criação do certificado.
        """

        return self._issue_certificate(None, 'created')

    def _renew_certificate(self, certificate: Any) -> CertificateRenewalResult:
        """
        Renova um certificado existente no OCI Certificates.

        Args:
            certificate: Certificado existente que precisa ser renovado.

        Returns:
            Resultado da renovação do certificado.

        Raises:
            acme.errors.Error: Quando o Let's Encrypt rejeita a emissão.
            oci.exceptions.ServiceError: Quando o OCI Certificates rejeita a
                atualização da versão.
        """

        return self._issue_certificate(certificate, 'renewed')

    def _cancel_certificate_deletion(self, certificate: Any) -> Any:
        """
        Cancela a exclusão pendente e retorna o certificado restaurado.

        Args:
            certificate: Certificado que está no estado `PENDING_DELETION`.

        Returns:
            Certificado restaurado pelo OCI Certificates.

        Raises:
            RuntimeError: Quando o OCI não consegue cancelar a exclusão.
        """

        try:
            self.oci_certificates_client.cancel_certificate_deletion(
                certificate_id=certificate.id
            )
            response = self.oci_certificates_client.get_certificate(
                certificate_id=certificate.id
            )
        except oci.exceptions.ServiceError as error:
            # TODO: Enviar um e-mail quando o cancelamento da exclusão falhar.
            logger.exception(
                'Falha ao cancelar a exclusão pendente do certificado %s.',
                self.settings.oci_certificate_name
            )

            raise RuntimeError(
                'Não foi possível cancelar a exclusão pendente do certificado.'
            ) from error

        return response.data

    def _issue_certificate(
            self,
            current_certificate: Any | None,
            status: str
    ) -> CertificateRenewalResult:
        """
        Obtém o certificado via ACME e armazena sua versão no OCI Certificates.

        Args:
            current_certificate: Certificado existente que será atualizado ou
                `None` na primeira emissão.
            status: Status a retornar, `created` ou `renewed`.

        Returns:
            Resultado da criação ou renovação do certificado.

        Raises:
            oci.exceptions.ServiceError: Quando o OCI Certificates rejeita a
                criação ou atualização da versão.
            acme.errors.Error: Quando o Let's Encrypt rejeita a emissão.
        """

        # Obtém a conta ACME criada pelo Terraform e armazenada no OCI Vault
        # para autenticar esta execução no Let's Encrypt.
        account = self.acme_account_service.get_account()

        # Gera a chave privada e a CSR que identificarão o certificado TLS.
        certificate_key, csr_pem = self._create_csr()

        # Envia a CSR ao serviço ACME, cria a ordem e obtém o desafio DNS-01
        # associado ao domínio.
        order_context = self.acme_service.create_order(account, csr_pem)
        order_context['certificate_key'] = certificate_key
        challenge_records = []

        try:
            # Publica os TXT temporários na zona DNS pública do OCI e aguarda
            # sua propagação na Internet.
            challenge_records = self.dns_service.create_challenge_records(
                order_context['challenges']
            )

            # Aguarda os TXT serem resolvidos publicamente antes da validação.
            self.dns_service.wait_for_propagation(challenge_records)

            # Informa ao Let's Encrypt que os desafios estão prontos e aguarda
            # a confirmação do controle sobre o domínio.
            self.acme_service.validate_challenges(order_context)

            # Finaliza a ordem e obtém o certificado emitido.
            self.acme_service.finalize_order(order_context)

            # Cria o certificado inicial ou uma nova versão do certificado
            # existente, mantendo o mesmo OCID durante as renovações.
            certificate = self._publish_certificate(
                order_context,
                current_certificate
            )
        finally:
            # Remove os TXT criados mesmo quando uma etapa da emissão falha.
            if challenge_records:
                self.dns_service.remove_challenge_records(challenge_records)

        return CertificateRenewalResult(
            status=status,
            certificate_name=self.settings.oci_certificate_name,
            changed=True,
            message=(
                'Certificado criado no OCI Certificates.'
                if status == 'created'
                else 'Certificado renovado no OCI Certificates.'
            ),
            expires_at=getattr(certificate, 'time_of_expiry', None)
        )

    def _create_csr(self) -> tuple[bytes, bytes]:
        """
        Cria a chave privada e a CSR do certificado TLS.

        Returns:
            Chave privada PEM e CSR PEM do certificado solicitado.
        """

        # Gera a chave privada RSA que será armazenada com o certificado.
        certificate_key = rsa.generate_private_key(
            public_exponent=65537,
            key_size=2048
        )

        # Converte a chave para PEM, formato aceito pelo OCI Certificates.
        certificate_key_pem = certificate_key.private_bytes(
            encoding=serialization.Encoding.PEM,
            format=serialization.PrivateFormat.PKCS8,
            encryption_algorithm=serialization.NoEncryption()
        )

        # Usa o domínio configurado como identidade do certificado solicitado.
        domain = self.settings.certificate_domain

        # Define o domínio principal informado na CSR.
        subject = x509.Name([
            x509.NameAttribute(NameOID.COMMON_NAME, domain)
        ])

        # Inclui o domínio no SAN, extensão utilizada pelos navegadores para
        # validar o nome protegido pelo certificado.
        subject_alternative_names = x509.SubjectAlternativeName([
            x509.DNSName(domain)
        ])

        # Monta e assina a CSR com a chave privada recém-gerada.
        csr = (
            x509.CertificateSigningRequestBuilder()
            .subject_name(subject)
            .add_extension(
                subject_alternative_names,
                critical=False
            )
            .sign(certificate_key, hashes.SHA256())
        )

        # Retorna a chave privada PEM para o OCI Certificates e a CSR PEM para
        # solicitar a emissão ao serviço ACME.
        return certificate_key_pem, csr.public_bytes(serialization.Encoding.PEM)

    def _publish_certificate(
            self,
            order_context: dict[str, Any],
            current_certificate: Any | None
    ) -> Any:
        """
        Cria ou atualiza o certificado importado no OCI Certificates.

        Args:
            order_context: Contexto com o certificado ACME e sua chave privada.
            current_certificate: Certificado existente ou `None` para criação.

        Returns:
            Certificado retornado pelo OCI Certificates.

        Raises:
            ValueError: Quando a resposta ACME não contém uma cadeia PEM
                válida.
            oci.exceptions.ServiceError: Quando o OCI Certificates rejeita a
                operação.
        """

        fullchain_pem = getattr(order_context['order'], 'fullchain_pem', None)

        if not isinstance(fullchain_pem, str) or not fullchain_pem:
            raise ValueError(
                'A ordem ACME não contém o certificado emitido em PEM.'
            )

        certificate_pem, cert_chain_pem = self._split_certificate_chain(
            fullchain_pem
        )
        private_key_pem = order_context['certificate_key'].decode('utf-8')

        if current_certificate is None:
            certificate_config = (
                oci.certificates_management.models
                .CreateCertificateByImportingConfigDetails(
                    version_name=self._version_name(),
                    certificate_pem=certificate_pem,
                    cert_chain_pem=cert_chain_pem,
                    private_key_pem=private_key_pem
                )
            )
            details = oci.certificates_management.models.CreateCertificateDetails(
                name=self.settings.oci_certificate_name,
                compartment_id=self.settings.oci_compartment_id,
                certificate_config=certificate_config
            )
            response = self.oci_certificates_client.create_certificate(details)
        else:
            certificate_config = (
                oci.certificates_management.models
                .UpdateCertificateByImportingConfigDetails(
                    version_name=self._version_name(),
                    stage='CURRENT',
                    certificate_pem=certificate_pem,
                    cert_chain_pem=cert_chain_pem,
                    private_key_pem=private_key_pem
                )
            )
            details = oci.certificates_management.models.UpdateCertificateDetails(
                certificate_config=certificate_config
            )
            response = self.oci_certificates_client.update_certificate(
                current_certificate.id,
                details
            )

        return response.data

    def _split_certificate_chain(self, fullchain_pem: str) -> tuple[str, str]:
        """
        Separa o certificado final da cadeia PEM emitida pela ACME.

        Args:
            fullchain_pem: Cadeia completa retornada pelo Let's Encrypt.

        Returns:
            Certificado final e cadeia intermediária em PEM.

        Raises:
            ValueError: Quando a cadeia não contém certificado e intermediária.
        """

        certificates = re.findall(
            r'-----BEGIN CERTIFICATE-----.*?-----END CERTIFICATE-----',
            fullchain_pem,
            flags=re.DOTALL
        )

        if len(certificates) < 2:
            raise ValueError(
                'A cadeia ACME deve conter o certificado e pelo menos uma '
                'certificação intermediária.'
            )

        return certificates[0], '\n'.join(certificates[1:])

    def _version_name(self) -> str:
        """
        Gera um nome exclusivo para a nova versão do certificado.
        """

        return datetime.now(timezone.utc).strftime('acme-%Y%m%d%H%M%S')

    def _find_certificate(self) -> Any | None:
        """
        Localiza e retorna, pelo nome configurado, o certificado ativo ou com
        exclusão pendente no serviço OCI Certificates.

        Returns:
            Certificado ativo ou com exclusão pendente, ou `None` quando não
            existir.

        Raises:
            RuntimeError: Quando a consulta falha ou mais de um certificado
                elegível é encontrado.
        """

        # Consulta os certificados do compartment pelo nome configurado.
        try:
            response = self.oci_certificates_client.list_certificates(
                compartment_id=self.settings.oci_compartment_id,
                name=self.settings.oci_certificate_name
            )
        except oci.exceptions.ServiceError as error:
            # TODO: Enviar um e-mail quando a consulta ao certificado falhar.
            logger.exception(
                'Falha ao consultar o certificado %s no OCI Certificates.',
                self.settings.oci_certificate_name
            )

            raise RuntimeError(
                'Não foi possível consultar o certificado no OCI Certificates.'
            ) from error

        # Constrói a lista com os certificados retornados pelo OCI que podem
        # ser atualizados ou restaurados antes da renovação.
        certificates = [
            certificate
            for certificate in response.data.items
            if certificate.lifecycle_state in {
                'ACTIVE',
                'PENDING_DELETION'
            }
        ]

        # Para o nome configurado, não é esperado existir mais de um
        # certificado elegível.
        # TODO: Enviar um e-mail de alerta quando houver mais de um certificado
        # elegível com o mesmo nome configurado.
        if len(certificates) > 1:
            raise RuntimeError(
                'Mais de um certificado elegível foi encontrado com o nome '
                f'{self.settings.oci_certificate_name}.'
            )

        # Retorna o certificado elegível ou None quando ele não existe.
        return certificates[0] if certificates else None

    def _renewal_is_required(self, certificate: Any) -> bool:
        """
        Determina se o certificado precisa ser emitido novamente.

        Args:
            certificate: Certificado retornado pelo OCI Certificates.

        Returns:
            `True` quando a renovação deve ser executada.
        """

        expires_at = getattr(certificate, 'time_of_expiry', None)

        if expires_at is None:
            return True

        if expires_at.tzinfo is None:
            expires_at = expires_at.replace(tzinfo=timezone.utc)

        renewal_deadline = datetime.now(timezone.utc) + timedelta(
            days=self.settings.renew_before_days
        )
        
        return expires_at <= renewal_deadline


def get_certificate_service(
        settings: Settings
) -> CertificateService:
    """
    Cria o serviço com as configurações e credenciais da Function.

    Args:
        settings: Configurações validadas da Function.

    Returns:
        Serviço configurado para consultar o OCI Certificates.

    Raises:
        RuntimeError: Quando o Resource Principal não está disponível.
    """

    config, signer = get_oci_credentials()

    oci_certificates_client = oci.certificates_management.CertificatesManagementClient(
        config=config,
        signer=signer
    )

    # Serviço que lê e valida a conta ACME armazenada no OCI Vault.
    acme_account_service = get_acme_account_service(settings)

    # Serviço que cria ordens ACME e calcula os desafios DNS-01.
    acme_service = get_acme_service(settings)

    # Serviço que publica, verifica e remove os registros TXT temporários.
    dns_service = get_dns_service(settings)

    return CertificateService(
        settings,
        oci_certificates_client,
        acme_account_service,
        acme_service,
        dns_service
    )
