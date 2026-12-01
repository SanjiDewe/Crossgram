"""Owner-only administration authorization, confirmation, and audited actions."""

import hashlib
import secrets
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from sanovabase.db.models import (
    AdminAudit,
    AdminConfirmation,
    PaidEntitlement,
    PaymentInvoice,
)
from sanovabase.subscription.subscription_service import activate_or_wait_verified_purchase

MANUAL_ACTIVATE_INVOICE = "manual_activate_invoice"


class AdminAuthorizationError(PermissionError):
    pass


class AdminConfirmationError(PermissionError):
    pass


class AdminTargetStateError(RuntimeError):
    pass


@dataclass(frozen=True, slots=True)
class AdminPrincipal:
    telegram_user_id: int


@dataclass(frozen=True, slots=True)
class IssuedConfirmation:
    id: UUID
    token: str
    expires_at: datetime


def authorize_owner_update(
    *,
    configured_owner_telegram_user_id: int | None,
    sender_telegram_user_id: int,
    chat_type: str,
) -> AdminPrincipal:
    """Authorize only the configured numeric Owner ID in a private bot chat."""

    if configured_owner_telegram_user_id is None:
        raise AdminAuthorizationError("owner is not configured")
    if chat_type != "private":
        raise AdminAuthorizationError("admin commands require a private chat")
    if sender_telegram_user_id != configured_owner_telegram_user_id:
        raise AdminAuthorizationError("sender is not the configured owner")
    return AdminPrincipal(telegram_user_id=sender_telegram_user_id)


def issue_confirmation(
    session: Session,
    *,
    principal: AdminPrincipal,
    user_id: UUID,
    action: str,
    target_type: str,
    target_id: UUID,
    now: datetime,
    lifetime: timedelta = timedelta(minutes=5),
) -> IssuedConfirmation:
    """Issue a short-lived, single-use token; persist only its SHA-256 hash."""

    if action != MANUAL_ACTIVATE_INVOICE:
        raise ValueError("unsupported high-risk admin action")
    if target_type != "payment_invoice":
        raise ValueError("unsupported admin target type")
    if not timedelta(seconds=30) <= lifetime <= timedelta(minutes=10):
        raise ValueError("confirmation lifetime must be between 30 seconds and 10 minutes")
    token = secrets.token_urlsafe(32)
    confirmation = AdminConfirmation(
        user_id=user_id,
        actor_telegram_user_id=principal.telegram_user_id,
        action=action,
        target_type=target_type,
        target_id=target_id,
        token_hash=_token_hash(token),
        created_at=now,
        expires_at=now + lifetime,
        consumed_at=None,
    )
    session.add(confirmation)
    session.flush()
    return IssuedConfirmation(
        id=confirmation.id,
        token=token,
        expires_at=confirmation.expires_at,
    )


def manually_activate_invoice(
    session: Session,
    *,
    principal: AdminPrincipal,
    invoice_id: UUID,
    confirmation_token: str,
    now: datetime,
) -> PaymentInvoice:
    """Activate a manual-review invoice with one-time confirmation and audit."""

    invoice = session.scalar(
        select(PaymentInvoice).where(PaymentInvoice.id == invoice_id).with_for_update()
    )
    if invoice is None:
        raise AdminTargetStateError("invoice not found")
    confirmation = _consume_confirmation(
        session,
        principal=principal,
        token=confirmation_token,
        action=MANUAL_ACTIVATE_INVOICE,
        target_type="payment_invoice",
        target_id=invoice_id,
        now=now,
    )
    if confirmation.user_id != invoice.user_id:
        raise AdminConfirmationError("confirmation user does not match invoice")
    if (
        invoice.status != "manual_review"
        or invoice.subscription_id is not None
        or invoice.paid_entitlement_id is not None
    ):
        raise AdminTargetStateError("invoice is not eligible for manual activation")
    activation = activate_or_wait_verified_purchase(
        session,
        user_id=invoice.user_id,
        plan_code=invoice.plan_code,
        activation_reference=f"manual-invoice:{invoice.id}",
        now=now,
    )
    if isinstance(activation, PaidEntitlement):
        invoice.paid_entitlement_id = activation.id
    else:
        invoice.subscription_id = activation.id
    invoice.status = "complete"
    invoice.completion_mode = "manual"
    invoice.completed_at = now
    session.add(
        AdminAudit(
            actor_telegram_user_id=principal.telegram_user_id,
            action=MANUAL_ACTIVATE_INVOICE,
            target_type="payment_invoice",
            target_id=invoice.id,
            confirmation_id=confirmation.id,
            outcome="succeeded",
            occurred_at=now,
        )
    )
    session.flush()
    return invoice


def _consume_confirmation(
    session: Session,
    *,
    principal: AdminPrincipal,
    token: str,
    action: str,
    target_type: str,
    target_id: UUID,
    now: datetime,
) -> AdminConfirmation:
    if not token:
        raise AdminConfirmationError("confirmation token is required")
    confirmation = session.scalar(
        select(AdminConfirmation)
        .where(AdminConfirmation.token_hash == _token_hash(token))
        .with_for_update()
    )
    if confirmation is None:
        raise AdminConfirmationError("confirmation is invalid")
    if confirmation.actor_telegram_user_id != principal.telegram_user_id:
        raise AdminConfirmationError("confirmation belongs to another actor")
    if (
        confirmation.action != action
        or confirmation.target_type != target_type
        or confirmation.target_id != target_id
    ):
        raise AdminConfirmationError("confirmation target does not match")
    if confirmation.consumed_at is not None:
        raise AdminConfirmationError("confirmation was already consumed")
    if _as_utc(confirmation.expires_at) <= _as_utc(now):
        raise AdminConfirmationError("confirmation has expired")
    confirmation.consumed_at = now
    session.flush()
    return confirmation


def _token_hash(token: str) -> bytes:
    return hashlib.sha256(token.encode()).digest()


def _as_utc(value: datetime) -> datetime:
    if value.tzinfo is None:
        return value.replace(tzinfo=UTC)
    return value.astimezone(UTC)
