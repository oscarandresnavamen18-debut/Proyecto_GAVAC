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


def test_reset_email_without_credentials_skips_login(monkeypatch):
    calls = []
    fake_smtp = _build_fake_smtp(calls)

    monkeypatch.setattr(settings, "smtp_host", "relay.gavac.local")
    monkeypatch.setattr(settings, "smtp_port", 587)
    monkeypatch.setattr(settings, "smtp_username", "")
    monkeypatch.setattr(settings, "smtp_password", None)
    monkeypatch.setattr(settings, "smtp_from_email", "noreply@gavac.local")
    monkeypatch.setattr("app.services.mailer.smtplib.SMTP", fake_smtp)

    send_password_reset_email("operador@gavac.local", "739204")

    assert calls[0] == ("connect", "relay.gavac.local", 587, 10)
    assert not any(call[0] == "login" for call in calls)
    sent = next(call[1] for call in calls if call[0] == "send")
    assert sent["To"] == "operador@gavac.local"
    assert sent["From"] == "noreply@gavac.local"
    assert "739204" in sent.get_body(preferencelist=("plain", "html")).get_content()
def test_reset_email_without_credentials_skips_login(monkeypatch):
    calls = []
    fake_smtp = _build_fake_smtp(calls)

    monkeypatch.setattr(settings, "smtp_host", "relay.gavac.local")
    monkeypatch.setattr(settings, "smtp_port", 587)
    monkeypatch.setattr(settings, "smtp_username", "")
    monkeypatch.setattr(settings, "smtp_password", SecretStr(""))
    monkeypatch.setattr(settings, "smtp_from_email", "noreply@gavac.local")
    monkeypatch.setattr("app.services.mailer.smtplib.SMTP", fake_smtp)

    send_password_reset_email("operador@gavac.local", "739204")

    assert not any(call[0] == "login" for call in calls)