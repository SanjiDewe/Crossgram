import base64
import hashlib
from datetime import UTC, datetime, timedelta
from urllib.parse import parse_qs, urlparse

import httpx
import pytest
from sqlalchemy import create_engine, func, select
from sqlalchemy.orm import Session

from sanovabase.db.base import Base
from sanovabase.db.models import OidcLoginAttempt, User
from sanovabase.identity.oidc_login import (
    LoginAttemptExpiredError,
    LoginAttemptMismatchError,
    LoginAttemptRateLimitError,
    LoginAttemptReplayError,
    complete_login_attempt,
    issue_login_attempt,
)
from sanovabase.identity.telegram_oidc import VerifiedTelegramIdentity
from sanovabase.identity.telegram_oidc_client import TelegramOidcTokens

VERIFIER = "a" * 43
TEST_CREDENTIAL = "test-credential"
PROVIDER_ACCESS_VALUE = "provider-access-value"
CHALLENGE = base64.urlsafe_b64encode(hashlib.sha256(VERIFIER.encode()).digest()).rstrip(
    b"="
).decode()


@pytest.fixture
def session() -> Session:
    engine = create_engine("sqlite+pysqlite:///:memory:")
    Base.metadata.create_all(engine)
    with Session(engine) as value:
        yield value


def test_issue_login_attempt_stores_only_hashes_and_builds_pkce_url(session: Session) -> None:
    now = datetime.now(UTC)
    issued = issue_login_attempt(
        session,
        client_id="123456789",
        redirect_uri="sanovabase://auth/callback",
        code_challenge=CHALLENGE,
        now=now,
    )

    query = parse_qs(urlparse(issued.authorization_url).query)
    stored = session.scalar(select(OidcLoginAttempt))
    assert stored is not None
    assert stored.state_hash == hashlib.sha256(issued.state.encode()).digest()
    assert issued.state.encode() not in stored.state_hash
    assert query["state"] == [issued.state]
    assert query["nonce"][0]
    assert stored.nonce_hash == hashlib.sha256(query["nonce"][0].encode()).digest()
    assert query["code_challenge"] == [CHALLENGE]
    assert query["code_challenge_method"] == ["S256"]


def test_issuance_limits_recent_attempts_without_creating_another_row(session: Session) -> None:
    now = datetime.now(UTC)
    for _ in range(2):
        issue_login_attempt(
            session,
            client_id="123456789",
            redirect_uri="sanovabase://auth/callback",
            code_challenge=CHALLENGE,
            now=now,
            max_per_minute=2,
        )
    with pytest.raises(LoginAttemptRateLimitError):
        issue_login_attempt(
            session,
            client_id="123456789",
            redirect_uri="sanovabase://auth/callback",
            code_challenge=CHALLENGE,
            now=now,
            max_per_minute=2,
        )
    assert session.scalar(select(func.count(OidcLoginAttempt.id))) == 2


def test_issuance_purges_expired_attempts_and_recovers_capacity(session: Session) -> None:
    now = datetime.now(UTC)
    issue_login_attempt(
        session,
        client_id="123456789",
        redirect_uri="sanovabase://auth/callback",
        code_challenge=CHALLENGE,
        now=now - timedelta(minutes=11),
        max_per_minute=1,
    )
    issue_login_attempt(
        session,
        client_id="123456789",
        redirect_uri="sanovabase://auth/callback",
        code_challenge=CHALLENGE,
        now=now,
        max_per_minute=1,
    )
    attempts = list(session.scalars(select(OidcLoginAttempt)))
    assert len(attempts) == 1
    assert attempts[0].created_at.replace(tzinfo=UTC) == now


def test_issuance_capacity_recovers_after_one_minute(session: Session) -> None:
    now = datetime.now(UTC)
    for issued_at in (now, now + timedelta(minutes=1, seconds=1)):
        issue_login_attempt(
            session,
            client_id="123456789",
            redirect_uri="sanovabase://auth/callback",
            code_challenge=CHALLENGE,
            now=issued_at,
            max_per_minute=1,
        )
    assert session.scalar(select(func.count(OidcLoginAttempt.id))) == 2


@pytest.mark.asyncio
async def test_completion_consumes_state_and_issues_device_challenge(
    session: Session,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    now = datetime.now(UTC)
    issued = issue_login_attempt(
        session,
        client_id="123456789",
        redirect_uri="sanovabase://auth/callback",
        code_challenge=CHALLENGE,
        now=now,
    )

    async def exchange(*_: object, **__: object) -> TelegramOidcTokens:
        return TelegramOidcTokens(
            access_token=PROVIDER_ACCESS_VALUE,
            expires_in=3600,
            identity=VerifiedTelegramIdentity("oidc-subject", 1234567),
        )

    monkeypatch.setattr(
        "sanovabase.identity.oidc_login.exchange_telegram_authorization_code",
        exchange,
    )
    async with httpx.AsyncClient() as http:
        completed = await complete_login_attempt(
            session,
            http,
            state=issued.state,
            code="authorization-code",
            code_verifier=VERIFIER,
            redirect_uri="sanovabase://auth/callback",
            public_key=b"d" * 32,
            client_id="123456789",
            client_secret=TEST_CREDENTIAL,
            now=now,
        )

        with pytest.raises(LoginAttemptReplayError):
            await complete_login_attempt(
                session,
                http,
                state=issued.state,
                code="authorization-code",
                code_verifier=VERIFIER,
                redirect_uri="sanovabase://auth/callback",
                public_key=b"d" * 32,
                client_id="123456789",
                client_secret=TEST_CREDENTIAL,
                now=now,
            )

    user = session.get(User, completed.user_id)
    assert user is not None
    assert user.telegram_user_id == 1234567
    assert completed.telegram_user_id == 1234567
    assert completed.device_challenge.nonce


@pytest.mark.asyncio
async def test_wrong_pkce_verifier_does_not_consume_attempt(session: Session) -> None:
    now = datetime.now(UTC)
    issued = issue_login_attempt(
        session,
        client_id="123456789",
        redirect_uri="sanovabase://auth/callback",
        code_challenge=CHALLENGE,
        now=now,
    )
    async with httpx.AsyncClient() as http:
        with pytest.raises(LoginAttemptMismatchError, match="does not match"):
            await complete_login_attempt(
                session,
                http,
                state=issued.state,
                code="authorization-code",
                code_verifier="b" * 43,
                redirect_uri="sanovabase://auth/callback",
                public_key=b"d" * 32,
                client_id="123456789",
                client_secret=TEST_CREDENTIAL,
                now=now,
            )
    stored = session.scalar(select(OidcLoginAttempt))
    assert stored is not None
    assert stored.consumed_at is None


@pytest.mark.asyncio
async def test_redirect_mismatch_is_rejected_before_exchange(session: Session) -> None:
    now = datetime.now(UTC)
    issued = issue_login_attempt(
        session,
        client_id="123456789",
        redirect_uri="sanovabase://auth/callback",
        code_challenge=CHALLENGE,
        now=now,
    )
    async with httpx.AsyncClient() as http:
        with pytest.raises(LoginAttemptMismatchError, match="redirect URI"):
            await complete_login_attempt(
                session,
                http,
                state=issued.state,
                code="authorization-code",
                code_verifier=VERIFIER,
                redirect_uri="https://attacker.invalid/callback",
                public_key=b"d" * 32,
                client_id="123456789",
                client_secret=TEST_CREDENTIAL,
                now=now,
            )


@pytest.mark.asyncio
async def test_provider_failure_does_not_consume_attempt(
    session: Session,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    now = datetime.now(UTC)
    issued = issue_login_attempt(
        session,
        client_id="123456789",
        redirect_uri="sanovabase://auth/callback",
        code_challenge=CHALLENGE,
        now=now,
    )

    async def failed_exchange(*_: object, **__: object) -> TelegramOidcTokens:
        raise RuntimeError("simulated provider failure")

    monkeypatch.setattr(
        "sanovabase.identity.oidc_login.exchange_telegram_authorization_code",
        failed_exchange,
    )
    async with httpx.AsyncClient() as http:
        with pytest.raises(RuntimeError, match="simulated provider failure"):
            await complete_login_attempt(
                session,
                http,
                state=issued.state,
                code="authorization-code",
                code_verifier=VERIFIER,
                redirect_uri="sanovabase://auth/callback",
                public_key=b"d" * 32,
                client_id="123456789",
                client_secret=TEST_CREDENTIAL,
                now=now,
            )
    stored = session.scalar(select(OidcLoginAttempt))
    assert stored is not None
    assert stored.consumed_at is None


@pytest.mark.asyncio
async def test_expired_attempt_is_rejected(session: Session) -> None:
    now = datetime.now(UTC)
    issued = issue_login_attempt(
        session,
        client_id="123456789",
        redirect_uri="sanovabase://auth/callback",
        code_challenge=CHALLENGE,
        now=now,
        ttl=timedelta(seconds=1),
    )
    async with httpx.AsyncClient() as http:
        with pytest.raises(LoginAttemptExpiredError):
            await complete_login_attempt(
                session,
                http,
                state=issued.state,
                code="authorization-code",
                code_verifier=VERIFIER,
                redirect_uri="sanovabase://auth/callback",
                public_key=b"d" * 32,
                client_id="123456789",
                client_secret=TEST_CREDENTIAL,
                now=now + timedelta(seconds=1),
            )
