import html
import logging
import smtplib
import ssl
from email.message import EmailMessage

import httpx

from app.core.config import settings

logger = logging.getLogger(__name__)


def _build_text_body(code: str, purpose: str) -> str:
    return (
        "GAVAC - Gestión Ganadera Inteligente\n\n"
        "Hola,\n\n"
        f"Has solicitado un código de verificación ({purpose}) para tu cuenta en GAVAC.\n\n"
        f"Código interno de seguridad: {code}\n\n"
        "Este código vence en 10 minutos y solo puede utilizarse una vez.\n"
        "Si no solicitaste esta operación, puedes ignorar este mensaje.\n\n"
        "Equipo de Soporte y Operaciones GAVAC\n"
        "https://proyecto-gavac.vercel.app"
    )


def _build_html_body(code: str, purpose: str) -> str:
    safe_code = html.escape(code)
    safe_purpose = html.escape(purpose)
    return f"""<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>GAVAC — {safe_purpose}</title>
</head>
<body style="margin:0;padding:24px;background-color:#F7F9F7;font-family:'Segoe UI',Roboto,Helvetica,Arial,sans-serif;color:#1E293B;">
  <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="max-width:540px;margin:0 auto;background-color:#FFFFFF;border-radius:14px;border:1px solid #E2E8F0;overflow:hidden;">
    <tr>
      <td style="background:linear-gradient(135deg,#2E6B57 0%,#3F8069 100%);padding:22px 26px;color:#FFFFFF;">
        <table role="presentation" width="100%" cellspacing="0" cellpadding="0">
          <tr>
            <td style="width:46px;vertical-align:middle;">
              <div style="width:42px;height:42px;border-radius:10px;background-color:rgba(255,255,255,0.16);border:1px solid rgba(255,255,255,0.28);text-align:center;line-height:42px;font-weight:800;font-size:18px;color:#FFFFFF;letter-spacing:0.5px;">
                GV
              </div>
            </td>
            <td style="padding-left:12px;vertical-align:middle;">
              <div style="font-size:19px;font-weight:800;letter-spacing:0.6px;line-height:1.2;">GAVAC</div>
              <div style="font-size:12px;opacity:0.92;margin-top:2px;">Gestión Ganadera Inteligente</div>
            </td>
          </tr>
        </table>
      </td>
    </tr>
    <tr>
      <td style="padding:26px;">
        <p style="margin:0 0 12px 0;font-size:15px;font-weight:600;color:#1E293B;">Hola,</p>
        <p style="margin:0 0 20px 0;font-size:14px;line-height:1.55;color:#475569;">
          Has solicitado un código interno de verificación (<strong>{safe_purpose}</strong>) para tu cuenta en GAVAC.
        </p>
        <div style="background-color:#ECFDF5;border:1.5px solid #6EE7B7;border-radius:12px;padding:18px 16px;text-align:center;margin:0 0 20px 0;">
          <div style="font-size:11px;text-transform:uppercase;letter-spacing:1.2px;color:#059669;font-weight:700;margin-bottom:8px;">
            Código interno de verificación
          </div>
          <div style="font-family:Consolas,Monaco,'Courier New',monospace;font-size:30px;font-weight:800;letter-spacing:7px;color:#1E293B;">
            {safe_code}
          </div>
        </div>
        <p style="margin:0 0 8px 0;font-size:13px;color:#475569;">
          Este código vence en <strong>10 minutos</strong> y solo puede utilizarse una vez.
        </p>
        <p style="margin:0 0 22px 0;font-size:13px;color:#64748B;">
          Si no solicitaste esta operación, puedes ignorar este mensaje con tranquilidad.
        </p>
        <div style="border-top:1px solid #F1F5F9;padding-top:16px;font-size:12px;color:#64748B;line-height:1.55;">
          <div>Atentamente,</div>
          <div style="font-weight:700;color:#1E293B;">Equipo de Soporte y Operaciones GAVAC</div>
          <div style="margin-top:4px;">
            <a href="https://proyecto-gavac.vercel.app" style="color:#2E6B57;text-decoration:none;font-weight:600;">
              https://proyecto-gavac.vercel.app
            </a>
          </div>
        </div>
      </td>
    </tr>
  </table>
</body>
</html>"""


def _build_welcome_text_body(recipient: str, full_name: str | None = None) -> str:
    saludo = f"Hola {full_name.strip()}," if full_name and full_name.strip() else "Hola,"
    return (
        "GAVAC - Gestión Ganadera Inteligente\n\n"
        f"{saludo}\n\n"
        f"Te damos la bienvenida a GAVAC. Tu cuenta ({recipient}) ha sido registrada correctamente.\n\n"
        "Ya puedes ingresar a la plataforma para gestionar tus fincas y registros ganaderos.\n\n"
        "Equipo de Soporte y Operaciones GAVAC\n"
        "https://proyecto-gavac.vercel.app"
    )


def _build_welcome_html_body(recipient: str, full_name: str | None = None) -> str:
    saludo_texto = f"Hola {full_name.strip()}," if full_name and full_name.strip() else "Hola,"
    safe_saludo = html.escape(saludo_texto)
    safe_recipient = html.escape(recipient)
    return f"""<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>GAVAC — Bienvenida</title>
</head>
<body style="margin:0;padding:24px;background-color:#F7F9F7;font-family:'Segoe UI',Roboto,Helvetica,Arial,sans-serif;color:#1E293B;">
  <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="max-width:540px;margin:0 auto;background-color:#FFFFFF;border-radius:14px;border:1px solid #E2E8F0;overflow:hidden;">
    <tr>
      <td style="background:linear-gradient(135deg,#2E6B57 0%,#3F8069 100%);padding:22px 26px;color:#FFFFFF;">
        <table role="presentation" width="100%" cellspacing="0" cellpadding="0">
          <tr>
            <td style="width:46px;vertical-align:middle;">
              <div style="width:42px;height:42px;border-radius:10px;background-color:rgba(255,255,255,0.16);border:1px solid rgba(255,255,255,0.28);text-align:center;line-height:42px;font-weight:800;font-size:18px;color:#FFFFFF;letter-spacing:0.5px;">
                GV
              </div>
            </td>
            <td style="padding-left:12px;vertical-align:middle;">
              <div style="font-size:19px;font-weight:800;letter-spacing:0.6px;line-height:1.2;">GAVAC</div>
              <div style="font-size:12px;opacity:0.92;margin-top:2px;">Gestión Ganadera Inteligente</div>
            </td>
          </tr>
        </table>
      </td>
    </tr>
    <tr>
      <td style="padding:26px;">
        <p style="margin:0 0 12px 0;font-size:15px;font-weight:600;color:#1E293B;">{safe_saludo}</p>
        <p style="margin:0 0 18px 0;font-size:14px;line-height:1.55;color:#475569;">
          Te confirmamos que te has registrado correctamente en <strong>GAVAC</strong> con el correo <strong>{safe_recipient}</strong>.
        </p>
        <div style="background-color:#ECFDF5;border:1.5px solid #6EE7B7;border-radius:12px;padding:16px;margin:0 0 20px 0;font-size:13px;line-height:1.5;color:#1E293B;">
          Tu cuenta ya está activa para administrar tus fincas, registros y sincronización operativa.
        </div>
        <div style="border-top:1px solid #F1F5F9;padding-top:16px;font-size:12px;color:#64748B;line-height:1.55;">
          <div>Atentamente,</div>
          <div style="font-weight:700;color:#1E293B;">Equipo de Soporte y Operaciones GAVAC</div>
          <div style="margin-top:4px;">
            <a href="https://proyecto-gavac.vercel.app" style="color:#2E6B57;text-decoration:none;font-weight:600;">
              https://proyecto-gavac.vercel.app
            </a>
          </div>
        </div>
      </td>
    </tr>
  </table>
</body>
</html>"""


def _send_via_resend(recipient: str, subject: str, text_body: str, html_body: str) -> None:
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
            "text": text_body,
            "html": html_body,
        },
        timeout=10.0,
    )
    response.raise_for_status()


def _send_via_smtp(recipient: str, subject: str, text_body: str, html_body: str) -> None:
    message = EmailMessage()
    message["Subject"] = f"GAVAC — {subject}"
    message["From"] = settings.smtp_from_email
    message["To"] = recipient
    message.set_content(text_body)
    message.add_alternative(html_body, subtype="html")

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


def _deliver_email(recipient: str, subject: str, text_body: str, html_body: str) -> None:
    if not settings.mail_is_configured:
        raise RuntimeError(f"{subject} email delivery is not configured")

    try:
        if settings.resend_is_configured:
            _send_via_resend(recipient, subject, text_body, html_body)
        else:
            _send_via_smtp(recipient, subject, text_body, html_body)
    except Exception as exc:
        logger.exception("Error enviando correo (%s) a %s: %s", subject, recipient, exc)
        raise


def _send_code_email(recipient: str, subject: str, code: str, purpose: str) -> None:
    text_body = _build_text_body(code, purpose)
    html_body = _build_html_body(code, purpose)
    _deliver_email(recipient, subject, text_body, html_body)


def send_password_reset_email(recipient: str, code: str) -> None:
    _send_code_email(
        recipient,
        "Recuperación de Contraseña",
        code,
        "Recuperación de contraseña",
    )


def send_alternate_email_verification(recipient: str, code: str) -> None:
    _send_code_email(
        recipient,
        "Verificación de Correo Alternativo",
        code,
        "Verificación de correo alternativo",
    )


def send_welcome_email(recipient: str, full_name: str | None = None) -> None:
    text_body = _build_welcome_text_body(recipient, full_name)
    html_body = _build_welcome_html_body(recipient, full_name)
    _deliver_email(
        recipient,
        "Bienvenido a GAVAC",
        text_body,
        html_body,
    )