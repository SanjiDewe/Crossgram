"""Authenticated Telegram webhook for the single Owner Admin Bot."""

import hmac
from datetime import UTC, datetime
from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Header, HTTPException
from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from sanovabase.admin.admin_service import (
    MANUAL_ACTIVATE_INVOICE,
    AdminAuthorizationError,
    AdminConfirmationError,
    AdminPrincipal,
    AdminTargetStateError,
    authorize_owner_update,
    issue_confirmation,
    manually_activate_invoice,
)
from sanovabase.admin.telegram_bot_client import (
    TelegramAdminBotClient,
    TelegramBotTransportError,
)
from sanovabase.api.auth_routes import AuthDependency
from sanovabase.api.auth_runtime import AuthRuntime
from sanovabase.db.models import (
    AdminBotUpdate,
    PaidEntitlement,
    PaymentInvoice,
    Subscription,
    User,
)
from sanovabase.payment.reconciliation_service import reconcile_known_payments

router = APIRouter(prefix="/v1/admin-bot", tags=["admin-bot"])


class TelegramSender(BaseModel):
    model_config = ConfigDict(populate_by_name=True)
    id: int


class TelegramChat(BaseModel):
    id: int
    type: str = Field(max_length=32)


class TelegramMessage(BaseModel):
    model_config = ConfigDict(populate_by_name=True)
    sender: TelegramSender = Field(alias="from")
    chat: TelegramChat
    text: str | None = Field(default=None, max_length=512)


class TelegramUpdate(BaseModel):
    update_id: int
    message: TelegramMessage | None = None


class WebhookResponse(BaseModel):
    accepted: bool


@router.post("/webhook", response_model=WebhookResponse)
async def telegram_admin_webhook(
    update: TelegramUpdate,
    runtime: AuthDependency,
    secret_header: Annotated[str | None, Header(alias="X-Telegram-Bot-Api-Secret-Token")] = None,
) -> WebhookResponse:
    configured_secret = runtime.admin_bot_webhook_secret
    bot_token = runtime.admin_bot_token
    if configured_secret is None or bot_token is None:
        raise HTTPException(status_code=503, detail="admin bot is not configured")
    if secret_header is None or not hmac.compare_digest(secret_header, configured_secret):
        raise HTTPException(status_code=401, detail="invalid webhook authentication")
    message = update.message
    if message is None or message.text is None:
        return WebhookResponse(accepted=False)
    try:
        principal = authorize_owner_update(
            configured_owner_telegram_user_id=runtime.owner_telegram_user_id,
            sender_telegram_user_id=message.sender.id,
            chat_type=message.chat.type,
        )
    except AdminAuthorizationError:
        return WebhookResponse(accepted=False)

    now = datetime.now(UTC)
    with runtime.session_factory.begin() as session:
        if not _claim_update(
            session,
            update_id=update.update_id,
            actor_telegram_user_id=principal.telegram_user_id,
            command_name=_command_name(message.text),
            now=now,
        ):
            return WebhookResponse(accepted=True)

    try:
        reply = await _execute_command(
            runtime,
            principal=principal,
            command_text=message.text,
            now=now,
        )
    except Exception:
        _finalize_update(runtime, update.update_id, status="delivery_failed")
        raise
    bot = TelegramAdminBotClient(runtime.http, bot_token)
    try:
        await bot.send_message(chat_id=message.chat.id, text=reply)
    except TelegramBotTransportError:
        _finalize_update(runtime, update.update_id, status="delivery_failed")
        return WebhookResponse(accepted=True)
    _finalize_update(runtime, update.update_id, status="completed")
    return WebhookResponse(accepted=True)


async def _execute_command(
    runtime: AuthRuntime,
    *,
    principal: AdminPrincipal,
    command_text: str,
    now: datetime,
) -> str:
    parts = command_text.strip().split()
    if not parts:
        return "Perintah kosong. Gunakan /status."
    command = parts[0].split("@", 1)[0]
    if command == "/status" and len(parts) == 1:
        with runtime.session_factory() as session:
            users = session.scalar(select(func.count()).select_from(User)) or 0
            active = (
                session.scalar(
                    select(func.count())
                    .select_from(Subscription)
                    .where(Subscription.status == "active")
                )
                or 0
            )
            review = (
                session.scalar(
                    select(func.count())
                    .select_from(PaymentInvoice)
                    .where(PaymentInvoice.status == "manual_review")
                )
                or 0
            )
            paid_waiting = (
                session.scalar(
                    select(func.count())
                    .select_from(PaidEntitlement)
                    .where(PaidEntitlement.status == "waiting_capacity")
                )
                or 0
            )
        return (
            f"Users: {users}\n"
            f"Subscription aktif: {active}\n"
            f"Paid waiting capacity: {paid_waiting}\n"
            f"Manual review: {review}"
        )
    if command == "/paid_waiting" and len(parts) == 1:
        with runtime.session_factory() as session:
            total = (
                session.scalar(
                    select(func.count())
                    .select_from(PaidEntitlement)
                    .where(PaidEntitlement.status == "waiting_capacity")
                )
                or 0
            )
            waiting = session.execute(
                select(PaidEntitlement, PaymentInvoice.id)
                .outerjoin(
                    PaymentInvoice,
                    PaymentInvoice.paid_entitlement_id == PaidEntitlement.id,
                )
                .where(PaidEntitlement.status == "waiting_capacity")
                .order_by(PaidEntitlement.paid_at, PaidEntitlement.id)
                .limit(20)
            ).all()
        if not waiting:
            return "Paid waiting capacity: 0"
        lines = [f"Paid waiting capacity: {total} (menampilkan maksimal 20)"]
        for position, (entitlement, linked_invoice_id) in enumerate(waiting, start=1):
            reference = str(linked_invoice_id or entitlement.id)
            lines.append(
                f"{position}. {entitlement.plan_code} | invoice/ref {reference} | "
                f"paid {_utc_iso(entitlement.paid_at)}"
            )
        return "\n".join(lines)
    if command == "/reconcile_known" and len(parts) == 1:
        provider = runtime.chain_verification_provider
        if provider is None:
            return "Reconciliation provider belum dikonfigurasi. Tidak ada perubahan."
        summary = await reconcile_known_payments(
            runtime.session_factory,
            provider=provider,
            now=now,
        )
        return (
            f"Reconciliation attempted: {summary.attempted}\n"
            f"COMPLETE: {summary.complete}\n"
            f"Not final: {summary.not_final}\n"
            f"Manual review: {summary.manual_review}\n"
            f"Rejected: {summary.rejected}\n"
            f"Provider unavailable: {summary.provider_unavailable}"
        )
    if command == "/manual_activate" and len(parts) == 2:
        invoice_id = _invoice_id(parts[1])
        if invoice_id is None:
            return "Invoice ID tidak valid."
        with runtime.session_factory.begin() as session:
            invoice = session.get(PaymentInvoice, invoice_id)
            if invoice is None or invoice.status != "manual_review":
                return "Invoice tidak tersedia untuk manual activation."
            issued = issue_confirmation(
                session,
                principal=principal,
                user_id=invoice.user_id,
                action=MANUAL_ACTIVATE_INVOICE,
                target_type="payment_invoice",
                target_id=invoice.id,
                now=now,
            )
        return (
            "Konfirmasi manual activation dalam 5 menit:\n"
            f"/confirm_manual_activate {invoice_id} {issued.token}"
        )
    if command == "/confirm_manual_activate" and len(parts) == 3:
        invoice_id = _invoice_id(parts[1])
        if invoice_id is None:
            return "Invoice ID tidak valid."
        try:
            with runtime.session_factory.begin() as session:
                invoice = manually_activate_invoice(
                    session,
                    principal=principal,
                    invoice_id=invoice_id,
                    confirmation_token=parts[2],
                    now=now,
                )
        except AdminConfirmationError, AdminTargetStateError:
            return "Konfirmasi ditolak atau sudah tidak berlaku."
        if invoice.paid_entitlement_id is not None:
            return (
                f"Invoice {invoice_id} COMPLETE melalui manual activation; "
                "entitlement menunggu kapasitas dan akan dipromosikan otomatis."
            )
        return f"Invoice {invoice_id} berhasil diaktifkan manual dan diaudit."
    return (
        "Perintah tidak dikenal. Gunakan /status, /paid_waiting, /reconcile_known, "
        "/manual_activate <invoice_id>, atau command konfirmasi yang diberikan bot."
    )


def _invoice_id(value: str) -> UUID | None:
    try:
        return UUID(value)
    except ValueError:
        return None


def _command_name(text: str) -> str:
    first = text.strip().split(maxsplit=1)[0] if text.strip() else "empty"
    return first.split("@", 1)[0][:64]


def _utc_iso(value: datetime) -> str:
    if value.tzinfo is None:
        value = value.replace(tzinfo=UTC)
    return value.astimezone(UTC).isoformat(timespec="seconds").replace("+00:00", "Z")


def _claim_update(
    session: Session,
    *,
    update_id: int,
    actor_telegram_user_id: int,
    command_name: str,
    now: datetime,
) -> bool:
    if session.get(AdminBotUpdate, update_id) is not None:
        return False
    try:
        with session.begin_nested():
            session.add(
                AdminBotUpdate(
                    update_id=update_id,
                    actor_telegram_user_id=actor_telegram_user_id,
                    command_name=command_name,
                    status="processing",
                    received_at=now,
                    finalized_at=None,
                )
            )
            session.flush()
    except IntegrityError:
        return False
    return True


def _finalize_update(runtime: AuthRuntime, update_id: int, *, status: str) -> None:
    with runtime.session_factory.begin() as session:
        receipt = session.get(AdminBotUpdate, update_id, with_for_update=True)
        if receipt is None or receipt.status != "processing":
            return
        receipt.status = status
        receipt.finalized_at = datetime.now(UTC)
