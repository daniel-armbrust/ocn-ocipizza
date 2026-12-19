import io
import json
import logging
from typing import Any

from fdk import response
from pydantic import ValidationError

from app.config.logging import configure_logging
from app.config.settings import get_settings
from app.models.certificate_renewal_request import CertificateRenewalRequest
from app.services.certificate_service import CertificateService


logger = logging.getLogger(__name__)


def _read_request(data: io.BytesIO | None) -> CertificateRenewalRequest:
    """Lê o JSON enviado pelo chamador e valida seu conteúdo.

    Args:
        data: Corpo da requisição recebido pelo OCI Functions FDK.

    Returns:
        Dados validados para a renovação do certificado.

    Raises:
        json.JSONDecodeError: Quando o corpo não contém JSON válido.
        pydantic.ValidationError: Quando o JSON não segue o contrato esperado.
        ValueError: Quando o JSON não representa um objeto.
    """

    # Uma chamada sem conteúdo executa o fluxo normal de renovação.
    if data is None:
        return CertificateRenewalRequest()

    raw_body = data.getvalue()

    if not raw_body.strip():
        return CertificateRenewalRequest()

    payload = json.loads(raw_body)

    if not isinstance(payload, dict):
        raise ValueError('O payload deve ser um objeto JSON.')

    return CertificateRenewalRequest.model_validate(payload)


def _json_response(
    ctx: Any,
    payload: dict[str, Any],
    status_code: int = 200
) -> response.Response:
    """Transforma o resultado em uma resposta JSON para o chamador.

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


def handler(ctx: Any, data: io.BytesIO | None = None) -> response.Response:
    """Recebe a chamada e coordena a emissão ou renovação do certificado.

    Args:
        ctx: Contexto da invocação fornecido pelo OCI Functions FDK.
        data: Corpo JSON opcional enviado pelo chamador.

    Returns:
        Resposta JSON com o resultado do processamento.

    Raises:
        Exception: Repropaga falhas de configuração ou dos serviços externos
            para que a invocação seja marcada como malsucedida.
    """

    # Primeiro, verifica se os dados enviados estão no formato esperado.
    try:
        invocation = _read_request(data)
    except (json.JSONDecodeError, ValidationError, ValueError) as error:
        logger.warning('Payload inválido recebido pela Function: %s', error)

        return _json_response(
            ctx,
            {
                'status': 'invalid_request',
                'message': 'O payload da invocação é inválido.'
            },
            status_code=400
        )

    # As configurações vêm das variáveis definidas no OCI Functions.
    settings = get_settings()
    configure_logging(settings.function_name, settings.log_level)

    logger.info(
        'Iniciando certificate-renewer para %s no ambiente %s.',
        settings.oci_certificate_name,
        settings.function_env
    )

    # O serviço concentra o trabalho com Let's Encrypt, DNS e OCI Certificates.
    try:
        renewal_result = CertificateService.from_settings(settings).renew(
            force=invocation.force
        )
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
