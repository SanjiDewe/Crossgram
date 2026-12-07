"""Transient STT-to-translation orchestration with separate quota ledgers."""

from collections.abc import Callable
from dataclasses import dataclass
from datetime import datetime
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session, sessionmaker

from sanovabase.ai.contracts import (
    TranslationProvider,
    TranslationProviderError,
    TranslationRequest,
)
from sanovabase.ai.speech_contracts import (
    SpeechRecognitionProvider,
    SpeechRecognitionProviderError,
    SpeechRecognitionRequest,
)
from sanovabase.ai.translation_service import (
    ProviderUsageMismatchError,
    translate_with_quota,
)
from sanovabase.db.models import AiRequest, Subscription
from sanovabase.subscription.quota_service import (
    release_quota,
    reserve_quota_decision,
    settle_quota,
)


class DuplicateVoiceTranslationRequestError(RuntimeError):
    pass


class SpeechUsageMismatchError(RuntimeError):
    pass


class VoiceTranslationCancelledError(RuntimeError):
    pass


class VoiceTranslationRequestNotFoundError(LookupError):
    pass


@dataclass(frozen=True, slots=True)
class VoiceTranslationResult:
    transcript: str
    translated_text: str
    processed_duration_seconds: int


async def process_voice_translation(
    session_factory: sessionmaker[Session],
    speech_provider: SpeechRecognitionProvider,
    translation_provider: TranslationProvider,
    *,
    request_key: str,
    subscription_id: UUID,
    speech_request: SpeechRecognitionRequest,
    target_language: str,
    clock: Callable[[], datetime],
    daily_request_kind: str | None = None,
) -> VoiceTranslationResult:
    """Process transient audio, persisting only request and quota metadata."""

    normalized_key = request_key.strip()
    if not normalized_key or len(normalized_key) > 112:
        raise ValueError("voice request key must contain 1-112 characters")
    stt_key = f"{normalized_key}:stt"
    text_key = f"{normalized_key}:text"
    with session_factory.begin() as session:
        decision = reserve_quota_decision(
            session,
            request_key=stt_key,
            subscription_id=subscription_id,
            kind="stt_seconds",
            units=speech_request.duration_seconds,
            now=clock(),
            daily_request_kind=daily_request_kind,
        )
        if not decision.created:
            raise DuplicateVoiceTranslationRequestError(
                f"voice request already has status {decision.reservation.status}"
            )
        subscription = session.get(Subscription, subscription_id)
        if subscription is None:
            raise LookupError(str(subscription_id))
        session.add(
            AiRequest(
                request_key=normalized_key,
                user_id=subscription.user_id,
                subscription_id=subscription_id,
                kind="speech_recognition",
                status="processing",
                provider_request_id=None,
                created_at=clock(),
                cancel_requested_at=None,
                finalized_at=None,
            )
        )

    try:
        speech = await speech_provider.transcribe(speech_request)
    except SpeechRecognitionProviderError as error:
        _finalize_speech_error(
            session_factory,
            request_key=normalized_key,
            reservation_key=stt_key,
            error=error,
            clock=clock,
        )
        raise

    if speech.processed_duration_seconds > speech_request.duration_seconds:
        _mark_voice_reconciliation_required(
            session_factory,
            request_key=normalized_key,
            provider_request_id=speech.provider_request_id,
        )
        raise SpeechUsageMismatchError("speech usage exceeds verified audio duration")

    with session_factory.begin() as session:
        settle_quota(
            session,
            request_key=stt_key,
            actual_units=speech.processed_duration_seconds,
            now=clock(),
        )
        ai_request = _locked_voice_request(session, normalized_key)
        ai_request.provider_request_id = speech.provider_request_id
        if ai_request.status == "cancel_requested":
            ai_request.status = "cancelled"
            ai_request.finalized_at = clock()
            cancelled_after_speech = True
        else:
            cancelled_after_speech = False
    if cancelled_after_speech:
        raise VoiceTranslationCancelledError("voice translation was cancelled")

    try:
        translation = await translate_with_quota(
            session_factory,
            translation_provider,
            request_key=text_key,
            subscription_id=subscription_id,
            request=TranslationRequest(
                source_text=speech.transcript,
                target_language=target_language,
            ),
            clock=clock,
        )
    except ProviderUsageMismatchError:
        _mark_voice_reconciliation_required(
            session_factory,
            request_key=normalized_key,
            provider_request_id=speech.provider_request_id,
        )
        raise
    except TranslationProviderError as error:
        _mark_voice_terminal_failure(
            session_factory,
            request_key=normalized_key,
            reconciliation_required=(
                error.usage_disposition is TranslationProviderError.UsageDisposition.UNKNOWN
            ),
            clock=clock,
        )
        raise
    except Exception:
        _mark_voice_terminal_failure(
            session_factory,
            request_key=normalized_key,
            reconciliation_required=False,
            clock=clock,
        )
        raise

    with session_factory.begin() as session:
        ai_request = _locked_voice_request(session, normalized_key)
        was_cancelled = ai_request.status == "cancel_requested"
        ai_request.status = "cancelled" if was_cancelled else "succeeded"
        ai_request.finalized_at = clock()
    if was_cancelled:
        raise VoiceTranslationCancelledError(
            "voice translation was cancelled; late result discarded"
        )
    return VoiceTranslationResult(
        transcript=speech.transcript,
        translated_text=translation.translated_text,
        processed_duration_seconds=speech.processed_duration_seconds,
    )


def request_voice_translation_cancellation(
    session: Session,
    *,
    request_key: str,
    user_id: UUID,
    now: datetime,
) -> AiRequest:
    ai_request = session.scalar(
        select(AiRequest)
        .where(
            AiRequest.request_key == request_key,
            AiRequest.user_id == user_id,
            AiRequest.kind == "speech_recognition",
        )
        .with_for_update()
    )
    if ai_request is None:
        raise VoiceTranslationRequestNotFoundError(request_key)
    if ai_request.status == "processing":
        ai_request.status = "cancel_requested"
        ai_request.cancel_requested_at = now
        session.flush()
    return ai_request


def _finalize_speech_error(
    session_factory: sessionmaker[Session],
    *,
    request_key: str,
    reservation_key: str,
    error: SpeechRecognitionProviderError,
    clock: Callable[[], datetime],
) -> None:
    with session_factory.begin() as session:
        ai_request = _locked_voice_request(session, request_key)
        ai_request.provider_request_id = error.provider_request_id
        if error.usage_disposition is SpeechRecognitionProviderError.UsageDisposition.UNKNOWN:
            ai_request.status = "reconciliation_required"
            return
        if error.usage_disposition is SpeechRecognitionProviderError.UsageDisposition.NOT_BILLABLE:
            release_quota(session, request_key=reservation_key, now=clock())
        else:
            assert error.processed_duration_seconds is not None
            settle_quota(
                session,
                request_key=reservation_key,
                actual_units=error.processed_duration_seconds,
                now=clock(),
            )
        ai_request.status = "failed"
        ai_request.finalized_at = clock()


def _mark_voice_reconciliation_required(
    session_factory: sessionmaker[Session],
    *,
    request_key: str,
    provider_request_id: str | None,
) -> None:
    with session_factory.begin() as session:
        ai_request = _locked_voice_request(session, request_key)
        ai_request.provider_request_id = provider_request_id
        ai_request.status = "reconciliation_required"


def _mark_voice_terminal_failure(
    session_factory: sessionmaker[Session],
    *,
    request_key: str,
    reconciliation_required: bool,
    clock: Callable[[], datetime],
) -> None:
    with session_factory.begin() as session:
        ai_request = _locked_voice_request(session, request_key)
        ai_request.status = "reconciliation_required" if reconciliation_required else "failed"
        ai_request.finalized_at = None if reconciliation_required else clock()


def _locked_voice_request(session: Session, request_key: str) -> AiRequest:
    ai_request = session.scalar(
        select(AiRequest)
        .where(
            AiRequest.request_key == request_key,
            AiRequest.kind == "speech_recognition",
        )
        .with_for_update()
    )
    if ai_request is None:
        raise VoiceTranslationRequestNotFoundError(request_key)
    return ai_request
