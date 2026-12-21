#
# app/func.py
#

import io
import json
import logging
from typing import Any

from fdk import response

from app.config.logging import configure_logging
from app.config.settings import get_settings
from app.services.certificate_service import get_certificate_service


logger = logging.getLogger(__name__)


def _json_response(
    ctx: Any,
    payload: dict[str, Any],
    status_code: int = 200
) -> response.Response:
    """
    Transforma o resultado em uma resposta JSON para o chamador.

    Args:
        ctx: Contexto da invocação fornecido pelo OCI Functions FDK.
        payload: Dados que serão serializados como JSON.
        status_code: Código HTTP da resposta.

    Returns:
        Resposta JSON pronta para ser devolvida pelo handler.
    """

    return response.Response(
        ctx,
        response_data=json.dumps(payload, ensure_ascii=False),
        headers={'Content-Type': 'application/json'},
        status_code=status_code
    )


def handler(ctx: Any, _data: io.BytesIO | None = None) -> response.Response:
    """
    Ponto de entrada chamado pelo OCI Functions durante cada invocação.

    O handler prepara a execução e delega a emissão ou renovação do certificado
    ao serviço responsável, sem concentrar nele as regras de negócio.

    Args:
        ctx: Contexto da invocação fornecido pelo OCI Functions FDK.
        _data: Parâmetro exigido pelo FDK e ignorado pela Function.

    Returns:
        Resposta JSON com o resultado do processamento.

    Raises:
        Exception: Repropaga falhas de configuração ou dos serviços externos
            para que a invocação seja marcada como malsucedida.
    """

    # As configurações vêm das variáveis definidas no OCI Functions.
    settings = get_settings()

    configure_logging(settings.function_name, settings.log_level)

    logger.info(
        'Iniciando %s para %s no ambiente %s.',
        settings.function_name,
        settings.oci_certificate_name,
        settings.function_env
    )

    try:
        renewal_result = get_certificate_service(settings).renew()
    except Exception:
        logger.exception(
            'Falha ao processar o certificado %s.',
            settings.oci_certificate_name
        )
        raise

    # A resposta informa se o certificado foi criado, renovado ou mantido.
    result_payload = renewal_result.model_dump(mode='json')

    logger.info(
        'Processamento do certificado %s concluído com status %s.',
        settings.oci_certificate_name,
        result_payload.get('status')
    )

    return _json_response(ctx, result_payload)
