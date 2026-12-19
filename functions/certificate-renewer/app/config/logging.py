"""Configuração de logs da Function certificate-renewer."""

import logging
import sys


class FunctionNameFilter(logging.Filter):
    """Adiciona o nome da Function a cada registro de log."""

    def __init__(self, function_name: str) -> None:
        """Inicializa o filtro com o nome que será exibido nos logs.

        Args:
            function_name: Nome lógico da Function no OCI Functions.
        """

        super().__init__()
        self.function_name = function_name

    def filter(self, record: logging.LogRecord) -> bool:
        """Inclui o nome da Function no registro atual.

        Args:
            record: Registro produzido pelo módulo `logging`.

        Returns:
            Sempre `True`, permitindo a emissão do registro.
        """

        record.function_name = self.function_name

        return True


def configure_logging(function_name: str, log_level: str) -> None:
    """Configura o logging da Function para saída no stdout.

    Args:
        function_name: Nome lógico usado para identificar a Function.
        log_level: Nível mínimo dos eventos registrados.
    """

    root_logger = logging.getLogger()
    root_logger.setLevel(log_level.upper())
    root_logger.handlers.clear()

    formatter = logging.Formatter(
        '%(asctime)s %(levelname)s [%(function_name)s] %(name)s %(message)s'
    )
    
    stdout_handler = logging.StreamHandler(sys.stdout)
    stdout_handler.setFormatter(formatter)
    stdout_handler.addFilter(FunctionNameFilter(function_name))
    root_logger.addHandler(stdout_handler)
