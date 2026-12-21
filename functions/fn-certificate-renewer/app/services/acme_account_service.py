#
# app/services/acme_account_service.py
#

import base64
import json
import logging
from typing import Any

import oci

from app.config.settings import Settings
from app.dependencies.oci_credentials import get_oci_credentials


logger = logging.getLogger(__name__)


class AcmeAccountService:
    """Gerência dados da conta ACME armazenada no OCI Vault."""

    def __init__(
            self,
            settings: Settings,
            oci_secrets_client: Any
    ) -> None:
        """
        Inicializa o serviço com as configurações e cliente OCI.

        Args:
            settings: Configurações validadas da Function.
            oci_secrets_client: Cliente do OCI Vault injetado para permitir
                testes sem acessar o serviço externo.
        """

        self.settings = settings
        self.oci_secrets_client = oci_secrets_client

    def get_account(self) -> dict[str, str]:
        """
        Retorna os dados da conta ACME armazenados no Secret.

        Returns:
            Dicionário com a URL do serviço ACME em `directory_url` e a chave
            privada PEM em `private_key_pem`.

        Raises:
            ValueError: Quando o Secret está vazio, inválido ou pertence a
                outra URL do serviço ACME.
            RuntimeError: Quando o OCI Vault não pode ser consultado.
        """

        try:
            response = self.oci_secrets_client.get_secret_bundle(
                secret_id=self.settings.oci_acme_account_secret_id,
                stage='CURRENT'
            )
        except oci.exceptions.ServiceError as error:
            # TODO: Enviar um e-mail quando a consulta à conta ACME falhar.
            logger.exception(
                'Falha ao consultar a conta ACME no OCI Vault.'
            )
            
            raise RuntimeError(
                'Não foi possível consultar a conta ACME no OCI Vault.'
            ) from error

        # Obtém o conteúdo Base64 armazenado no OCI Secret referente à conta
        # ACME.
        encoded_content = response.data.secret_bundle_content.content

        # Decodifica o JSON da conta e confirma a presença da chave privada e
        # da URL do serviço ACME.
        account = self._decode_account(encoded_content)

        # Impede o uso de uma conta de staging no ambiente de produção e
        # vice-versa.
        self._validate_directory(account['directory_url'])

        return account

    def _decode_account(self, encoded_content: str) -> dict[str, str]:
        """
        Decodifica e valida o documento JSON da conta ACME.

        Args:
            encoded_content: Conteúdo do Secret codificado em Base64.

        Returns:
            Dicionário contendo a URL do serviço ACME em `directory_url` e a
            chave privada PEM da conta em `private_key_pem`.

        Raises:
            ValueError: Quando o conteúdo não possui o formato esperado.
        """

        try:
            decoded_content = base64.b64decode(
                encoded_content,
                validate=True
            ).decode('utf-8')

            account = json.loads(decoded_content)
        except (ValueError, UnicodeDecodeError, json.JSONDecodeError) as error:
            raise ValueError(
                'O Secret da conta ACME não contém um JSON Base64 válido.'
            ) from error

        if not isinstance(account, dict):
            raise ValueError(
                'O conteúdo da conta ACME deve ser um objeto JSON.'
            )

        # `directory_url` identifica o ambiente ACME utilizado 
        # (staging ou produção).
        directory_url = account.get('directory_url')

        # `private_key_pem` é a chave usada para assinar as 
        # solicitações da conta ACME registrada.
        private_key_pem = account.get('private_key_pem')

        if not isinstance(directory_url, str) or not directory_url:
            raise ValueError(
                'A conta ACME não possui um directory_url válido.'
            )

        if not isinstance(private_key_pem, str) or not private_key_pem:
            raise ValueError(
                'A conta ACME não possui uma private_key_pem válida.'
            )

        return {
            'directory_url': directory_url,
            'private_key_pem': private_key_pem
        }

    def _validate_directory(self, directory_url: str) -> None:
        """
        Confirma que a conta pertence à URL do serviço ACME configurada.

        Args:
            directory_url: URL do serviço ACME armazenada no Secret da conta.

        Raises:
            ValueError: Quando a URL da conta difere da configurada na
                Function.
        """

        configured_url = str(self.settings.acme_directory_url)

        if directory_url != configured_url:
            raise ValueError(
                'A conta ACME armazenada não corresponde à URL do serviço '
                f'configurado: {configured_url}.'
            )


def get_acme_account_service(
        settings: Settings
) -> AcmeAccountService:
    """
    Monta o serviço conectado ao Secret da conta ACME.

    Args:
        settings: Configurações validadas da Function.

    Returns:
        Serviço configurado para ler a conta ACME no OCI Vault.

    Raises:
        RuntimeError: Quando o Resource Principal não está disponível.
    """

    config, signer = get_oci_credentials()

    oci_secrets_client = oci.secrets.SecretsClient(
        config=config,
        signer=signer
    )

    return AcmeAccountService(settings, oci_secrets_client)
