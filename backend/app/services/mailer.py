import logging
import smtplib
import ssl
from email.message import EmailMessage

import httpx

from app.core.config import settings

logger = logging.getLogger(__name__)


def _build_body(code: str, purpose: str) -> str:
    return (
        "========================================\n"
        "   GAVAC - Gestión Ganadera Inteligente\n"
        "========================================\n\n"
        "Hola,\n\n"
        f"Has solicitado un código de verificación ({purpose}) para tu cuenta en GAVAC.\n\n"
        f"Tu código de seguridad es: {code}\n\n"
        "Este código vence en 10 minutos y solo puede utilizarse una vez.\n"
        "Si no solicitaste esta operación, por favor ignora este mensaje.\n\n"
        "Atentamente,\n"
        "Equipo de Soporte y Operaciones GAVAC\n"
        "https://proyecto-gavac.vercel.app"
    )


def _send_via_resend(recipient: str, subject: str, body: str) -> None:
    response = httpx.post(
        "https://api.resend.com/emails",
        headers={
            "Authorization": f"Bearer {settings.resend_api_key.get_secret_value().strip()}",
            "Content-Type": "application/json",
        },
        json={
            "from": settings.resend_from_email.strip() or "GAVAC <onboarding@resend.dev>",
            "to": [recipient],
            "subject": f"GAVAC — {subject}",
            "text": body,
        },
        timeout=10.0,
    )
    response.raise_for_status()


def _send_via_smtp(recipient: str, subject: str, body: str) -> None:
    message = EmailMessage()
    message["Subject"] = f"GAVAC — {subject}"
    message["From"] = settings.smtp_from_email
    message["To"] = recipient
    message.set_content(body)

    context = ssl.create_default_context()
    with smtplib.SMTP(
        settings.smtp_host,
        settings.smtp_port,
        timeout=10,
    ) as server:
        server.ehlo()
        server.starttls(context=context)
        server.ehlo()
        server.login(
            settings.smtp_username,
            settings.smtp_password.get_secret_value().replace(" ", ""),
        )
        server.send_message(message)


def _send_email(recipient: str, subject: str, code: str, purpose: str) -> None:
    if not settings.mail_is_configured:
        raise RuntimeError(f"{purpose} email delivery is not configured")

    body = _build_body(code, purpose)
    try:
        if settings.resend_is_configured:
            _send_via_resend(recipient, subject, body)
        else:
            _send_via_smtp(recipient, subject, body)
    except Exception as exc:
        logger.exception("Error enviando correo (%s) a %s: %s", purpose, recipient, exc)
        raise


def send_password_reset_email(recipient: str, code: str) -> None:
    _send_email(
        recipient,
        "Recuperación de Contraseña",
        code,
        "Recuperación de contraseña",
    )


def send_alternate_email_verification(recipient: str, code: str) -> None:
    _send_email(
        recipient,
        "Verificación de Correo Alternativo",
        code,
        "Verificación de correo alternativo",
    )