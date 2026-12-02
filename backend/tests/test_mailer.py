import pytest
from pydantic import SecretStr

from app.core.config import settings
from app.services.mailer import send_password_reset_email


def _build_fake_smtp(calls):
    class FakeSMTP:
        def __init__(self, host, port, timeout=10):
            calls.append(("connect", host, port, timeout))

        def __enter__(self):
            return self

        def __exit__(self, *_args):
            return False

        def ehlo(self):
            calls.append(("ehlo",))

        def starttls(self, context=None):
            calls.append(("starttls", context))

        def login(self, username, password):
            calls.append(("login", username, password))

        def send_message(self, message):
            calls.append(("send", message))

    return FakeSMTP


def test_reset_email_without_credentials_raises_when_unconfigured(monkeypatch):
    calls = []
    monkeypatch.setattr(settings, "smtp_host", "relay.gavac.local")
    monkeypatch.setattr(settings, "smtp_port", 587)
    monkeypatch.setattr(settings, "smtp_username", "")
    monkeypatch.setattr(settings, "smtp_password", SecretStr(""))
    monkeypatch.setattr(settings, "smtp_from_email", "noreply@gavac.local")
    monkeypatch.setattr("app.services.mailer.smtplib.SMTP", _build_fake_smtp(calls))

    with pytest.raises(RuntimeError, match="email delivery is not configured"):
        send_password_reset_email("operador@gavac.local", "739204")

    assert not any(call[0] == "login" for call in calls)
    assert not any(call[0] == "send" for call in calls)


def test_reset_email_sends_with_configured_smtp_credentials(monkeypatch):
    calls = []
    monkeypatch.setattr(settings, "smtp_host", "smtp.gavac.test")
    monkeypatch.setattr(settings, "smtp_port", 2525)
    monkeypatch.setattr(settings, "smtp_username", "gavac-sender")
    monkeypatch.setattr(settings, "smtp_password", SecretStr("token-smtp-2525"))
    monkeypatch.setattr(settings, "smtp_from_email", "alertas@gavac.test")
    monkeypatch.setattr("app.services.mailer.smtplib.SMTP", _build_fake_smtp(calls))

    send_password_reset_email("admin@gavac.test", "918273")

    assert ("connect", "smtp.gavac.test", 2525, 10) in calls
    assert ("login", "gavac-sender", "token-smtp-2525") in calls
    sent = next(call[1] for call in calls if call[0] == "send")
    assert sent["To"] == "admin@gavac.test"
    assert sent["From"] == "alertas@gavac.test"
    assert "918273" in sent.get_body(preferencelist=("plain", "html")).get_content()


