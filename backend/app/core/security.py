import base64
import hashlib
import hmac
import secrets
from datetime import UTC, datetime, timedelta
from typing import Any

import jwt

from app.core.config import Settings


def now_utc() -> datetime:
    return datetime.now(UTC)


def opaque_token(byte_count: int = 32) -> str:
    return secrets.token_urlsafe(byte_count)


def sha256_text(value: str) -> str:
    return hashlib.sha256(value.encode()).hexdigest()


def pkce_challenge(verifier: str) -> str:
    digest = hashlib.sha256(verifier.encode()).digest()
    return base64.urlsafe_b64encode(digest).rstrip(b"=").decode()


def verify_pkce(verifier: str, expected_challenge: str) -> bool:
    return hmac.compare_digest(pkce_challenge(verifier), expected_challenge)


def verify_creem_signature(raw_body: bytes, signature: str, secret: str) -> bool:
    if not signature or not secret:
        return False
    expected = hmac.new(secret.encode(), raw_body, hashlib.sha256).hexdigest()
    return hmac.compare_digest(expected, signature)


def create_access_token(user_id: str, settings: Settings) -> tuple[str, datetime]:
    expires_at = now_utc() + timedelta(minutes=settings.access_token_minutes)
    payload: dict[str, Any] = {
        "sub": user_id,
        "type": "access",
        "iat": now_utc(),
        "exp": expires_at,
        "iss": settings.public_base_url,
        "aud": "voice-client",
    }
    return jwt.encode(payload, settings.jwt_secret, algorithm="HS256"), expires_at


def decode_access_token(token: str, settings: Settings) -> dict[str, Any]:
    claims = jwt.decode(
        token,
        settings.jwt_secret,
        algorithms=["HS256"],
        audience="voice-client",
        issuer=settings.public_base_url,
    )
    if claims.get("type") != "access":
        raise jwt.InvalidTokenError("unexpected token type")
    return claims


def is_future(value: datetime) -> bool:
    if value.tzinfo is None:
        value = value.replace(tzinfo=UTC)
    return value > now_utc()
