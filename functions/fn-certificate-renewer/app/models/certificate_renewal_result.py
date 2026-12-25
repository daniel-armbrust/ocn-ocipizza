#
# app/models/certificate_renewal_result.py
#

from datetime import datetime
from typing import Literal

from pydantic import BaseModel


class CertificateRenewalResult(BaseModel):
    """
    Resultado resumido da avaliação ou renovação do certificado.
    """

    status: Literal['created', 'renewed', 'skipped']
    certificate_name: str
    certificate_id: str
    secondary_certificate_id: str
    changed: bool
    message: str
    expires_at: datetime | None = None
