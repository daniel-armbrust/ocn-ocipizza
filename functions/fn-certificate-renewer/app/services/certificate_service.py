#
# app/services/certificate_service.py
#

from datetime import datetime, timedelta, timezone
from typing import Any

from cryptography import x509
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric import rsa
from cryptography.x509.oid import NameOID

from app.config.settings import Settings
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

from app.services.oci_certificates_service import (
    OciCertificatesService,
    get_oci_certificates_service
)


class CertificateService:
    """Coordena o ciclo de vida do certificado no OCI Certificates."""

    def __init__(
            self,
            settings: Settings,
            certificate_store: OciCertificatesService,
            acme_account_service: AcmeAccountService,
            acme_service: AcmeService,
            dns_service: DnsService,
            secondary_certificate_store: OciCertificatesService
    ) -> None:
        """
        Inicializa o serviço com configurações e cliente OCI.

        Args:
            settings: Configurações validadas da Function.
            certificate_store: Serviço que gerencia o certificado primário.
            acme_account_service: Serviço responsável por obter e validar a
                conta ACME armazenada no OCI Vault.
            acme_service: Serviço responsável por criar a ordem ACME e seus
                desafios DNS-01.
            dns_service: Serviço responsável por publicar e remover os
                registros TXT temporários no OCI DNS.
            secondary_certificate_store: Serviço que gerencia o certificado
                equivalente na segunda região.
        """

        self.settings = settings
        self.certificate_store = certificate_store
        self.acme_account_service = acme_account_service
        self.acme_service = acme_service
        self.dns_service = dns_service
        self.secondary_certificate_store = secondary_certificate_store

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

        # Busca os certificados regionais para avaliar validade e estado.
        certificate = self.certificate_store.find()
        secondary_certificate = self.secondary_certificate_store.find()

        force_renewal = False

        # Preserva os certificados e seus OCIDs quando a exclusão foi agendada.
        if (certificate is not None) and (certificate.lifecycle_state == 'PENDING_DELETION'):
            certificate = self.certificate_store.cancel_deletion(certificate)
            force_renewal = True

        if (secondary_certificate is not None) and (secondary_certificate.lifecycle_state == 'PENDING_DELETION'):
            secondary_certificate = self.secondary_certificate_store.cancel_deletion(secondary_certificate)
            force_renewal = True

        # Na primeira execução, cria os certificados regionais.
        if certificate is None and secondary_certificate is None:
            return self._create_certificate()

        renewal_is_required = (
            force_renewal
            or certificate is None
            or secondary_certificate is None
            or self._renewal_is_required(certificate)
            or (
                secondary_certificate is not None
                and self._renewal_is_required(secondary_certificate)
            )
        )

        if not renewal_is_required:
            expires_at = self._certificate_expiry(certificate)

            return CertificateRenewalResult(
                status='skipped',
                certificate_name=self.certificate_store.certificate_name,
                certificate_id=certificate.id,
                secondary_certificate_id=secondary_certificate.id,
                changed=False,
                message='O certificado ainda está dentro da validade.',
                expires_at=expires_at
            )

        # Pelo menos um certificado está na janela de renovação ou ausente.
        return self._renew_certificate(certificate, secondary_certificate)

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

    def _renew_certificate(
            self,
            certificate: Any | None,
            secondary_certificate: Any | None = None
    ) -> CertificateRenewalResult:
        """
        Renova um certificado existente no OCI Certificates.

        Args:
            certificate: Certificado primário existente ou `None` quando ele
                precisa ser criado.
            secondary_certificate: Certificado da segunda região, quando
                configurado.

        Returns:
            Resultado da renovação do certificado.

        Raises:
            acme.errors.Error: Quando o Let's Encrypt rejeita a emissão.
            oci.exceptions.ServiceError: Quando o OCI Certificates rejeita a
                atualização da versão.
        """

        return self._issue_certificate(certificate, 'renewed', secondary_certificate)

    def _issue_certificate(
            self,
            current_certificate: Any | None,
            status: str,
            secondary_certificate: Any | None = None
    ) -> CertificateRenewalResult:
        """
        Obtém o certificado via ACME e armazena sua versão no OCI Certificates.

        Args:
            current_certificate: Certificado existente que será atualizado ou
                `None` na primeira emissão.
            status: Status a retornar, `created` ou `renewed`.
            secondary_certificate: Certificado equivalente da segunda região.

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
            certificate = self.certificate_store.publish(
                order_context,
                current_certificate
            )

            secondary_certificate = self.secondary_certificate_store.publish(
                order_context,
                secondary_certificate
            )
        finally:
            # Remove os TXT criados mesmo quando uma etapa da emissão falha.
            if challenge_records:
                self.dns_service.remove_challenge_records(challenge_records)

        return CertificateRenewalResult(
            status=status,
            certificate_name=self.certificate_store.certificate_name,
            certificate_id=certificate.id,
            secondary_certificate_id=secondary_certificate.id,
            changed=True,
            message=(
                'Certificado criado no OCI Certificates.'
                if status == 'created'
                else 'Certificado renovado no OCI Certificates.'
            ),
            expires_at=self._certificate_expiry(certificate)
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

    def _renewal_is_required(self, certificate: Any) -> bool:
        """
        Determina se o certificado precisa ser emitido novamente.

        Args:
            certificate: Certificado retornado pelo OCI Certificates.

        Returns:
            `True` quando a renovação deve ser executada.
        """

        expires_at = self._certificate_expiry(certificate)

        if expires_at is None:
            return True

        if expires_at.tzinfo is None:
            expires_at = expires_at.replace(tzinfo=timezone.utc)

        renewal_deadline = datetime.now(timezone.utc) + timedelta(
            days=self.settings.renew_before_days
        )

        return expires_at <= renewal_deadline

    @staticmethod
    def _certificate_expiry(certificate: Any) -> Any | None:
        """
        Retorna a data de expiração informada pelo resumo do OCI Certificates.

        A operação `list_certificates` retorna a validade dentro de
        `current_version_summary.validity`, enquanto uma resposta detalhada
        pode expor a data diretamente. Os dois formatos são aceitos para que
        a decisão de renovação seja consistente.

        Args:
            certificate: Resumo ou recurso detalhado do certificado.

        Returns:
            Data de expiração ou `None` quando o OCI não a informa.
        """

        expires_at = getattr(certificate, 'time_of_expiry', None)

        if expires_at is not None:
            return expires_at

        version_summary = getattr(
            certificate,
            'current_version_summary',
            None
        )
        
        validity = getattr(version_summary, 'validity', None)

        return getattr(
            validity,
            'time_of_validity_not_after',
            None
        )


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

    # O serviço principal gerencia o certificado na região em que a Function
    # está sendo executada.
    certificate_store = get_oci_certificates_service(
        settings,
        settings.oci_certificate_name
    )

    # Cria o serviço que gerencia o certificado na região secundária.
    secondary_certificate_store = get_oci_certificates_service(
        settings,
        settings.oci_secondary_certificate_name,
        settings.oci_secondary_region
    )

    # Serviço que lê e valida a conta ACME armazenada no OCI Vault.
    acme_account_service = get_acme_account_service(settings)

    # Serviço que cria ordens ACME e calcula os desafios DNS-01.
    acme_service = get_acme_service(settings)

    # Serviço que publica, verifica e remove os registros TXT temporários.
    dns_service = get_dns_service(settings)

    return CertificateService(
        settings,
        certificate_store,
        acme_account_service,
        acme_service,
        dns_service,
        secondary_certificate_store
    )
