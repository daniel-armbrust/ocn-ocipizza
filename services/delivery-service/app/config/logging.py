#
# config/logging.py
#

import logging
import sys
from datetime import datetime, timezone
from uuid import uuid4

from oci.loggingingestion import LoggingClient

from oci.loggingingestion.models import (
    LogEntry,
    LogEntryBatch,
    PutLogsDetails
)

from app.config.settings import settings
from app.dependencies.oci_credentials import get_oci_credentials


class OciLoggingHandler(logging.Handler):
    """
    Handler responsável por enviar logs da aplicação para o
    OCI Logging através da Logging Ingestion API.

    A autenticação utiliza o modo OCI configurado para o serviço.
    """

    def __init__(self, log_id: str, source: str) -> None:
        """
        Inicializa o handler OCI Logging.

        Args:
            log_id: OCID do Custom Log utilizado para ingestão.
            source: Identificação da origem das mensagens de log.

        Returns:
            None.

        Raises:
            Exception: Quando não é possível obter as credenciais OCI ou
                inicializar o cliente.
        """

        super().__init__()

        config, signer = get_oci_credentials()
        client_args = {'config': config}

        if signer is not None:
            client_args['signer'] = signer

        self.client = LoggingClient(**client_args)

        self.log_id = log_id
        self.source = source

    def emit(self, record: logging.LogRecord) -> None:
        """
        Envia uma mensagem de log para o OCI Logging.

        Args:
            record: Registro produzido pelo módulo `logging`.

        Returns:
            None.
        """

        try:
            message = self.format(record)

            now = datetime.now(timezone.utc)

            log_entry = LogEntry(
                data=message,
                id=str(uuid4()),
                time=now
            )

            log_entry_batch = LogEntryBatch(
                entries=[
                    log_entry,
                ],
                source=self.source,
                type='application',
                subject=record.name,
                defaultlogentrytime=now
            )

            put_logs_details = PutLogsDetails(
                specversion='1.0',
                log_entry_batches=[
                    log_entry_batch
                ]
            )

            self.client.put_logs(
                log_id=self.log_id,
                put_logs_details=put_logs_details
            )

        except Exception:
            # Delega a falha ao tratamento padrão do logging para impedir que
            # uma indisponibilidade do OCI interrompa a requisição principal.
            self.handleError(record)


def configure_logging() -> None:
    """
    Configura o logging global da aplicação.

    Os logs são sempre enviados para stdout. Fora do ambiente de
    desenvolvimento, também são enviados para o OCI Logging utilizando o
    modo de autenticação OCI configurado.

    Raises:
        ValueError: Caso o OCID do OCI Logging não esteja configurado
            em ambientes diferentes de desenvolvimento.

    Returns:
        None.
    """

    root_logger = logging.getLogger()
    root_logger.setLevel(settings.log_level.upper())
    root_logger.handlers.clear()

    formatter = logging.Formatter(
        '%(asctime)s %(levelname)s %(name)s %(message)s'
    )

    # O stdout permite que Docker, Kubernetes e ferramentas locais coletem os
    # logs independentemente do destino adicional configurado na OCI.
    stdout_handler = logging.StreamHandler(sys.stdout)
    stdout_handler.setFormatter(formatter)
    root_logger.addHandler(stdout_handler)

    if settings.app_env != 'development':
        if not settings.oci_log_id:
            raise ValueError(
                'OCI_LOG_ID is required outside development environment.'
            )

        oci_handler = OciLoggingHandler(
            log_id=settings.oci_log_id,
            source='delivery-service'
        )
        
        oci_handler.setFormatter(formatter)
        root_logger.addHandler(oci_handler)
