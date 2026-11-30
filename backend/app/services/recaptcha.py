import httpx
from app.core.config import settings

# Endpoint nativo de reCAPTCHA Enterprise
# Nota: Reemplace <PROJECT_ID> con su ID de proyecto de GCP de forma dinámica si lo desea.
PROJECT_ID = "proyecto-gavac-1794543337952"
ENTERPRISE_KEY_ID = "6LcpyiAuAAAAAGvYdozgsn1XqtQNAOceqFVWQbh7"
VERIFY_URL = f"https://recaptchaenterprise.googleapis.com/v1/projects/{PROJECT_ID}/assessments"
class RecaptchaRejectedError(Exception):
    pass


class RecaptchaUnavailableError(Exception):
    pass


def verify_recaptcha(token: str) -> None:
    # 1. Bypass en entornos que no sean de producción (opcional)
    if settings.environment.strip().lower() != "production":
        return

    # 2. Su API Key o clave secreta de reCAPTCHA Enterprise
    # En Enterprise, puede usar una API Key de Google Cloud configurada como clave secreta.
    secret = settings.recaptcha_secret_key.get_secret_value().strip()
    if not secret:
        raise RecaptchaUnavailableError("reCAPTCHA secret key (API Key) is not configured")

    if not token or not token.strip():
        raise RecaptchaRejectedError("Missing reCAPTCHA token")

    try:
        # En reCAPTCHA Enterprise se crea una "Evaluación" (Assessment) enviando un JSON
        payload = {
            "event": {
                "token": token.strip(),
                "siteKey": ENTERPRISE_KEY_ID,
                "expectedAction": "LOGIN"  # Debe coincidir exactamente con el frontend
            }
        }
        
        # Realizamos la petición POST usando su API Key para autenticar
        response = httpx.post(
            f"{VERIFY_URL}?key={secret}",
            json=payload,
            timeout=5.0,
        )
        response.raise_for_status()
        data = response.json()
        
    except (httpx.HTTPError, ValueError) as error:
        raise RecaptchaUnavailableError("Unable to verify reCAPTCHA token") from error

    # 3. Validar si el token fue rechazado por Google
    token_properties = data.get("tokenProperties", {})
    if not token_properties.get("valid"):
        invalid_reason = token_properties.get("invalidReason", "UNKNOWN_REASON")
        raise RecaptchaRejectedError(f"reCAPTCHA token is invalid. Reason: {invalid_reason}")

    # 4. Solución de raíz para los Hostnames de Vercel y Localhost
    hostname = str(token_properties.get("hostname") or "").strip().rstrip(".").lower()
    
    # Validamos que el dominio sea seguro (localhost, subdominios de Vercel o su lista configurada)
    is_valid_host = (
        hostname in ["localhost", "127.0.0.1"]
        or hostname.endswith(".vercel.app")
        or hostname in settings.allowed_recaptcha_hostnames
    )

    if not is_valid_host:
        raise RecaptchaRejectedError(f"Unapproved reCAPTCHA hostname: {hostname}")
