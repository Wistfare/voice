import hashlib
import hmac

from app.core.security import opaque_token, pkce_challenge, verify_creem_signature, verify_pkce


def test_pkce_is_bound_to_the_original_verifier() -> None:
    verifier = opaque_token(48)
    challenge = pkce_challenge(verifier)
    assert verify_pkce(verifier, challenge)
    assert not verify_pkce(opaque_token(48), challenge)


def test_creem_signature_uses_the_unchanged_raw_body() -> None:
    body = b'{"id":"evt_123","eventType":"subscription.paid"}'
    secret = "webhook-secret"  # noqa: S105
    signature = hmac.new(secret.encode(), body, hashlib.sha256).hexdigest()
    assert verify_creem_signature(body, signature, secret)
    assert not verify_creem_signature(body + b" ", signature, secret)
