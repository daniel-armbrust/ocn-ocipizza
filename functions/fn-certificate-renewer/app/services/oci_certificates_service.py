#
# app/services/oci_certificates_service.py
#

from datetime import datetime, timezone
import logging
import re
from typing import Any

import oci

from app.config.settings import Settings
from app.dependencies.oci_credentials import get_oci_credentials


logger = logging.getLogger(__name__)


class OciCertificatesService:
    """Gerencia um certificado regional no OCI Certificates."""

    def __init__(
            self,
            settings: Settings,
            oci_certificates_client: Any,
            certificate_name: str
    ) -> None:
        """
        Inicializa o serviço que gerencia um certificado regional.

        Args:
            settings: Configurações da Function, incluindo o compartment do
                OCI Certificates.
            oci_certificates_client: Cliente autenticado do OCI Certificates
                configurado para a região do certificado.
            certificate_name: Nome do certificado que será consultado e
                atualizado.
        """

        self.settings = settings
        self.oci_certificates_client = oci_certificates_client
        self.certificate_name = certificate_name

    def find(self) -> Any | None:
        """
        Localiza um certificado reutilizável ou escolhe um novo nome disponível.

        Returns:
            Certificado elegível ou `None` quando ele não existe.

        Raises:
            RuntimeError: Quando a consulta falha ou encontra duplicidade.
        """

        base_name = self.certificate_name

        try:
            response = oci.pagination.list_call_get_all_results(
                self.oci_certificates_client.list_certificates,
                compartment_id=self.settings.oci_compartment_id
            )
        except oci.exceptions.ServiceError as error:
            # TODO: Enviar um e-mail quando a consulta ao certificado falhar.
            logger.exception(
                'Falha ao consultar certificados no OCI Certificates.'
            )

            raise RuntimeError(
                'Não foi possível consultar certificados no OCI Certificates.'
            ) from error

        certificates_by_name = {
            certificate.name: certificate
            for certificate in response.data.items
            if certificate.name.startswith(base_name)
        }

        first_available_name = None

        for suffix in range(100):
            candidate_name = base_name if suffix == 0 else f'{base_name}-{suffix}'
            certificate = certificates_by_name.get(candidate_name)

            if certificate is None:
                if first_available_name is None:
                    first_available_name = candidate_name
                continue

            lifecycle_state = certificate.lifecycle_state

            if lifecycle_state == 'DELETED':
                # O OCI mantém nomes excluídos temporariamente; tente o próximo.
                continue

            if lifecycle_state not in {'ACTIVE', 'PENDING_DELETION'}:
                raise RuntimeError(
                    f'O certificado {candidate_name} está no estado '
                    f'{lifecycle_state}; aguarde a conclusão dessa operação.'
                )

            self.certificate_name = candidate_name
            return certificate

        if first_available_name is not None:
            self.certificate_name = first_available_name
            return None

        raise RuntimeError(
            f'Não há nomes disponíveis para o certificado {base_name}.'
        )

    def cancel_deletion(self, certificate: Any) -> Any:
        """
        Cancela uma exclusão pendente e retorna o certificado restaurado.

        Args:
            certificate: Certificado que está com exclusão pendente.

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
            # TODO: Enviar um e-mail quando o cancelamento falhar.
            logger.exception(
                'Falha ao cancelar a exclusão pendente do certificado %s.',
                self.certificate_name
            )

            raise RuntimeError(
                'Não foi possível cancelar a exclusão pendente do certificado.'
            ) from error

        return response.data

    def publish(
            self,
            order_context: dict[str, Any],
            current_certificate: Any | None
    ) -> Any:
        """
        Cria ou atualiza o certificado importado com a cadeia ACME.

        Args:
            order_context: Contexto com a cadeia ACME e a chave privada.
            current_certificate: Certificado atual ou `None` para criação.

        Returns:
            Certificado retornado pelo OCI Certificates.

        Raises:
            ValueError: Quando a ordem ACME não contém uma cadeia PEM válida.
            oci.exceptions.ServiceError: Quando o OCI rejeita a operação.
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
                name=self.certificate_name,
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

    @staticmethod
    def _split_certificate_chain(fullchain_pem: str) -> tuple[str, str]:
        """
        Separa o certificado final da cadeia intermediária PEM.

        Args:
            fullchain_pem: Conteúdo PEM emitido pelo Let's Encrypt, contendo
                o certificado do domínio e os certificados intermediários.

        Returns:
            Tupla com o certificado do domínio e a cadeia intermediária em PEM.

        Raises:
            ValueError: Quando o conteúdo não contém o certificado do domínio
                e pelo menos um certificado intermediário.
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

    @staticmethod
    def _version_name() -> str:
        """Gera um nome exclusivo para a nova versão do certificado."""

        return datetime.now(timezone.utc).strftime('acme-%Y%m%d%H%M%S')


def get_oci_certificates_service(
        settings: Settings,
        certificate_name: str,
        region: str | None = None
) -> OciCertificatesService:
    """
    Cria o serviço responsável por gerenciar um certificado no OCI Certificates.

    Args:
        settings: Configurações da Function.
        certificate_name: Nome do certificado gerenciado.
        region: Região do certificado. Quando ausente, usa a região principal.

    Returns:
        Serviço configurado para consultar e publicar o certificado.
    """

    config, signer = get_oci_credentials()

    if region:
        config = dict(config)
        config['region'] = region

    oci_certificates_client = (
        oci.certificates_management.CertificatesManagementClient(
            config=config,
            signer=signer
        )
    )

    return OciCertificatesService(
        settings,
        oci_certificates_client,
        certificate_name
    )
