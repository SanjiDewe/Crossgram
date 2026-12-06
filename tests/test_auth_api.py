import base64
import hashlib
from datetime import UTC, datetime

import httpx
import jwt
import pytest
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from httpx import ASGITransport, AsyncClient
from sqlalchemy import create_engine, func, select
from sqlalchemy.orm import Session, sessionmaker
from sqlalchemy.pool import StaticPool

from sanovabase.api.app import create_app
from sanovabase.api.auth_runtime import AuthRuntime
from sanovabase.db.base import Base
from sanovabase.db.models import (
    AppSession,
    DeviceBinding,
    OidcLoginAttempt,
    RefreshCredential,
    User,
)
from sanovabase.identity.device_proof import issue_device_challenge
from sanovabase.identity.oidc_login import CompletedLoginAttempt
from sanovabase.identity.telegram_oidc import InvalidTelegramIdentityError

REDIRECT_URI = "sanovabase://auth/callback"
CLIENT_CREDENTIAL = "test-client-credential"
TEST_ISSUER = "https://api.sanovabase.test"
TEST_AUDIENCE = "sanovabase-client"


@pytest.fixture
def auth_runtime() -> AuthRuntime:
    engine = create_engine(
        "sqlite+pysqlite:///:memory:",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(engine)
    return AuthRuntime(
        session_factory=sessionmaker(engine, expire_on_commit=False),
        http=httpx.AsyncClient(transport=httpx.MockTransport(lambda _: httpx.Response(500))),
        signing_key=Ed25519PrivateKey.generate(),
        oidc_client_id="123456789",
        oidc_client_secret=CLIENT_CREDENTIAL,
        allowed_redirect_uris=frozenset({REDIRECT_URI}),
        issuer=TEST_ISSUER,
        audience=TEST_AUDIENCE,
        engine=engine,
    )


def _b64(value: bytes) -> str:
    return base64.urlsafe_b64encode(value).rstrip(b"=").decode()


def _refresh_proof(
    device_key: Ed25519PrivateKey,
    response: dict[str, object],
    *,
    jti: str,
) -> str:
    access_token = str(response["access_token"])
    refresh_token = str(response["refresh_token"])
    claims = jwt.decode(access_token, options={"verify_signature": False})
    return jwt.encode(
        {
            "iat": int(datetime.now(UTC).timestamp()),
            "jti": jti,
            "htm": "POST",
            "htu": "/v1/auth/refresh",
            "rth": _b64(hashlib.sha256(refresh_token.encode()).digest()),
            "sid": claims["sid"],
        },
        device_key,
        algorithm="EdDSA",
    )


def _logout_proof(
    device_key: Ed25519PrivateKey,
    access_token: str,
    *,
    jti: str,
    target: str = "/v1/auth/logout",
) -> str:
    claims = jwt.decode(access_token, options={"verify_signature": False})
    return jwt.encode(
        {
            "iat": int(datetime.now(UTC).timestamp()),
            "jti": jti,
            "htm": "POST",
            "htu": target,
            "ath": _b64(hashlib.sha256(access_token.encode()).digest()),
            "sid": claims["sid"],
        },
        device_key,
        algorithm="EdDSA",
    )


async def _issue_tokens_through_device_proof(
    runtime: AuthRuntime,
    client: AsyncClient,
    *,
    telegram_user_id: int,
) -> tuple[Ed25519PrivateKey, dict[str, object]]:
    now = datetime.now(UTC)
    device_key = Ed25519PrivateKey.generate()
    with runtime.session_factory.begin() as session:
        user = User(
            oidc_subject=f"api-user-{telegram_user_id}",
            telegram_user_id=telegram_user_id,
            created_at=now,
        )
        session.add(user)
        session.flush()
        challenge = issue_device_challenge(
            session,
            user_id=user.id,
            public_key=device_key.public_key().public_bytes_raw(),
            now=now,
        )
    response = await client.post(
        "/v1/auth/device/complete",
        json={
            "challenge_id": str(challenge.id),
            "nonce": _b64(challenge.nonce),
            "signature": _b64(device_key.sign(challenge.signing_payload)),
        },
    )
    assert response.status_code == 200
    return device_key, response.json()


async def test_auth_routes_report_unconfigured_runtime() -> None:
    transport = ASGITransport(app=create_app())
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.post(
            "/v1/auth/telegram/attempts",
            json={"redirect_uri": REDIRECT_URI, "code_challenge": "a" * 43},
        )
    assert response.status_code == 503


async def test_start_login_enforces_redirect_allowlist_and_persists_hashes(
    auth_runtime: AuthRuntime,
) -> None:
    transport = ASGITransport(app=create_app(auth_runtime=auth_runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        rejected = await client.post(
            "/v1/auth/telegram/attempts",
            json={"redirect_uri": "https://attacker.invalid", "code_challenge": "a" * 43},
        )
        accepted = await client.post(
            "/v1/auth/telegram/attempts",
            json={"redirect_uri": REDIRECT_URI, "code_challenge": "a" * 43},
        )

    assert rejected.status_code == 400
    assert accepted.status_code == 200
    body = accepted.json()
    assert body["state"] not in body["authorization_url"].split("nonce=")[-1]
    with auth_runtime.session_factory() as session:
        stored = session.scalar(select(OidcLoginAttempt))
        assert stored is not None
        assert body["state"].encode() not in stored.state_hash
        assert len(stored.state_hash) == 32


async def test_start_login_returns_429_when_capacity_is_full(
    auth_runtime: AuthRuntime,
) -> None:
    auth_runtime.login_attempts_per_minute_limit = 1
    transport = ASGITransport(app=create_app(auth_runtime=auth_runtime))
    payload = {"redirect_uri": REDIRECT_URI, "code_challenge": "a" * 43}
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        accepted = await client.post("/v1/auth/telegram/attempts", json=payload)
        limited = await client.post("/v1/auth/telegram/attempts", json=payload)
    assert accepted.status_code == 200
    assert limited.status_code == 429
    assert limited.headers["Retry-After"] == "60"
    with auth_runtime.session_factory() as session:
        assert session.scalar(select(func.count(OidcLoginAttempt.id))) == 1


async def test_exchange_returns_only_backend_verified_telegram_identity(
    auth_runtime: AuthRuntime,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    device_key = Ed25519PrivateKey.generate()

    async def complete(*args: object, **kwargs: object) -> CompletedLoginAttempt:
        session = args[0]
        assert isinstance(session, Session)
        now = datetime.now(UTC)
        user = User(
            oidc_subject="verified-exchange-user",
            telegram_user_id=424242,
            created_at=now,
        )
        session.add(user)
        session.flush()
        challenge = issue_device_challenge(
            session,
            user_id=user.id,
            public_key=device_key.public_key().public_bytes_raw(),
            now=now,
        )
        return CompletedLoginAttempt(
            user_id=user.id,
            telegram_user_id=user.telegram_user_id,
            device_challenge=challenge,
        )

    monkeypatch.setattr("sanovabase.api.auth_routes.complete_login_attempt", complete)
    transport = ASGITransport(app=create_app(auth_runtime=auth_runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.post(
            "/v1/auth/telegram/exchange",
            json={
                "state": "opaque-state",
                "code": "opaque-code",
                "code_verifier": "v" * 43,
                "redirect_uri": REDIRECT_URI,
                "device_public_key": _b64(device_key.public_key().public_bytes_raw()),
            },
        )

    assert response.status_code == 200
    assert response.json()["telegram_user_id"] == 424242


async def test_exchange_maps_invalid_telegram_identity_to_unauthorized(
    auth_runtime: AuthRuntime,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    async def complete(*args: object, **kwargs: object) -> CompletedLoginAttempt:
        raise InvalidTelegramIdentityError("Telegram user ID must be a positive integer")

    monkeypatch.setattr("sanovabase.api.auth_routes.complete_login_attempt", complete)
    transport = ASGITransport(app=create_app(auth_runtime=auth_runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.post(
            "/v1/auth/telegram/exchange",
            json={
                "state": "opaque-state",
                "code": "opaque-code",
                "code_verifier": "v" * 43,
                "redirect_uri": REDIRECT_URI,
                "device_public_key": _b64(
                    Ed25519PrivateKey.generate().public_key().public_bytes_raw()
                ),
            },
        )

    assert response.status_code == 401
    assert response.json() == {"detail": "Telegram identity verification failed"}


async def test_device_completion_issues_tokens_and_rejects_replay(
    auth_runtime: AuthRuntime,
) -> None:
    now = datetime.now(UTC)
    device_key = Ed25519PrivateKey.generate()
    with auth_runtime.session_factory.begin() as session:
        user = User(oidc_subject="api-device-user", telegram_user_id=9191, created_at=now)
        session.add(user)
        session.flush()
        challenge = issue_device_challenge(
            session,
            user_id=user.id,
            public_key=device_key.public_key().public_bytes_raw(),
            now=now,
        )
    signature = device_key.sign(challenge.signing_payload)
    payload = {
        "challenge_id": str(challenge.id),
        "nonce": _b64(challenge.nonce),
        "signature": _b64(signature),
    }

    transport = ASGITransport(app=create_app(auth_runtime=auth_runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.post("/v1/auth/device/complete", json=payload)
        replay = await client.post("/v1/auth/device/complete", json=payload)

    assert response.status_code == 200
    body = response.json()
    assert body["access_token"]
    assert body["refresh_token"]
    assert replay.status_code == 409
    with auth_runtime.session_factory() as session:
        credential = session.scalar(select(RefreshCredential))
        assert credential is not None
        assert body["refresh_token"].encode() not in credential.token_hash


async def test_refresh_requires_device_proof_rotates_and_revokes_on_old_token_replay(
    auth_runtime: AuthRuntime,
) -> None:
    transport = ASGITransport(app=create_app(auth_runtime=auth_runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        device_key, original = await _issue_tokens_through_device_proof(
            auth_runtime,
            client,
            telegram_user_id=9292,
        )
        attacker = await client.post(
            "/v1/auth/refresh",
            json={
                "refresh_token": original["refresh_token"],
                "proof": _refresh_proof(
                    Ed25519PrivateKey.generate(),
                    original,
                    jti="attacker-proof",
                ),
            },
        )
        rotated = await client.post(
            "/v1/auth/refresh",
            json={
                "refresh_token": original["refresh_token"],
                "proof": _refresh_proof(device_key, original, jti="rotation-proof"),
            },
        )
        replay = await client.post(
            "/v1/auth/refresh",
            json={
                "refresh_token": original["refresh_token"],
                "proof": _refresh_proof(device_key, original, jti="replay-proof"),
            },
        )

    assert attacker.status_code == 401
    assert rotated.status_code == 200
    assert rotated.json()["refresh_token"] != original["refresh_token"]
    assert replay.status_code == 401
    with auth_runtime.session_factory() as session:
        app_session = session.scalar(select(AppSession))
        assert app_session is not None
        assert app_session.revocation_reason == "refresh_replay"


async def test_logout_requires_bound_request_proof_and_revokes_session(
    auth_runtime: AuthRuntime,
) -> None:
    transport = ASGITransport(app=create_app(auth_runtime=auth_runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        device_key, tokens = await _issue_tokens_through_device_proof(
            auth_runtime,
            client,
            telegram_user_id=9393,
        )
        access_token = str(tokens["access_token"])
        missing_proof = await client.post(
            "/v1/auth/logout",
            headers={"Authorization": f"DPoP {access_token}"},
            json={"proof": "invalid"},
        )
        logged_out = await client.post(
            "/v1/auth/logout",
            headers={"Authorization": f"DPoP {access_token}"},
            json={
                "proof": _logout_proof(
                    device_key,
                    access_token,
                    jti="logout-proof",
                )
            },
        )

    assert missing_proof.status_code == 401
    assert logged_out.status_code == 204
    with auth_runtime.session_factory() as session:
        app_session = session.scalar(select(AppSession))
        assert app_session is not None
        assert app_session.revocation_reason == "logout"
        assert all(
            credential.revoked_at is not None
            for credential in session.scalars(select(RefreshCredential))
        )


async def test_unlink_revokes_device_and_tokens_but_preserves_user_history(
    auth_runtime: AuthRuntime,
) -> None:
    transport = ASGITransport(app=create_app(auth_runtime=auth_runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        device_key, tokens = await _issue_tokens_through_device_proof(
            auth_runtime,
            client,
            telegram_user_id=9494,
        )
        access_token = str(tokens["access_token"])
        rejected = await client.post(
            "/v1/auth/unlink",
            headers={"Authorization": f"DPoP {access_token}"},
            json={"proof": "invalid"},
        )
        unlinked = await client.post(
            "/v1/auth/unlink",
            headers={"Authorization": f"DPoP {access_token}"},
            json={
                "proof": _logout_proof(
                    device_key,
                    access_token,
                    jti="unlink-proof",
                    target="/v1/auth/unlink",
                )
            },
        )

    assert rejected.status_code == 401
    assert unlinked.status_code == 204
    with auth_runtime.session_factory() as session:
        user = session.scalar(select(User))
        binding = session.scalar(select(DeviceBinding))
        app_session = session.scalar(select(AppSession))
        assert user is not None
        assert binding is not None and binding.revoked_at is not None
        assert app_session is not None
        assert app_session.revocation_reason == "unlink"
        assert all(
            credential.revoked_at is not None
            for credential in session.scalars(select(RefreshCredential))
        )
