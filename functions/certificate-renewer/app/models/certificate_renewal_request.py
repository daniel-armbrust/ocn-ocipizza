from pydantic import BaseModel, ConfigDict


class CertificateRenewalRequest(BaseModel):
    """Representa os dados enviados para solicitar uma renovação."""

    # Rejeita campos desconhecidos para evitar erros de digitação silenciosos.
    model_config = ConfigDict(extra='forbid')

    # Quando true, solicita uma emissão mesmo que o certificado ainda seja válido.
    force: bool = False
