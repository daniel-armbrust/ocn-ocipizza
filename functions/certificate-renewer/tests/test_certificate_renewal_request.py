from app.models.certificate_renewal_request import CertificateRenewalRequest


def test_certificate_renewal_request_uses_default_force_value():
    request = CertificateRenewalRequest()

    assert request.force is False
