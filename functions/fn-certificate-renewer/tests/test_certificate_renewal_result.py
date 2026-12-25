# functions/fn-certificate-renewer/tests/test_certificate_renewal_result.py

from app.models.certificate_renewal_result import CertificateRenewalResult


def test_certificate_renewal_result_represents_skipped_operation():
    result = CertificateRenewalResult(
        status='skipped',
        certificate_name='ocipizza-public-tls',
        certificate_id='ocid1.certificate.primary',
        secondary_certificate_id='ocid1.certificate.secondary',
        changed=False,
        message='O certificado ainda está dentro da validade.'
    )

    assert result.status == 'skipped'
    assert result.changed is False
