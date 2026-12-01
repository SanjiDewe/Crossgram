"""Telegram OIDC authorization-code exchange adapter."""

import re
from dataclasses import dataclass

import httpx
import jwt
from cryptography.hazmat.primitives.asymmetric.rsa import RSAPublicKey

from sanovabase.identity.telegram_oidc import (
    VerifiedTelegramIdentity,
    verify_telegram_id_token,
)

OIDC_EXCHANGE_URL = "https://oauth.telegram.org/token"
JWKS_ENDPOINT = "https://oauth.telegram.org/.well-known/jwks.json"
_PKCE_VERIFIER = re.compile(r"^[A-Za-z0-9._~-]{43,128}$")


class TelegramOidcExchangeError(RuntimeError):
    """Telegram returned an unusable token response or key set."""


@dataclass(frozen=True, slots=True)
class TelegramOidcTokens:
    access_token: str
    expires_in: int
    identity: VerifiedTelegramIdentity


async def exchange_telegram_authorization_code(
    http: httpx.AsyncClient,
    *,
    code: str,
    code_verifier: str,
    redirect_uri: str,
    client_id: str,
    client_secret: str,
    expected_nonce_hash: bytes,
) -> TelegramOidcTokens:
    """Exchange a PKCE code and cryptographically verify Telegram's ID token."""

    if not code:
        raise ValueError("authorization code must not be empty")
    if not _PKCE_VERIFIER.fullmatch(code_verifier):
        raise ValueError("PKCE verifier must contain 43-128 RFC 7636 characters")
    if not redirect_uri:
        raise ValueError("redirect URI must not be empty")

    response = await http.post(
        OIDC_EXCHANGE_URL,
        data={
            "grant_type": "authorization_code",
            "code": code,
            "redirect_uri": redirect_uri,
            "client_id": client_id,
            "code_verifier": code_verifier,
        },
        auth=httpx.BasicAuth(client_id, client_secret),
        headers={"Accept": "application/json"},
    )
    try:
        response.raise_for_status()
        payload = response.json()
    except (httpx.HTTPError, ValueError) as error:
        raise TelegramOidcExchangeError("Telegram token exchange failed") from error
    if not isinstance(payload, dict):
        raise TelegramOidcExchangeError("Telegram token response must be an object")

    access_token = payload.get("access_token")
    id_token = payload.get("id_token")
    expires_in = payload.get("expires_in")
    if not isinstance(access_token, str) or not access_token:
        raise TelegramOidcExchangeError("Telegram response is missing access_token")
    if not isinstance(id_token, str) or not id_token:
        raise TelegramOidcExchangeError("Telegram response is missing id_token")
    if not isinstance(expires_in, int) or isinstance(expires_in, bool) or expires_in <= 0:
        raise TelegramOidcExchangeError("Telegram response has invalid expires_in")

    public_key = await _resolve_signing_key(http, id_token)
    identity = verify_telegram_id_token(
        id_token,
        public_key=public_key,
        client_id=client_id,
        expected_nonce_hash=expected_nonce_hash,
    )
    return TelegramOidcTokens(
        access_token=access_token,
        expires_in=expires_in,
        identity=identity,
    )


async def _resolve_signing_key(http: httpx.AsyncClient, id_token: str) -> RSAPublicKey:
    try:
        header = jwt.get_unverified_header(id_token)
    except jwt.PyJWTError as error:
        raise TelegramOidcExchangeError("Telegram ID token header is invalid") from error
    if header.get("alg") != "RS256":
        raise TelegramOidcExchangeError("Telegram ID token algorithm is not RS256")
    key_id = header.get("kid")
    if not isinstance(key_id, str) or not key_id:
        raise TelegramOidcExchangeError("Telegram ID token is missing kid")

    try:
        response = await http.get(JWKS_ENDPOINT, headers={"Accept": "application/json"})
        response.raise_for_status()
        payload = response.json()
    except (httpx.HTTPError, ValueError) as error:
        raise TelegramOidcExchangeError("Telegram JWKS request failed") from error
    keys = payload.get("keys") if isinstance(payload, dict) else None
    if not isinstance(keys, list):
        raise TelegramOidcExchangeError("Telegram JWKS does not contain a key list")
    matching = [key for key in keys if isinstance(key, dict) and key.get("kid") == key_id]
    if len(matching) != 1:
        raise TelegramOidcExchangeError("Telegram signing key is missing or ambiguous")
    try:
        pyjwk = jwt.PyJWK.from_dict(matching[0], algorithm="RS256")
    except (jwt.PyJWTError, ValueError) as error:
        raise TelegramOidcExchangeError("Telegram signing key is invalid") from error
    if not isinstance(pyjwk.key, RSAPublicKey):
        raise TelegramOidcExchangeError("Telegram signing key is not RSA")
    return pyjwk.key
