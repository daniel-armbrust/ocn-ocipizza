#
# services/objectstorage_read_service.py
#

from functools import lru_cache

from app.config.settings import settings

from app.dependencies.objectstorage import (
    create_minio_client,
    create_oci_objectstorage_client,
)


class ObjectStorageReadService:
    """Serviço responsável pela leitura regional dos objetos."""

    def __init__(self) -> None:
        """
        Inicializa o cliente de leitura do provider configurado.

        Raises:
            ValueError: Caso o provider não seja suportado ou esteja
                configurado incorretamente.
        """

        self.bucket = settings.objectstorage_bucket
        self.namespace = None
        self.region = None

        if settings.objectstorage_provider == 'minio':
            self.client = create_minio_client()
            return

        if settings.objectstorage_provider == 'oci':
            self.client, self.namespace, self.region = (
                create_oci_objectstorage_client()
            )
            return

        raise ValueError(
            'Unsupported Object Storage provider: '
            f'{settings.objectstorage_provider}'
        )

    def get_object(self, object_name: str) -> tuple[bytes, str]:
        """
        Obtém um objeto na região local do provider configurado.

        Args:
            object_name: Nome do objeto armazenado no bucket.

        Returns:
            Conteúdo binário do objeto e seu tipo MIME.

        Raises:
            ValueError: Caso o objeto armazenado não seja uma imagem.
        """

        if settings.objectstorage_provider == 'minio':
            response = self.client.get_object(
                bucket_name=self.bucket,
                object_name=object_name,
            )

            try:
                content = response.read()
                content_type = response.headers.get('Content-Type')
            finally:
                response.close()
                response.release_conn()
        else:
            response = self.client.get_object(
                namespace_name=self.namespace,
                bucket_name=self.bucket,
                object_name=object_name,
            )

            content = response.data.content
            content_type = response.headers.get('content-type')

        if not content_type or not content_type.startswith('image/'):
            raise ValueError('Stored object is not a valid image.')

        return content, content_type


@lru_cache
def get_objectstorage_read_service() -> ObjectStorageReadService:
    """Fornece o serviço regional de leitura do Object Storage."""

    return ObjectStorageReadService()
