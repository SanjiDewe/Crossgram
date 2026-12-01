"""Idempotent invoice issuance from a backend-verified quote snapshot."""

from datetime import UTC, datetime, timedelta
from uuid import UUID

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from sanovabase.db.models import PaymentInvoice, Subscription, User
from sanovabase.payment.contracts import VerifiedInvoiceQuote
from sanovabase.subscription.plan_catalog import get_plan
from sanovabase.subscription.subscription_service import advance_subscription_lifecycle


class InvoiceIssuanceConflictError(RuntimeError):
    pass


class InvoiceCapacityFullError(RuntimeError):
    pass


class InvoiceUserNotFoundError(LookupError):
    pass


class InvoiceQuoteInvalidError(ValueError):
    pass


def issue_payment_invoice(
    session: Session,
    *,
    user_id: UUID,
    issuance_reference: str,
    quote: VerifiedInvoiceQuote,
    now: datetime,
) -> PaymentInvoice:
    reference = issuance_reference.strip()
    if not reference or len(reference) > 128:
        raise ValueError("issuance reference must contain 1-128 characters")
    plan = get_plan(quote.plan_code)
    existing = session.scalar(
        select(PaymentInvoice).where(PaymentInvoice.issuance_reference == reference)
    )
    if existing is not None:
        if (
            existing.user_id != user_id
            or existing.plan_code != plan.code
            or existing.network != quote.network
            or existing.asset != quote.asset
        ):
            raise InvoiceIssuanceConflictError(reference)
        return existing
    user = session.get(User, user_id, with_for_update=True)
    if user is None:
        raise InvoiceUserNotFoundError(str(user_id))
    observed_at = _as_utc(quote.observed_at)
    valid_until = _as_utc(quote.valid_until)
    current_time = _as_utc(now)
    if observed_at > current_time or current_time >= valid_until:
        raise InvoiceQuoteInvalidError("verified quote is not current")

    advance_subscription_lifecycle(session, user_id=user_id, now=now, lock_user=False)
    active_count = session.scalar(
        select(func.count())
        .select_from(Subscription)
        .where(Subscription.user_id == user_id, Subscription.status == "active")
    )
    queued_count = session.scalar(
        select(func.count())
        .select_from(Subscription)
        .where(Subscription.user_id == user_id, Subscription.status == "queued")
    )
    if (active_count or 0) > 0 and (queued_count or 0) >= 3:
        raise InvoiceCapacityFullError(str(user_id))

    invoice = PaymentInvoice(
        issuance_reference=reference,
        user_id=user_id,
        subscription_id=None,
        paid_entitlement_id=None,
        plan_code=plan.code,
        status="pending",
        completion_mode=None,
        network=quote.network,
        asset=quote.asset,
        token_contract=quote.token_contract,
        recipient_address=quote.recipient_address,
        fiat_currency=quote.fiat_currency,
        fiat_amount=quote.fiat_amount,
        quoted_asset_per_fiat=quote.quoted_asset_per_fiat,
        expected_received_amount=quote.expected_received_amount,
        network_fee_amount=quote.network_fee_amount,
        transfer_amount=quote.transfer_amount,
        price_source=quote.price_source,
        price_observed_at=quote.observed_at,
        created_at=now,
        expires_at=now + timedelta(minutes=30),
        completed_at=None,
    )
    session.add(invoice)
    session.flush()
    return invoice


def _as_utc(value: datetime) -> datetime:
    if value.tzinfo is None:
        return value.replace(tzinfo=UTC)
    return value.astimezone(UTC)
