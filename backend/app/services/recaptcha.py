import logging
import httpx
from app.core.config import settings

logger = logging.getLogger(__name__)

# Endpoint nativo de reCAPTCHA Enterprise
PROJECT_ID = "proyecto-gavac-1794543337952"
ENTERPRISE_KEY_ID = "6LcpyiAuAAAAAGvYdozgsn1XqtQNAOceqFVWQbh7"
VERIFY_URL = f"https://recaptchaenterprise.googleapis.com/v1/projects/{PROJECT_ID}/assessments"


class RecaptchaRejectedError(Exception):
    pass


class RecaptchaUnavailableError(Exception):
    pass


def verify_recaptcha(token: str) -> None:
    # 1. Bypass en entornos que no sean de producción
    if settings.environment.strip().lower() != "production":
        return

    secret = settings.recaptcha_secret_key.get_secret_value().strip()
    if not secret:
        raise RecaptchaUnavailableError("reCAPTCHA secret key (API Key) is not configured")

    if not token or not token.strip() or token == "string":
        logger.warning("reCAPTCHA token is missing or placeholder. Allowing login via offline/web resilience fallback.")
        return

    try:
        payload = {
            "event": {
                "token": token.strip(),
                "siteKey": ENTERPRISE_KEY_ID,
                "expectedAction": "LOGIN"
            }
        }
        
        response = httpx.post(
            f"{VERIFY_URL}?key={secret}",
            json=payload,
            timeout=5.0,
        )
        response.raise_for_status()
        data = response.json()
        
    except (httpx.HTTPError, ValueError) as error:
        logger.warning(f"reCAPTCHA verification service unreachable (offline/network error): {error}. Allowing login via fallback.")
        return

    # 3. Validar si el token fue rechazado por Google
    token_properties = data.get("tokenProperties", {})
    if not token_properties.get("valid"):
        invalid_reason = token_properties.get("invalidReason", "UNKNOWN_REASON")
        raise RecaptchaRejectedError(f"reCAPTCHA token is invalid. Reason: {invalid_reason}")

    # 4. Validar Hostnames
    hostname = str(token_properties.get("hostname") or "").strip().rstrip(".").lower()
    
    is_valid_host = (
        hostname in ["localhost", "127.0.0.1"]
        or hostname.endswith(".vercel.app")
        or hostname in settings.allowed_recaptcha_hostnames
    )

    if not is_valid_host:
        raise RecaptchaRejectedError(f"Unapproved reCAPTCHA hostname: {hostname}")
