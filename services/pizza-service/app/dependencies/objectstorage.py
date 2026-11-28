#
# dependencies/objectstorage.py
#

from urllib.parse import urlparse

import oci
from minio import Minio

from app.config.settings import settings
from app.dependencies.oci_credentials import get_oci_credentials


def create_minio_client() -> Minio:
    """
    Cria o cliente MinIO utilizado no desenvolvimento local.

    Returns:
        Cliente MinIO configurado.

    Raises:
        ValueError: Caso alguma configuração obrigatória não esteja definida.
    """

    if not settings.objectstorage_access_key:
        raise ValueError(
            'OBJECTSTORAGE_ACCESS_KEY is required when '
            'OBJECTSTORAGE_PROVIDER is minio.'
        )

    if not settings.objectstorage_secret_key:
        raise ValueError(
            'OBJECTSTORAGE_SECRET_KEY is required when '
            'OBJECTSTORAGE_PROVIDER is minio.'
        )

    if not settings.objectstorage_endpoint:
        raise ValueError(
            'OBJECTSTORAGE_ENDPOINT is required when '
            'OBJECTSTORAGE_PROVIDER is minio.'
        )

    endpoint = urlparse(settings.objectstorage_endpoint)

    return Minio(
        endpoint.netloc,
        access_key=settings.objectstorage_access_key,
        secret_key=settings.objectstorage_secret_key,
        secure=endpoint.scheme == 'https'
    )


def create_oci_objectstorage_client(
    region: str | None = None,
) -> tuple[oci.object_storage.ObjectStorageClient, str, str]:
    """
    Cria um cliente OCI Object Storage para a região informada.

    Quando a região não é fornecida, utiliza a região do signer. Com
    autenticação por arquivo de configuração, utiliza `OCI_REGION`.

    Args:
        region: Região que deverá ser utilizada pelo cliente.

    Returns:
        Cliente OCI, namespace da tenancy e região efetiva.

    Raises:
        ValueError: Caso não seja possível determinar a região.
    """

    config, signer = get_oci_credentials()
    resolved_region = region

    if not resolved_region:
        if signer is None:
            resolved_region = settings.oci_region
        else:
            resolved_region = getattr(signer, 'region', None)

    if not resolved_region:
        raise ValueError(
            'Unable to determine the OCI Object Storage region.'
        )

    client_config = {
        **config,
        'region': resolved_region
    }
    client_args = {
        'config': client_config
    }

    if signer is not None:
        client_args['signer'] = signer

    client = oci.object_storage.ObjectStorageClient(**client_args)
    namespace = client.get_namespace().data

    return client, namespace, resolved_region
