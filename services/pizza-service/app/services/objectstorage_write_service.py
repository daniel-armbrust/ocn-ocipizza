#
# services/objectstorage_write_service.py
#

from functools import lru_cache
from io import BytesIO

from app.config.settings import settings

from app.dependencies.objectstorage import (
    create_minio_client,
    create_oci_objectstorage_client,
)


class ObjectStorageWriteService:
    """Serviço responsável pelas escritas no bucket primário."""

    def __init__(self) -> None:
        """
        Inicializa o cliente de escrita do provider configurado.

        Raises:
            ValueError: Caso o provider ou a região de escrita estejam
                configurados incorretamente.
        """

        self.bucket = settings.objectstorage_bucket
        self.namespace = None
        self.region = None

        if settings.objectstorage_provider == 'minio':
            self.client = create_minio_client()
            return

        if settings.objectstorage_provider == 'oci':
            if not settings.objectstorage_write_region:
                raise ValueError(
                    'OBJECTSTORAGE_WRITE_REGION is required when '
                    'OBJECTSTORAGE_PROVIDER is oci.'
                )

            self.client, self.namespace, self.region = (
                create_oci_objectstorage_client(
                    region=settings.objectstorage_write_region
                )
            )

            return

        raise ValueError(
            'Unsupported Object Storage provider: '
            f'{settings.objectstorage_provider}'
        )

    def upload_object(self,
                      object_name: str,
                      data: bytes,
                      content_type: str) -> None:
        """
        Envia uma imagem para o bucket primário de escrita.

        Args:
            object_name: Nome utilizado para identificar o objeto.
            data: Conteúdo binário da imagem.
            content_type: Tipo MIME da imagem.

        Raises:
            ValueError: Quando o conteúdo informado não for uma imagem.
        """

        if not content_type.startswith('image/'):
            raise ValueError('Object content type must be an image.')

        if settings.objectstorage_provider == 'minio':
            self.client.put_object(
                bucket_name=self.bucket,
                object_name=object_name,
                data=BytesIO(data),
                length=len(data),
                content_type=content_type
            )

            return

        self.client.put_object(
            namespace_name=self.namespace,
            bucket_name=self.bucket,
            object_name=object_name,
            put_object_body=data,
            content_type=content_type
        )

    def delete_object(self, object_name: str) -> None:
        """
        Remove um objeto do bucket primário de escrita.

        Args:
            object_name: Nome do objeto que será removido.
        """

        if settings.objectstorage_provider == 'minio':
            self.client.remove_object(self.bucket, object_name)
            return

        self.client.delete_object(
            namespace_name=self.namespace,
            bucket_name=self.bucket,
            object_name=object_name
        )


@lru_cache
def get_objectstorage_write_service() -> ObjectStorageWriteService:
    """Fornece o serviço de escrita no bucket primário."""

    return ObjectStorageWriteService()
