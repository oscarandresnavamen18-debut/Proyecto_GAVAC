import httpx

from app.core.config import settings

VERIFY_URL = "https://www.google.com/recaptcha/api/siteverify"


class RecaptchaRejectedError(Exception):
    pass


class RecaptchaUnavailableError(Exception):
    pass


def verify_recaptcha(token: str) -> None:
    if settings.environment.strip().lower() != "production":
        return

    secret = settings.recaptcha_secret_key.get_secret_value().strip()
    if not secret:
        raise RecaptchaUnavailableError("reCAPTCHA secret key is not configured")

    if not token or not token.strip():
        raise RecaptchaRejectedError("Missing reCAPTCHA token")

    try:
        response = httpx.post(
            VERIFY_URL,
            data={"secret": secret, "response": token.strip()},
            timeout=5.0,
        )
        response.raise_for_status()
        payload = response.json()
    except (httpx.HTTPError, ValueError) as error:
        raise RecaptchaUnavailableError("Unable to verify reCAPTCHA token") from error

    if not isinstance(payload, dict) or not payload.get("success"):
        raise RecaptchaRejectedError("reCAPTCHA verification rejected")

    hostname = str(payload.get("hostname") or "").strip().rstrip(".").lower()
    if hostname not in settings.allowed_recaptcha_hostnames:
        raise RecaptchaRejectedError("Unapproved reCAPTCHA hostname")
