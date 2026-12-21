#
# app/config/logging.py
#

import logging
import sys


def configure_logging(function_name: str, log_level: str) -> None:
    """
    Configura o logging da Function para saída no stdout.

    Args:
        function_name: Nome lógico usado para identificar a Function.
        log_level: Nível mínimo dos eventos registrados.
    """

    root_logger = logging.getLogger()
    root_logger.setLevel(log_level.upper())
    root_logger.handlers.clear()

    formatter = logging.Formatter(
        f'%(asctime)s %(levelname)s [{function_name}] %(name)s %(message)s'
    )

    stdout_handler = logging.StreamHandler(sys.stdout)
    stdout_handler.setFormatter(formatter)
    root_logger.addHandler(stdout_handler)
