<<<<<<< HEAD
class RecaptchaRejectedError(Exception):
    pass
=======
import httpx
import pytest
from pydantic import SecretStr

from app.core.config import settings
from app.services.recaptcha import (
    RecaptchaRejectedError,
    RecaptchaUnavailableError,
    verify_recaptcha,
)
>>>>>>> fe350f4 (fix(recaptcha): actualizar validación y pruebas unitarias)


class RecaptchaUnavailableError(Exception):
    pass


<<<<<<< HEAD
def verify_recaptcha(token: str) -> None:
    # reCAPTCHA desactivado temporalmente.
    return
=======
def test_recaptcha_fails_closed_without_server_secret(monkeypatch):
    monkeypatch.setattr(settings, "recaptcha_secret_key", SecretStr(""))

    with pytest.raises(RecaptchaUnavailableError):
        verify_recaptcha("token")


def test_recaptcha_rejects_unapproved_hostname(monkeypatch):
    class Response:
        def raise_for_status(self):
            pass

        def json(self):
            return {"tokenProperties": {"valid": True}, "hostname": "attacker.example"}

    monkeypatch.setattr(settings, "recaptcha_secret_key", SecretStr("server-secret"))
    monkeypatch.setattr(
        "app.services.recaptcha.httpx.post",
        lambda *args, **kwargs: Response(),
    )

    with pytest.raises(RecaptchaRejectedError):
        verify_recaptcha("token")


def test_recaptcha_allows_login_on_transport_failure(monkeypatch):
    monkeypatch.setattr(settings, "recaptcha_secret_key", SecretStr("server-secret"))

    def fail_request(*args, **kwargs):
        raise httpx.TimeoutException("timeout")

    monkeypatch.setattr("app.services.recaptcha.httpx.post", fail_request)

    # Should not raise error (offline/network resilience fallback)
    verify_recaptcha("token")


def test_recaptcha_allows_missing_or_empty_token_fallback(monkeypatch):
    monkeypatch.setattr(settings, "recaptcha_secret_key", SecretStr("server-secret"))

    # Should not raise error for empty, None, whitespace, or "string" placeholder
    verify_recaptcha("")
    verify_recaptcha("   ")
    verify_recaptcha("string")
>>>>>>> fe350f4 (fix(recaptcha): actualizar validación y pruebas unitarias)
