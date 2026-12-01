import asyncio
from datetime import UTC, datetime, timedelta

import pytest
from sqlalchemy import create_engine, select
from sqlalchemy.orm import Session, sessionmaker
from sqlalchemy.pool import StaticPool

from sanovabase.ai.contracts import (
    ProviderUsageEvidence,
    TranslationProviderError,
    TranslationRequest,
    TranslationResult,
)
from sanovabase.ai.speech_contracts import (
    SpeechRecognitionProviderError,
    SpeechRecognitionRequest,
    SpeechRecognitionResult,
)
from sanovabase.ai.voice_translation_service import (
    DuplicateVoiceTranslationRequestError,
    VoiceTranslationCancelledError,
    process_voice_translation,
    request_voice_translation_cancellation,
)
from sanovabase.db.base import Base
from sanovabase.db.models import AiRequest, QuotaBalance, Subscription, UsageReservation, User


class SuccessfulSpeechProvider:
    def __init__(self) -> None:
        self.calls = 0

    async def transcribe(
        self,
        request: SpeechRecognitionRequest,
    ) -> SpeechRecognitionResult:
        self.calls += 1
        return SpeechRecognitionResult(
            transcript="hello",
            provider_request_id="speech-provider-1",
            model="test-stt",
            processed_duration_seconds=min(7, request.duration_seconds),
        )


class FailingSpeechProvider:
    def __init__(self, error: SpeechRecognitionProviderError) -> None:
        self.error = error

    async def transcribe(
        self,
        request: SpeechRecognitionRequest,
    ) -> SpeechRecognitionResult:
        raise self.error


class BlockingSpeechProvider(SuccessfulSpeechProvider):
    def __init__(self) -> None:
        super().__init__()
        self.entered = asyncio.Event()
        self.release = asyncio.Event()

    async def transcribe(
        self,
        request: SpeechRecognitionRequest,
    ) -> SpeechRecognitionResult:
        self.entered.set()
        await self.release.wait()
        return await super().transcribe(request)


class SuccessfulTranslationProvider:
    def __init__(self) -> None:
        self.calls = 0

    async def translate(self, request: TranslationRequest) -> TranslationResult:
        self.calls += 1
        return TranslationResult(
            translated_text="halo",
            provider_request_id="translation-provider-1",
            model="test-translation",
            usage=ProviderUsageEvidence(
                source_characters=len(request.source_text),
                provider_input_tokens=None,
                provider_output_tokens=None,
                provider_total_tokens=None,
            ),
        )


class FailingTranslationProvider:
    def __init__(self, error: TranslationProviderError) -> None:
        self.error = error

    async def translate(self, request: TranslationRequest) -> TranslationResult:
        raise self.error


@pytest.fixture
def voice_context() -> tuple[sessionmaker[Session], Subscription, datetime]:
    engine = create_engine(
        "sqlite+pysqlite:///:memory:",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(engine)
    factory = sessionmaker(engine, expire_on_commit=False)
    now = datetime.now(UTC)
    with factory.begin() as session:
        user = User(oidc_subject="voice-user", telegram_user_id=7070, created_at=now)
        session.add(user)
        session.flush()
        subscription = Subscription(
            user_id=user.id,
            plan_code="voice-test",
            status="active",
            starts_at=now,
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
                    limit_units=100,
                    consumed_units=0,
                    reserved_units=0,
                    updated_at=now,
                ),
            ]
        )
    return factory, subscription, now


def speech_request() -> SpeechRecognitionRequest:
    return SpeechRecognitionRequest(
        audio=b"transient audio bytes",
        audio_format="test-audio",
        duration_seconds=10,
        sample_rate_hz=16000,
    )


async def test_success_settles_separate_actual_stt_and_text_usage(
    voice_context: tuple[sessionmaker[Session], Subscription, datetime],
) -> None:
    factory, subscription, now = voice_context

    result = await process_voice_translation(
        factory,
        SuccessfulSpeechProvider(),
        SuccessfulTranslationProvider(),
        request_key="voice-success",
        subscription_id=subscription.id,
        speech_request=speech_request(),
        target_language="Indonesian",
        clock=lambda: now,
    )

    assert result.transcript == "hello"
    assert result.translated_text == "halo"
    assert result.processed_duration_seconds == 7
    with factory() as session:
        balances = {balance.kind: balance for balance in session.scalars(select(QuotaBalance))}
        reservations = {
            reservation.kind: reservation
            for reservation in session.scalars(select(UsageReservation))
        }
        requests = list(session.scalars(select(AiRequest)))
        assert balances["stt_seconds"].consumed_units == 7
        assert balances["text_characters"].consumed_units == 5
        assert all(balance.reserved_units == 0 for balance in balances.values())
        assert reservations["stt_seconds"].settled_units == 7
        assert reservations["text_characters"].settled_units == 5
        assert {request.status for request in requests} == {"succeeded"}


async def test_non_billable_speech_failure_releases_stt_and_never_translates(
    voice_context: tuple[sessionmaker[Session], Subscription, datetime],
) -> None:
    factory, subscription, now = voice_context
    translation = SuccessfulTranslationProvider()
    error = SpeechRecognitionProviderError(
        "rejected before processing",
        usage_disposition=SpeechRecognitionProviderError.UsageDisposition.NOT_BILLABLE,
    )

    with pytest.raises(SpeechRecognitionProviderError):
        await process_voice_translation(
            factory,
            FailingSpeechProvider(error),
            translation,
            request_key="voice-non-billable",
            subscription_id=subscription.id,
            speech_request=speech_request(),
            target_language="Indonesian",
            clock=lambda: now,
        )

    assert translation.calls == 0
    with factory() as session:
        reservation = session.scalar(select(UsageReservation))
        request = session.scalar(select(AiRequest))
        assert reservation is not None and reservation.status == "released"
        assert request is not None and request.status == "failed"


async def test_translation_failure_keeps_proven_stt_but_releases_text(
    voice_context: tuple[sessionmaker[Session], Subscription, datetime],
) -> None:
    factory, subscription, now = voice_context
    error = TranslationProviderError(
        "translation rejected",
        usage_disposition=TranslationProviderError.UsageDisposition.NOT_BILLABLE,
    )

    with pytest.raises(TranslationProviderError):
        await process_voice_translation(
            factory,
            SuccessfulSpeechProvider(),
            FailingTranslationProvider(error),
            request_key="voice-translation-failed",
            subscription_id=subscription.id,
            speech_request=speech_request(),
            target_language="Indonesian",
            clock=lambda: now,
        )

    with factory() as session:
        balances = {balance.kind: balance for balance in session.scalars(select(QuotaBalance))}
        reservations = {
            reservation.kind: reservation
            for reservation in session.scalars(select(UsageReservation))
        }
        assert balances["stt_seconds"].consumed_units == 7
        assert balances["text_characters"].consumed_units == 0
        assert reservations["stt_seconds"].status == "settled"
        assert reservations["text_characters"].status == "released"


async def test_cancel_during_speech_discards_result_without_translation(
    voice_context: tuple[sessionmaker[Session], Subscription, datetime],
) -> None:
    factory, subscription, now = voice_context
    speech = BlockingSpeechProvider()
    translation = SuccessfulTranslationProvider()
    task = asyncio.create_task(
        process_voice_translation(
            factory,
            speech,
            translation,
            request_key="voice-cancelled",
            subscription_id=subscription.id,
            speech_request=speech_request(),
            target_language="Indonesian",
            clock=lambda: now,
        )
    )
    await speech.entered.wait()
    with factory.begin() as session:
        request_voice_translation_cancellation(
            session,
            request_key="voice-cancelled",
            user_id=subscription.user_id,
            now=now,
        )
    speech.release.set()

    with pytest.raises(VoiceTranslationCancelledError):
        await task
    assert translation.calls == 0
    with factory() as session:
        request = session.scalar(select(AiRequest))
        stt = session.scalar(select(UsageReservation))
        assert request is not None and request.status == "cancelled"
        assert stt is not None and stt.settled_units == 7


async def test_duplicate_key_never_calls_providers_twice(
    voice_context: tuple[sessionmaker[Session], Subscription, datetime],
) -> None:
    factory, subscription, now = voice_context
    speech = SuccessfulSpeechProvider()
    translation = SuccessfulTranslationProvider()
    arguments = {
        "request_key": "voice-duplicate",
        "subscription_id": subscription.id,
        "speech_request": speech_request(),
        "target_language": "Indonesian",
        "clock": lambda: now,
    }
    await process_voice_translation(factory, speech, translation, **arguments)

    with pytest.raises(DuplicateVoiceTranslationRequestError):
        await process_voice_translation(factory, speech, translation, **arguments)

    assert speech.calls == 1
    assert translation.calls == 1
