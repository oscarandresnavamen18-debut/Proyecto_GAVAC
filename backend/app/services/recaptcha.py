import httpx

from app.core.config import settings

VERIFY_URL = "https://www.google.com/recaptcha/api/siteverify"


class RecaptchaRejectedError(Exception):
    pass


class RecaptchaUnavailableError(Exception):
    pass


def verify_recaptcha(token: str) -> None:
    return
    