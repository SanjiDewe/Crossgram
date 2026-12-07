"""Translation orchestration with durable quota reservation boundaries."""

from collections.abc import Callable
from datetime import datetime
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session, sessionmaker

from sanovabase.ai.contracts import (
    TranslationProvider,
    TranslationProviderError,
    TranslationRequest,
    TranslationResult,
)
from sanovabase.db.models import AiRequest, Subscription
from sanovabase.subscription.quota_service import (
    release_quota,
    reserve_quota_decision,
    settle_quota,
)


class DuplicateTranslationRequestError(RuntimeError):
    pass


class ProviderUsageMismatchError(RuntimeError):
    pass


class TranslationCancelledError(RuntimeError):
    pass


class TranslationRequestNotFoundError(LookupError):
    pass


class TranslationReconciliationError(RuntimeError):
    pass


async def translate_with_quota(
    session_factory: sessionmaker[Session],
    provider: TranslationProvider,
    *,
    request_key: str,
    subscription_id: UUID,
    request: TranslationRequest,
    clock: Callable[[], datetime],
    daily_request_kind: str | None = None,
) -> TranslationResult:
    """Reserve, call the provider outside DB locks, then settle proven usage."""

    with session_factory.begin() as session:
        decision = reserve_quota_decision(
            session,
            request_key=request_key,
            subscription_id=subscription_id,
            kind="text_characters",
            units=len(request.source_text),
            now=clock(),
            daily_request_kind=daily_request_kind,
        )
        if not decision.created:
            raise DuplicateTranslationRequestError(
                f"translation request already has status {decision.reservation.status}"
            )
        subscription = session.get(Subscription, subscription_id)
        if subscription is None:
            raise LookupError(str(subscription_id))
        session.add(
            AiRequest(
                request_key=request_key,
                user_id=subscription.user_id,
                subscription_id=subscription_id,
                kind="translation",
                status="processing",
                provider_request_id=None,
                created_at=clock(),
                cancel_requested_at=None,
                finalized_at=None,
            )
        )

    try:
        result = await provider.translate(request)
    except TranslationProviderError as error:
        _reconcile_provider_error(
            session_factory,
            request_key=request_key,
            error=error,
            clock=clock,
        )
        _mark_provider_error(
            session_factory,
            request_key=request_key,
            error=error,
            clock=clock,
        )
        raise

    if result.usage.source_characters != len(request.source_text):
        _mark_reconciliation_required(
            session_factory,
            request_key=request_key,
            provider_request_id=result.provider_request_id,
        )
        raise ProviderUsageMismatchError("provider usage does not match submitted source")
    was_cancelled = False
    with session_factory.begin() as session:
        settle_quota(
            session,
            request_key=request_key,
            actual_units=result.usage.source_characters,
            now=clock(),
        )
        ai_request = _locked_ai_request(session, request_key)
        ai_request.provider_request_id = result.provider_request_id
        ai_request.finalized_at = clock()
        was_cancelled = ai_request.status == "cancel_requested"
        ai_request.status = "cancelled" if was_cancelled else "succeeded"
    if was_cancelled:
        raise TranslationCancelledError("translation was cancelled; late result discarded")
    return result


def request_translation_cancellation(
    session: Session,
    *,
    request_key: str,
    user_id: UUID,
    now: datetime,
) -> AiRequest:
    ai_request = session.scalar(
        select(AiRequest)
        .where(AiRequest.request_key == request_key, AiRequest.user_id == user_id)
        .with_for_update()
    )
    if ai_request is None:
        raise TranslationRequestNotFoundError(request_key)
    if ai_request.status == "processing":
        ai_request.status = "cancel_requested"
        ai_request.cancel_requested_at = now
        session.flush()
    return ai_request


def get_translation_request_status(
    session: Session,
    *,
    request_key: str,
    user_id: UUID,
) -> AiRequest:
    ai_request = session.scalar(
        select(AiRequest).where(
            AiRequest.request_key == request_key,
            AiRequest.user_id == user_id,
            AiRequest.kind == "translation",
        )
    )
    if ai_request is None:
        raise TranslationRequestNotFoundError(request_key)
    return ai_request


def reconcile_translation_request(
    session: Session,
    *,
    request_key: str,
    usage_disposition: TranslationProviderError.UsageDisposition,
    actual_source_characters: int | None,
    provider_request_id: str | None,
    now: datetime,
) -> AiRequest:
    """Finalize an unknown provider outcome only from explicit usage evidence."""

    ai_request = _locked_ai_request(session, request_key)
    if ai_request.status != "reconciliation_required":
        raise TranslationReconciliationError(
            f"request status {ai_request.status} does not require reconciliation"
        )
    if usage_disposition is TranslationProviderError.UsageDisposition.UNKNOWN:
        raise TranslationReconciliationError("unknown evidence cannot finalize reconciliation")
    if usage_disposition is TranslationProviderError.UsageDisposition.NOT_BILLABLE:
        if actual_source_characters is not None:
            raise TranslationReconciliationError("non-billable evidence cannot include usage")
        release_quota(session, request_key=request_key, now=now)
    else:
        if actual_source_characters is None or actual_source_characters < 0:
            raise TranslationReconciliationError("billable evidence requires actual usage")
        settle_quota(
            session,
            request_key=request_key,
            actual_units=actual_source_characters,
            now=now,
        )
    if provider_request_id:
        ai_request.provider_request_id = provider_request_id
    ai_request.status = "failed"
    ai_request.finalized_at = now
    session.flush()
    return ai_request


def _reconcile_provider_error(
    session_factory: sessionmaker[Session],
    *,
    request_key: str,
    error: TranslationProviderError,
    clock: Callable[[], datetime],
) -> None:
    disposition = error.usage_disposition
    if disposition is TranslationProviderError.UsageDisposition.UNKNOWN:
        return
    with session_factory.begin() as session:
        if disposition is TranslationProviderError.UsageDisposition.NOT_BILLABLE:
            release_quota(session, request_key=request_key, now=clock())
        else:
            assert error.actual_source_characters is not None
            settle_quota(
                session,
                request_key=request_key,
                actual_units=error.actual_source_characters,
                now=clock(),
            )


def _mark_provider_error(
    session_factory: sessionmaker[Session],
    *,
    request_key: str,
    error: TranslationProviderError,
    clock: Callable[[], datetime],
) -> None:
    with session_factory.begin() as session:
        ai_request = _locked_ai_request(session, request_key)
        ai_request.provider_request_id = error.provider_request_id
        if error.usage_disposition is TranslationProviderError.UsageDisposition.UNKNOWN:
            ai_request.status = "reconciliation_required"
            ai_request.finalized_at = None
        else:
            ai_request.status = "failed"
            ai_request.finalized_at = clock()


def _mark_reconciliation_required(
    session_factory: sessionmaker[Session],
    *,
    request_key: str,
    provider_request_id: str,
) -> None:
    with session_factory.begin() as session:
        ai_request = _locked_ai_request(session, request_key)
        ai_request.provider_request_id = provider_request_id
        ai_request.status = "reconciliation_required"


def _locked_ai_request(session: Session, request_key: str) -> AiRequest:
    ai_request = session.scalar(
        select(AiRequest).where(AiRequest.request_key == request_key).with_for_update()
    )
    if ai_request is None:
        raise TranslationRequestNotFoundError(request_key)
    return ai_request
