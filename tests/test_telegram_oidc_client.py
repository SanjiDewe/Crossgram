import base64
import hashlib
from datetime import UTC, datetime, timedelta

import httpx
import jwt
import pytest
from cryptography.hazmat.primitives.asymmetric import rsa

from sanovabase.identity.telegram_oidc import TELEGRAM_OIDC_ISSUER
from sanovabase.identity.telegram_oidc_client import (
    JWKS_ENDPOINT,
    OIDC_EXCHANGE_URL,
    TelegramOidcExchangeError,
    exchange_telegram_authorization_code,
)

CLIENT_ID = "123456789"
CLIENT_CREDENTIAL = "test-only-credential"
VERIFIER = "v" * 43
NONCE = "server-issued-nonce"


def _b64_int(value: int) -> str:
    size = (value.bit_length() + 7) // 8
    return base64.urlsafe_b64encode(value.to_bytes(size, "big")).rstrip(b"=").decode()


def _jwk(private_key: rsa.RSAPrivateKey, *, key_id: str = "telegram-key") -> dict[str, str]:
    numbers = private_key.public_key().public_numbers()
    return {
        "kty": "RSA",
        "use": "sig",
        "alg": "RS256",
        "kid": key_id,
        "n": _b64_int(numbers.n),
        "e": _b64_int(numbers.e),
    }


def _id_token(private_key: rsa.RSAPrivateKey, *, key_id: str = "telegram-key") -> str:
    now = datetime.now(UTC)
    return jwt.encode(
        {
            "iss": TELEGRAM_OIDC_ISSUER,
            "aud": CLIENT_ID,
            "sub": "verified-subject",
            "id": 99887766,
            "nonce": NONCE,
            "iat": now,
            "exp": now + timedelta(minutes=5),
        },
        private_key,
        algorithm="RS256",
        headers={"kid": key_id},
    )


@pytest.mark.asyncio
async def test_exchanges_code_with_basic_auth_and_verifies_jwks() -> None:
    private_key = rsa.generate_private_key(public_exponent=65537, key_size=2048)

    async def handler(request: httpx.Request) -> httpx.Response:
        if str(request.url) == OIDC_EXCHANGE_URL:
            expected_auth = base64.b64encode(
                f"{CLIENT_ID}:{CLIENT_CREDENTIAL}".encode()
            ).decode()
            assert request.headers["authorization"] == f"Basic {expected_auth}"
            body = request.content.decode()
            assert "code=one-time-code" in body
            assert f"code_verifier={VERIFIER}" in body
            return httpx.Response(
                200,
                json={
                    "access_token": "telegram-access-token",
                    "expires_in": 3600,
                    "id_token": _id_token(private_key),
                },
            )
        assert str(request.url) == JWKS_ENDPOINT
        return httpx.Response(200, json={"keys": [_jwk(private_key)]})

    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as http:
        result = await exchange_telegram_authorization_code(
            http,
            code="one-time-code",
            code_verifier=VERIFIER,
            redirect_uri="sanovabase://auth/callback",
            client_id=CLIENT_ID,
            client_secret=CLIENT_CREDENTIAL,
            expected_nonce_hash=hashlib.sha256(NONCE.encode()).digest(),
        )

    assert result.identity.subject == "verified-subject"
    assert result.identity.telegram_user_id == 99887766
    assert result.expires_in == 3600


@pytest.mark.asyncio
async def test_rejects_missing_signing_key() -> None:
    private_key = rsa.generate_private_key(public_exponent=65537, key_size=2048)

    def handler(request: httpx.Request) -> httpx.Response:
        if str(request.url) == OIDC_EXCHANGE_URL:
            return httpx.Response(
                200,
                json={
                    "access_token": "token",
                    "expires_in": 3600,
                    "id_token": _id_token(private_key, key_id="unknown"),
                },
            )
        return httpx.Response(200, json={"keys": [_jwk(private_key)]})

    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as http:
        with pytest.raises(TelegramOidcExchangeError, match="missing or ambiguous"):
            await exchange_telegram_authorization_code(
                http,
                code="code",
                code_verifier=VERIFIER,
                redirect_uri="sanovabase://auth/callback",
                client_id=CLIENT_ID,
                client_secret=CLIENT_CREDENTIAL,
                expected_nonce_hash=hashlib.sha256(NONCE.encode()).digest(),
            )


@pytest.mark.asyncio
async def test_rejects_invalid_pkce_before_network_request() -> None:
    def handler(_: httpx.Request) -> httpx.Response:
        raise AssertionError("network must not be called")

    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as http:
        with pytest.raises(ValueError, match="PKCE"):
            await exchange_telegram_authorization_code(
                http,
                code="code",
                code_verifier="too-short",
                redirect_uri="sanovabase://auth/callback",
                client_id=CLIENT_ID,
                client_secret=CLIENT_CREDENTIAL,
                expected_nonce_hash=hashlib.sha256(NONCE.encode()).digest(),
            )
