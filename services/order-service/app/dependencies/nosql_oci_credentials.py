#
# dependencies/nosql_oci_credentials.py
#

from borneo.iam import SignatureProvider

from app.config.settings import settings


def get_nosql_oci_credentials(
    region: str | None = None,
) -> tuple[SignatureProvider, str]:
    """
    Obtém o provedor de autorização e a região para o Oracle NoSQL.

    O Oracle NoSQL utiliza o `SignatureProvider` do SDK Borneo, que é
    diferente do signer retornado pelo OCI Python SDK usado por outros
    serviços da aplicação.

    Args:
        region: Região explícita, usada pelos comandos de escrita quando
            necessário.

    Returns:
        Tupla com o provedor de autorização Borneo e a região efetiva.

    Raises:
        ValueError: Caso a autenticação seja inválida ou a região não possa
            ser determinada.
    """

    target_region = region

    # Utiliza o arquivo de configuração OCI para desenvolvimento local.
    if settings.oci_auth_mode == 'config_file':
        if not target_region and not settings.oci_region:
            raise ValueError(
                'OCI_REGION is required when NOSQL_PROVIDER is oci.'
            )

        if not settings.oci_config_file:
            raise ValueError(
                'OCI_CONFIG_FILE is required when OCI_AUTH_MODE '
                'is config_file.'
            )

        authorization_provider = SignatureProvider(
            config_file=settings.oci_config_file,
            profile_name=settings.oci_config_profile
        )

        target_region = target_region or settings.oci_region

    # Utiliza a identidade da Compute Instance sem armazenar credenciais.
    elif settings.oci_auth_mode == 'instance_principal':
        authorization_provider = (
            SignatureProvider.create_with_instance_principal()
        )

        target_region = (
            target_region or authorization_provider.get_region()
        )

        if not target_region:
            raise ValueError(
                'Unable to determine OCI region from Instance Principal.'
            )

    # Utiliza a identidade de um recurso OCI, como uma aplicação em container.
    elif settings.oci_auth_mode == 'resource_principal':
        authorization_provider = (
            SignatureProvider.create_with_resource_principal()
        )
        
        target_region = (
            target_region or authorization_provider.get_region()
        )

        if not target_region:
            raise ValueError(
                'Unable to determine OCI region from Resource Principal.'
            )

    else:
        raise ValueError(
            f'Unsupported OCI authentication mode: '
            f'{settings.oci_auth_mode}'
        )

    return authorization_provider, target_region
