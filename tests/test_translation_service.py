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
from sanovabase.ai.translation_service import (
    DuplicateTranslationRequestError,
    TranslationCancelledError,
    TranslationReconciliationError,
    reconcile_translation_request,
    request_translation_cancellation,
    translate_with_quota,
)
from sanovabase.db.base import Base
from sanovabase.db.models import AiRequest, QuotaBalance, Subscription, UsageReservation, User


class SuccessfulProvider:
    def __init__(self) -> None:
        self.calls = 0

    async def translate(self, request: TranslationRequest) -> TranslationResult:
        self.calls += 1
        return TranslationResult(
            translated_text="halo",
            provider_request_id="provider-success",
            model="test-model",
            usage=ProviderUsageEvidence(
                source_characters=len(request.source_text),
                provider_input_tokens=4,
                provider_output_tokens=2,
                provider_total_tokens=6,
            ),
        )


class FailingProvider:
    def __init__(self, error: TranslationProviderError) -> None:
        self.error = error

    async def translate(self, _: TranslationRequest) -> TranslationResult:
        raise self.error


class BlockingProvider(SuccessfulProvider):
    def __init__(self) -> None:
        super().__init__()
        self.entered = asyncio.Event()
        self.release = asyncio.Event()

    async def translate(self, request: TranslationRequest) -> TranslationResult:
        self.entered.set()
        await self.release.wait()
        return await super().translate(request)


@pytest.fixture
def quota_context() -> tuple[sessionmaker[Session], Subscription, datetime]:
    engine = create_engine(
        "sqlite+pysqlite:///:memory:",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(engine)
    factory = sessionmaker(engine, expire_on_commit=False)
    now = datetime.now(UTC)
    with factory.begin() as session:
        user = User(oidc_subject="translation-user", telegram_user_id=6060, created_at=now)
        session.add(user)
        session.flush()
        subscription = Subscription(
            user_id=user.id,
            plan_code="test-plan",
            status="active",
            starts_at=now,
            ends_at=now + timedelta(days=7),
            queue_position=None,
            created_at=now,
        )
        session.add(subscription)
        session.flush()
        session.add(
            QuotaBalance(
                subscription_id=subscription.id,
                kind="text_characters",
                limit_units=100,
                consumed_units=0,
                reserved_units=0,
                updated_at=now,
            )
        )
    return factory, subscription, now


async def test_success_settles_actual_source_characters(
    quota_context: tuple[sessionmaker[Session], Subscription, datetime],
) -> None:
    factory, subscription, now = quota_context
    provider = SuccessfulProvider()
    request = TranslationRequest(source_text="hello", target_language="Indonesian")

    result = await translate_with_quota(
        factory,
        provider,
        request_key="translation-success",
        subscription_id=subscription.id,
        request=request,
        clock=lambda: now,
    )

    assert result.translated_text == "halo"
    with factory() as session:
        balance = session.scalar(select(QuotaBalance))
        reservation = session.scalar(select(UsageReservation))
        assert balance is not None and reservation is not None
        assert balance.consumed_units == 5
        assert balance.reserved_units == 0
        assert reservation.status == "settled"
        ai_request = session.scalar(select(AiRequest))
        assert ai_request is not None
        assert ai_request.status == "succeeded"


async def test_explicit_non_billable_failure_releases_quota(
    quota_context: tuple[sessionmaker[Session], Subscription, datetime],
) -> None:
    factory, subscription, now = quota_context
    error = TranslationProviderError(
        "rejected before processing",
        usage_disposition=TranslationProviderError.UsageDisposition.NOT_BILLABLE,
    )
    with pytest.raises(TranslationProviderError):
        await translate_with_quota(
            factory,
            FailingProvider(error),
            request_key="translation-rejected",
            subscription_id=subscription.id,
            request=TranslationRequest(source_text="hello", target_language="Indonesian"),
            clock=lambda: now,
        )
    with factory() as session:
        reservation = session.scalar(select(UsageReservation))
        assert reservation is not None
        assert reservation.status == "released"


async def test_unknown_billing_failure_stays_reserved_for_reconciliation(
    quota_context: tuple[sessionmaker[Session], Subscription, datetime],
) -> None:
    factory, subscription, now = quota_context
    error = TranslationProviderError("network outcome unknown")
    with pytest.raises(TranslationProviderError):
        await translate_with_quota(
            factory,
            FailingProvider(error),
            request_key="translation-unknown",
            subscription_id=subscription.id,
            request=TranslationRequest(source_text="hello", target_language="Indonesian"),
            clock=lambda: now,
        )
    with factory() as session:
        balance = session.scalar(select(QuotaBalance))
        reservation = session.scalar(select(UsageReservation))
        assert balance is not None and reservation is not None
        assert balance.reserved_units == 5
        assert reservation.status == "active"
        ai_request = session.scalar(select(AiRequest))
        assert ai_request is not None
        assert ai_request.status == "reconciliation_required"


async def test_billable_failure_settles_only_proven_actual_usage(
    quota_context: tuple[sessionmaker[Session], Subscription, datetime],
) -> None:
    factory, subscription, now = quota_context
    error = TranslationProviderError(
        "provider failed after partial processing",
        usage_disposition=TranslationProviderError.UsageDisposition.BILLABLE,
        actual_source_characters=3,
    )
    with pytest.raises(TranslationProviderError):
        await translate_with_quota(
            factory,
            FailingProvider(error),
            request_key="translation-partial",
            subscription_id=subscription.id,
            request=TranslationRequest(source_text="hello", target_language="Indonesian"),
            clock=lambda: now,
        )
    with factory() as session:
        balance = session.scalar(select(QuotaBalance))
        assert balance is not None
        assert balance.consumed_units == 3
        assert balance.reserved_units == 0


async def test_duplicate_request_does_not_call_provider_twice(
    quota_context: tuple[sessionmaker[Session], Subscription, datetime],
) -> None:
    factory, subscription, now = quota_context
    provider = SuccessfulProvider()
    request = TranslationRequest(source_text="hello", target_language="Indonesian")
    arguments = {
        "request_key": "translation-idempotent",
        "subscription_id": subscription.id,
        "request": request,
        "clock": lambda: now,
    }
    await translate_with_quota(factory, provider, **arguments)
    with pytest.raises(DuplicateTranslationRequestError):
        await translate_with_quota(factory, provider, **arguments)
    assert provider.calls == 1


async def test_cancelled_request_discards_late_result_but_settles_actual_usage(
    quota_context: tuple[sessionmaker[Session], Subscription, datetime],
) -> None:
    factory, subscription, now = quota_context
    provider = BlockingProvider()
    task = asyncio.create_task(
        translate_with_quota(
            factory,
            provider,
            request_key="translation-cancelled",
            subscription_id=subscription.id,
            request=TranslationRequest(source_text="hello", target_language="Indonesian"),
            clock=lambda: now,
        )
    )
    await provider.entered.wait()
    with factory.begin() as session:
        request_translation_cancellation(
            session,
            request_key="translation-cancelled",
            user_id=subscription.user_id,
            now=now,
        )
    provider.release.set()

    with pytest.raises(TranslationCancelledError):
        await task
    with factory() as session:
        ai_request = session.scalar(select(AiRequest))
        balance = session.scalar(select(QuotaBalance))
        assert ai_request is not None and balance is not None
        assert ai_request.status == "cancelled"
        assert ai_request.cancel_requested_at is not None
        assert balance.consumed_units == 5
        assert balance.reserved_units == 0


async def test_unknown_outcome_can_be_reconciled_as_non_billable(
    quota_context: tuple[sessionmaker[Session], Subscription, datetime],
) -> None:
    factory, subscription, now = quota_context
    with pytest.raises(TranslationProviderError):
        await translate_with_quota(
            factory,
            FailingProvider(TranslationProviderError("unknown outcome")),
            request_key="translation-reconcile-free",
            subscription_id=subscription.id,
            request=TranslationRequest(source_text="hello", target_language="Indonesian"),
            clock=lambda: now,
        )
    with factory.begin() as session:
        reconciled = reconcile_translation_request(
            session,
            request_key="translation-reconcile-free",
            usage_disposition=TranslationProviderError.UsageDisposition.NOT_BILLABLE,
            actual_source_characters=None,
            provider_request_id="provider-reconciliation-1",
            now=now,
        )
        assert reconciled.status == "failed"
    with factory() as session:
        balance = session.scalar(select(QuotaBalance))
        reservation = session.scalar(select(UsageReservation))
        assert balance is not None and reservation is not None
        assert balance.reserved_units == 0
        assert balance.consumed_units == 0
        assert reservation.status == "released"


async def test_unknown_outcome_can_settle_proven_partial_usage(
    quota_context: tuple[sessionmaker[Session], Subscription, datetime],
) -> None:
    factory, subscription, now = quota_context
    with pytest.raises(TranslationProviderError):
        await translate_with_quota(
            factory,
            FailingProvider(TranslationProviderError("unknown outcome")),
            request_key="translation-reconcile-billed",
            subscription_id=subscription.id,
            request=TranslationRequest(source_text="hello", target_language="Indonesian"),
            clock=lambda: now,
        )
    with factory.begin() as session:
        reconcile_translation_request(
            session,
            request_key="translation-reconcile-billed",
            usage_disposition=TranslationProviderError.UsageDisposition.BILLABLE,
            actual_source_characters=3,
            provider_request_id="provider-reconciliation-2",
            now=now,
        )
    with factory() as session:
        balance = session.scalar(select(QuotaBalance))
        assert balance is not None
        assert balance.reserved_units == 0
        assert balance.consumed_units == 3


async def test_unknown_evidence_cannot_finalize_reconciliation(
    quota_context: tuple[sessionmaker[Session], Subscription, datetime],
) -> None:
    factory, subscription, now = quota_context
    with pytest.raises(TranslationProviderError):
        await translate_with_quota(
            factory,
            FailingProvider(TranslationProviderError("unknown outcome")),
            request_key="translation-still-unknown",
            subscription_id=subscription.id,
            request=TranslationRequest(source_text="hello", target_language="Indonesian"),
            clock=lambda: now,
        )
    with factory.begin() as session:
        with pytest.raises(TranslationReconciliationError, match="unknown evidence"):
            reconcile_translation_request(
                session,
                request_key="translation-still-unknown",
                usage_disposition=TranslationProviderError.UsageDisposition.UNKNOWN,
                actual_source_characters=None,
                provider_request_id=None,
                now=now,
            )
