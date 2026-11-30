from app.servicios.recaptcha import verify_recaptcha


def test_recaptcha_desactivado_no_lanza_error():
    assert verify_recaptcha("") is None
    assert verify_recaptcha("cualquier-token") is None
