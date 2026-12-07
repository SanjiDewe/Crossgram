import base64
import hashlib
from datetime import UTC, datetime, timedelta

import httpx
import jwt
import pytest
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from httpx import ASGITransport, AsyncClient
from sqlalchemy import create_engine, select
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from sanovabase.ai.admission import AiAdmissionController
from sanovabase.ai.audio_probe import InvalidAudioError, ProbedAudio
from sanovabase.ai.contracts import (
    ProviderUsageEvidence,
    TranslationRequest,
    TranslationResult,
)
from sanovabase.ai.speech_contracts import SpeechRecognitionRequest, SpeechRecognitionResult
from sanovabase.api.app import create_app
from sanovabase.api.auth_runtime import AuthRuntime
from sanovabase.db.base import Base
from sanovabase.db.models import (
    AiRequest,
    QuotaBalance,
    Subscription,
    TrialDailyRequestUsage,
    UsageReservation,
    User,
)
from sanovabase.identity.device_service import replace_active_device
from sanovabase.identity.token_service import TokenPair, issue_token_session

ISSUER = "https://api.sanovabase.test"
AUDIENCE = "sanovabase-client"
CLIENT_CREDENTIAL = "test-client-credential"


class FakeAudioProbe:
    def __init__(self) -> None:
        self.audio: bytes | None = None

    def probe(self, audio: bytes) -> ProbedAudio:
        self.audio = audio
        return ProbedAudio(audio_format="ogg-opus", duration_seconds=8, sample_rate_hz=48000)


class RejectingAudioProbe:
    def probe(self, audio: bytes) -> ProbedAudio:
        raise InvalidAudioError("unsupported")


class FakeSpeechProvider:
    def __init__(self) -> None:
        self.request: SpeechRecognitionRequest | None = None

    async def transcribe(self, request: SpeechRecognitionRequest) -> SpeechRecognitionResult:
        self.request = request
        return SpeechRecognitionResult(
            transcript="sensitive spoken text",
            provider_request_id="speech-provider-id",
            model="fake-stt",
            processed_duration_seconds=7,
        )


class FakeTranslationProvider:
    async def translate(self, request: TranslationRequest) -> TranslationResult:
        return TranslationResult(
            translated_text="sensitive translated text",
            provider_request_id="translation-provider-id",
            model="fake-translation",
            usage=ProviderUsageEvidence(
                source_characters=len(request.source_text),
                provider_input_tokens=4,
                provider_output_tokens=3,
                provider_total_tokens=7,
            ),
        )


def _b64(value: bytes) -> str:
    return base64.urlsafe_b64encode(value).rstrip(b"=").decode()


def _proof(device_key: Ed25519PrivateKey, pair: TokenPair, *, target: str, jti: str) -> str:
    claims = jwt.decode(pair.access_token, options={"verify_signature": False})
    return jwt.encode(
        {
            "iat": int(datetime.now(UTC).timestamp()),
            "jti": jti,
            "htm": "POST",
            "htu": target,
            "ath": _b64(hashlib.sha256(pair.access_token.encode()).digest()),
            "sid": claims["sid"],
        },
        device_key,
        algorithm="EdDSA",
    )


@pytest.fixture
def voice_context() -> tuple[
    AuthRuntime, FakeAudioProbe, FakeSpeechProvider, Ed25519PrivateKey, TokenPair
]:
    engine = create_engine(
        "sqlite+pysqlite:///:memory:",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(engine)
    factory = sessionmaker(engine, expire_on_commit=False)
    now = datetime.now(UTC)
    device_key = Ed25519PrivateKey.generate()
    signing_key = Ed25519PrivateKey.generate()
    with factory.begin() as session:
        user = User(oidc_subject="voice-api-user", telegram_user_id=6060, created_at=now)
        session.add(user)
        session.flush()
        binding = replace_active_device(
            session,
            user_id=user.id,
            public_key=device_key.public_key().public_bytes_raw(),
            now=now,
        )
        subscription = Subscription(
            user_id=user.id,
            plan_code="test-plan",
            status="active",
            starts_at=now - timedelta(minutes=1),
            ends_at=now + timedelta(days=7),
            queue_position=None,
            created_at=now,
        )
        session.add(subscription)
        session.flush()
        session.add_all(
            [
                QuotaBalance(
                    subscription_id=subscription.id,
                    kind="stt_seconds",
                    limit_units=180,
                    consumed_units=0,
                    reserved_units=0,
                    updated_at=now,
                ),
                QuotaBalance(
                    subscription_id=subscription.id,
                    kind="text_characters",
                    limit_units=1000,
                    consumed_units=0,
                    reserved_units=0,
                    updated_at=now,
                ),
            ]
        )
        pair = issue_token_session(
            session,
            device_binding_id=binding.id,
            signing_key=signing_key,
            issuer=ISSUER,
            audience=AUDIENCE,
            now=now,
        )
    probe = FakeAudioProbe()
    speech = FakeSpeechProvider()
    runtime = AuthRuntime(
        session_factory=factory,
        http=httpx.AsyncClient(transport=httpx.MockTransport(lambda _: httpx.Response(500))),
        signing_key=signing_key,
        oidc_client_id="123456789",
        oidc_client_secret=CLIENT_CREDENTIAL,
        allowed_redirect_uris=frozenset({"sanovabase://auth/callback"}),
        issuer=ISSUER,
        audience=AUDIENCE,
        translation_provider=FakeTranslationProvider(),
        speech_provider=speech,
        audio_probe=probe,
        engine=engine,
    )
    return runtime, probe, speech, device_key, pair


async def test_voice_endpoint_uses_backend_probe_and_persists_no_content(
    voice_context: tuple[
        AuthRuntime, FakeAudioProbe, FakeSpeechProvider, Ed25519PrivateKey, TokenPair
    ],
) -> None:
    runtime, probe, speech, device_key, pair = voice_context
    audio = b"private-audio-bytes"
    target = "/v1/voice-translation/requests"
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.post(
            target,
            content=audio,
            headers={
                "Content-Type": "application/octet-stream",
                "Authorization": f"DPoP {pair.access_token}",
                "DPoP": _proof(device_key, pair, target=target, jti="voice-create"),
                "X-Request-Key": "voice-api-1",
                "X-Target-Language": "Indonesian",
                "X-Language-Hints": "English, Indonesian",
                "X-Duration-Seconds": "999",
            },
        )

    assert response.status_code == 200
    assert response.json() == {
        "request_key": "voice-api-1",
        "transcript": "sensitive spoken text",
        "translated_text": "sensitive translated text",
        "processed_duration_seconds": 7,
    }
    assert probe.audio == audio
    assert speech.request is not None
    assert speech.request.duration_seconds == 8
    assert speech.request.audio_format == "ogg-opus"
    assert speech.request.sample_rate_hz == 48000
    assert speech.request.language_hints == ("English", "Indonesian")
    with runtime.session_factory() as session:
        reservation = session.scalar(select(UsageReservation))
        assert reservation is not None
        balances = {
            item.kind: item
            for item in session.scalars(
                select(QuotaBalance).where(
                    QuotaBalance.subscription_id == reservation.subscription_id
                )
            )
        }
        assert balances["stt_seconds"].consumed_units == 7
        assert balances["text_characters"].consumed_units == len("sensitive spoken text")
        persisted = []
        for table in Base.metadata.sorted_tables:
            persisted.extend(session.execute(table.select()).all())
        database_text = repr(persisted)
        assert audio.decode() not in database_text
        assert "sensitive spoken text" not in database_text
        assert "sensitive translated text" not in database_text


async def test_voice_endpoint_falls_back_to_trial_and_charges_both_ledgers(
    voice_context: tuple[
        AuthRuntime, FakeAudioProbe, FakeSpeechProvider, Ed25519PrivateKey, TokenPair
    ],
) -> None:
    runtime, _, _speech, device_key, pair = voice_context
    now = datetime.now(UTC)
    with runtime.session_factory.begin() as session:
        paid = session.scalar(select(Subscription).where(Subscription.status == "active"))
        assert paid is not None
        paid.ends_at = now - timedelta(seconds=1)

    target = "/v1/voice-translation/requests"
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.post(
            target,
            content=b"trial voice audio",
            headers={
                "Content-Type": "application/octet-stream",
                "Authorization": f"DPoP {pair.access_token}",
                "DPoP": _proof(device_key, pair, target=target, jti="trial-voice-proof"),
                "X-Request-Key": "trial-voice-fallback",
                "X-Target-Language": "Indonesian",
            },
        )

    assert response.status_code == 200
    with runtime.session_factory() as session:
        trial = session.scalar(
            select(Subscription).where(Subscription.plan_code == "sanovabase_free_trial")
        )
        assert trial is not None and trial.status == "trial_active"
        balances = {
            item.kind: item
            for item in session.scalars(
                select(QuotaBalance).where(QuotaBalance.subscription_id == trial.id)
            )
        }
        assert balances["stt_seconds"].consumed_units == 7
        assert balances["text_characters"].consumed_units == len("sensitive spoken text")
        daily = list(
            session.scalars(
                select(TrialDailyRequestUsage).where(
                    TrialDailyRequestUsage.subscription_id == trial.id
                )
            )
        )
        assert [(item.kind, item.request_count) for item in daily] == [("voice", 1)]


async def test_voice_endpoint_rejects_unprobeable_audio_before_provider(
    voice_context: tuple[
        AuthRuntime, FakeAudioProbe, FakeSpeechProvider, Ed25519PrivateKey, TokenPair
    ],
) -> None:
    runtime, _, speech, device_key, pair = voice_context
    runtime.audio_probe = RejectingAudioProbe()
    target = "/v1/voice-translation/requests"
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.post(
            target,
            content=b"invalid",
            headers={
                "Content-Type": "application/octet-stream",
                "Authorization": f"DPoP {pair.access_token}",
                "DPoP": _proof(device_key, pair, target=target, jti="voice-invalid"),
                "X-Request-Key": "voice-invalid",
                "X-Target-Language": "Indonesian",
            },
        )
    assert response.status_code == 422
    assert speech.request is None
    with runtime.session_factory() as session:
        assert session.scalar(select(AiRequest)) is None


async def test_voice_endpoint_fails_closed_when_runtime_is_incomplete(
    voice_context: tuple[
        AuthRuntime, FakeAudioProbe, FakeSpeechProvider, Ed25519PrivateKey, TokenPair
    ],
) -> None:
    runtime, _, _, _, _ = voice_context
    runtime.speech_provider = None
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.post(
            "/v1/voice-translation/requests",
            content=b"audio",
            headers={
                "Content-Type": "application/octet-stream",
                "X-Request-Key": "voice-unconfigured",
                "X-Target-Language": "Indonesian",
            },
        )
    assert response.status_code == 503


async def test_voice_endpoint_shares_ai_backpressure_before_provider_work(
    voice_context: tuple[
        AuthRuntime, FakeAudioProbe, FakeSpeechProvider, Ed25519PrivateKey, TokenPair
    ],
) -> None:
    runtime, _, speech, device_key, pair = voice_context
    runtime.ai_admission = AiAdmissionController(
        global_limit=1,
        per_user_limit=1,
        max_waiters=0,
        wait_timeout_seconds=1,
    )
    with runtime.session_factory() as session:
        user = session.scalar(select(User))
        assert user is not None
        user_id = user.id
    target = "/v1/voice-translation/requests"
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    async with runtime.ai_admission.slot(user_id):
        async with AsyncClient(transport=transport, base_url="http://test") as client:
            response = await client.post(
                target,
                content=b"private-audio-bytes",
                headers={
                    "Content-Type": "application/octet-stream",
                    "Authorization": f"DPoP {pair.access_token}",
                    "DPoP": _proof(
                        device_key,
                        pair,
                        target=target,
                        jti="voice-backpressure",
                    ),
                    "X-Request-Key": "voice-backpressure",
                    "X-Target-Language": "Indonesian",
                },
            )

    assert response.status_code == 429
    assert response.json() == {"detail": "AI capacity is temporarily busy"}
    assert speech.request is None
    with runtime.session_factory() as session:
        assert session.scalar(select(AiRequest)) is None
