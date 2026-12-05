"""Authenticated Telegram webhook for the single Owner Admin Bot."""

import hmac
from datetime import UTC, datetime, timedelta
from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Header, HTTPException
from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy import and_, func, or_, select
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
    AdminAudit,
    AdminBotUpdate,
    AppSession,
    DeviceBinding,
    PaidEntitlement,
    PaymentInvoice,
    PaymentTransaction,
    PaymentVerification,
    QuotaBalance,
    Subscription,
    SupportCase,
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

    retry_update_id: int | None = None
    try:
        requested_retry = _retry_reply_id(message.text)
        if requested_retry is not None:
            original_command = _claim_reply_retry(
                runtime, update_id=requested_retry, principal=principal, now=now
            )
            if original_command is None:
                reply = f"Update {requested_retry} tidak tersedia untuk retry. Gunakan /delivery."
            else:
                retry_update_id = requested_retry
                reply = (
                    f"Update {requested_retry} ({original_command}) selesai diproses. "
                    "Balasan asli gagal terkirim; hasilnya tidak direkonstruksi. "
                    "Periksa /audit atau status objek terkait."
                )
        else:
            reply = await _execute_command(
                runtime,
                principal=principal,
                command_text=message.text,
                now=now,
            )
    except Exception:
        _finalize_update(runtime, update.update_id, status="action_failed")
        raise
    _finalize_update(runtime, update.update_id, status="reply_pending")
    bot = TelegramAdminBotClient(runtime.http, bot_token)
    try:
        await bot.send_message(chat_id=message.chat.id, text=reply)
    except TelegramBotTransportError:
        _finalize_update(
            runtime, update.update_id, status="delivery_failed", expected="reply_pending"
        )
        if retry_update_id is not None:
            _finish_reply_retry(runtime, update_id=retry_update_id, delivered=False)
        return WebhookResponse(accepted=True)
    _finalize_update(runtime, update.update_id, status="completed", expected="reply_pending")
    if retry_update_id is not None:
        _finish_reply_retry(runtime, update_id=retry_update_id, delivered=True)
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
    if command == "/help" and len(parts) == 1:
        return (
            "Command Owner:\n"
            "/status — ringkasan operasional\n"
            "/users — 20 pengguna terbaru\n"
            "/user <telegram_user_id> — metadata akun\n"
            "/invoice <invoice_id> — metadata pembayaran\n"
            "/cases — daftar support case\n"
            "/case <case_id> — detail support case\n"
            "/case_new <telegram_user_id> <category> — buka case\n"
            "/case_status <case_id> <status> — ubah status case\n"
            "/case_note <case_id> <note> — catatan operasional\n"
            "/case_action <case_id> <action> — tindakan operasional\n"
            "/case_outcome <case_id> <outcome> — hasil verifikasi\n"
            "/paid_waiting — antrean entitlement berbayar\n"
            "/audit — 20 tindakan admin terbaru\n"
            "/deliveries — update yang perlu ditinjau\n"
            "/delivery <update_id> — status update\n"
            "/retry_reply <update_id> — kirim tanda terima tanpa mengulang aksi\n"
            "/reconcile_known — periksa ulang transaksi dikenal\n"
            "/manual_activate <invoice_id> — mulai aktivasi manual"
        )
    if command == "/deliveries" and len(parts) == 1:
        with runtime.session_factory() as session:
            receipts = session.scalars(
                select(AdminBotUpdate)
                .where(
                    AdminBotUpdate.actor_telegram_user_id == principal.telegram_user_id,
                    or_(
                        AdminBotUpdate.status.in_(
                            (
                                "delivery_failed",
                                "reply_pending",
                                "reply_retrying",
                                "action_failed",
                                "legacy_unknown",
                            )
                        ),
                        and_(
                            AdminBotUpdate.status == "processing",
                            AdminBotUpdate.received_at <= now - timedelta(minutes=2),
                        ),
                    ),
                )
                .order_by(AdminBotUpdate.received_at.desc())
                .limit(20)
            ).all()
        if not receipts:
            return "Tidak ada update yang perlu ditinjau."
        return "Update yang perlu ditinjau:\n" + "\n".join(
            f"{item.update_id} {item.command_name} {item.status}" for item in receipts
        )
    if command == "/delivery" and len(parts) == 2:
        update_id = _positive_update_id(parts[1])
        if update_id is None:
            return "Update ID tidak valid."
        with runtime.session_factory() as session:
            receipt = session.get(AdminBotUpdate, update_id)
            if receipt is None or receipt.actor_telegram_user_id != principal.telegram_user_id:
                return "Update tidak ditemukan."
            return (
                f"Update {update_id}: {receipt.command_name}, status {receipt.status}. "
                f"Diterima {_utc_iso(receipt.received_at)}."
            )
    if command == "/retry_reply":
        return "Gunakan /retry_reply <update_id> dari /deliveries."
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
    if command == "/users" and len(parts) == 1:
        with runtime.session_factory() as session:
            total = session.scalar(select(func.count()).select_from(User)) or 0
            recent_users = session.scalars(
                select(User).order_by(User.created_at.desc(), User.id).limit(20)
            ).all()
        if not recent_users:
            return "Users: 0"
        lines = [f"Users: {total} (menampilkan maksimal 20 terbaru)"]
        lines.extend(
            f"{user.telegram_user_id} | internal {user.id} | registered {_utc_iso(user.created_at)}"
            for user in recent_users
        )
        return "\n".join(lines)
    if command == "/user" and len(parts) == 2:
        telegram_user_id = _telegram_user_id(parts[1])
        if telegram_user_id is None:
            return "Telegram User ID tidak valid."
        with runtime.session_factory() as session:
            user = session.scalar(select(User).where(User.telegram_user_id == telegram_user_id))
            if user is None:
                return "User tidak ditemukan."
            active_devices = (
                session.scalar(
                    select(func.count())
                    .select_from(DeviceBinding)
                    .where(
                        DeviceBinding.user_id == user.id,
                        DeviceBinding.revoked_at.is_(None),
                    )
                )
                or 0
            )
            active_sessions = (
                session.scalar(
                    select(func.count())
                    .select_from(AppSession)
                    .where(
                        AppSession.user_id == user.id,
                        AppSession.revoked_at.is_(None),
                        AppSession.expires_at > now,
                    )
                )
                or 0
            )
            subscriptions = session.scalars(
                select(Subscription)
                .where(
                    Subscription.user_id == user.id,
                    Subscription.status.in_(("active", "queued")),
                )
                .order_by(Subscription.starts_at, Subscription.id)
                .limit(4)
            ).all()
            active_subscription = next(
                (item for item in subscriptions if item.status == "active"), None
            )
            quotas = (
                session.scalars(
                    select(QuotaBalance)
                    .where(QuotaBalance.subscription_id == active_subscription.id)
                    .order_by(QuotaBalance.kind)
                ).all()
                if active_subscription is not None
                else []
            )
            invoice_counts = dict(
                session.execute(
                    select(PaymentInvoice.status, func.count())
                    .where(PaymentInvoice.user_id == user.id)
                    .group_by(PaymentInvoice.status)
                ).all()
            )
        lines = [
            f"User internal: {user.id}",
            f"Telegram User ID: {user.telegram_user_id}",
            f"Registered: {_utc_iso(user.created_at)}",
            f"Active devices: {active_devices}",
            f"Active sessions: {active_sessions}",
        ]
        if not subscriptions:
            lines.append("Subscriptions: none")
        else:
            lines.append("Subscriptions:")
            lines.extend(
                f"- {item.plan_code} | {item.status} | ends {_utc_iso(item.ends_at)}"
                + (f" | queue {item.queue_position}" if item.queue_position is not None else "")
                for item in subscriptions
            )
        if quotas:
            lines.append("Active quota:")
            lines.extend(
                f"- {quota.kind}: limit {quota.limit_units}, used "
                f"{quota.consumed_units}, reserved {quota.reserved_units}, remaining "
                f"{quota.limit_units - quota.consumed_units - quota.reserved_units}"
                for quota in quotas
            )
        invoice_summary = ", ".join(
            f"{status}={count}" for status, count in sorted(invoice_counts.items())
        )
        lines.append(f"Invoices: {invoice_summary or 'none'}")
        return "\n".join(lines)
    if command == "/invoice" and len(parts) == 2:
        invoice_id = _invoice_id(parts[1])
        if invoice_id is None:
            return "Invoice ID tidak valid."
        with runtime.session_factory() as session:
            invoice = session.get(PaymentInvoice, invoice_id)
            if invoice is None:
                return "Invoice tidak ditemukan."
            transaction = session.scalar(
                select(PaymentTransaction)
                .where(PaymentTransaction.invoice_id == invoice.id)
                .order_by(PaymentTransaction.first_seen_at.desc())
                .limit(1)
            )
            verification = (
                session.scalar(
                    select(PaymentVerification)
                    .where(PaymentVerification.transaction_id == transaction.id)
                    .order_by(PaymentVerification.checked_at.desc())
                    .limit(1)
                )
                if transaction is not None
                else None
            )
        lines = [
            f"Invoice: {invoice.id}",
            f"User internal: {invoice.user_id}",
            f"Plan/status: {invoice.plan_code} / {invoice.status}",
            f"Route: {invoice.network} / {invoice.asset}",
            f"Expected: {invoice.expected_received_amount}",
            f"Fee: {invoice.network_fee_amount}",
            f"Transfer: {invoice.transfer_amount}",
            f"Created/expires: {_utc_iso(invoice.created_at)} / {_utc_iso(invoice.expires_at)}",
            f"Completion: {invoice.completion_mode or '-'}",
        ]
        if transaction is None:
            lines.append("Transaction: none")
        else:
            lines.append(f"Transaction: {transaction.transaction_hash}")
        if verification is not None:
            lines.extend(
                (
                    f"Verification: {verification.decision} ({verification.decision_reason})",
                    f"Provider status/finality: {verification.provider_status} / "
                    f"{verification.finality_confirmed}",
                    f"Received: {verification.received_amount}",
                    f"Checked: {_utc_iso(verification.checked_at)}",
                )
            )
        return "\n".join(lines)
    if command == "/cases" and len(parts) == 1:
        with runtime.session_factory() as session:
            total = session.scalar(select(func.count()).select_from(SupportCase)) or 0
            cases = session.scalars(
                select(SupportCase)
                .order_by(SupportCase.updated_at.desc(), SupportCase.id)
                .limit(20)
            ).all()
            case_users = {
                user.id: user.telegram_user_id
                for user in session.scalars(
                    select(User).where(User.id.in_([item.user_id for item in cases]))
                )
            }
        if not cases:
            return "Support cases: 0"
        lines = [f"Support cases: {total} (menampilkan maksimal 20 terbaru)"]
        lines.extend(
            f"{item.id} | user {case_users.get(item.user_id, 'unknown')} | "
            f"{item.category} | {item.status} | updated {_utc_iso(item.updated_at)}"
            for item in cases
        )
        return "\n".join(lines)
    if command == "/case_new" and len(parts) == 3:
        telegram_user_id = _telegram_user_id(parts[1])
        category = parts[2].strip().lower()
        if telegram_user_id is None:
            return "Telegram User ID tidak valid."
        if not category or len(category) > 64:
            return "Kategori case tidak valid."
        with runtime.session_factory.begin() as session:
            user = session.scalar(select(User).where(User.telegram_user_id == telegram_user_id))
            if user is None:
                return "User tidak ditemukan."
            case = SupportCase(
                user_id=user.id,
                category=category,
                status="open",
                admin_note=None,
                action_taken=None,
                outcome=None,
                created_at=now,
                updated_at=now,
                resolved_at=None,
            )
            session.add(case)
            session.flush()
            session.add(
                AdminAudit(
                    actor_telegram_user_id=principal.telegram_user_id,
                    action="support_case_created",
                    target_type="support_case",
                    target_id=case.id,
                    confirmation_id=None,
                    outcome="succeeded",
                    occurred_at=now,
                )
            )
        return f"Support case dibuat: {case.id} | {category} | open"
    if command == "/case" and len(parts) == 2:
        case_id = _uuid_id(parts[1])
        if case_id is None:
            return "Support case ID tidak valid."
        with runtime.session_factory() as session:
            detail_case = session.get(SupportCase, case_id)
            if detail_case is None:
                return "Support case tidak ditemukan."
            user = session.get(User, detail_case.user_id)
        assert user is not None
        return "\n".join(
            [
                f"Case: {detail_case.id}",
                f"User: {user.telegram_user_id} | internal {user.id}",
                f"Category/status: {detail_case.category} / {detail_case.status}",
                f"Created/updated: {_utc_iso(detail_case.created_at)} / "
                f"{_utc_iso(detail_case.updated_at)}",
                "Resolved: "
                f"{_utc_iso(detail_case.resolved_at) if detail_case.resolved_at else '-'}",
                f"Admin note: {detail_case.admin_note or '-'}",
                f"Action taken: {detail_case.action_taken or '-'}",
                f"Outcome: {detail_case.outcome or '-'}",
            ]
        )
    if command == "/case_status" and len(parts) == 3:
        case_id = _uuid_id(parts[1])
        status = parts[2].strip().lower()
        if case_id is None:
            return "Support case ID tidak valid."
        if status not in {"open", "in_progress", "resolved", "rejected"}:
            return "Status case tidak valid."
        with runtime.session_factory.begin() as session:
            status_case = session.get(SupportCase, case_id, with_for_update=True)
            if status_case is None:
                return "Support case tidak ditemukan."
            status_case.status = status
            status_case.updated_at = now
            status_case.resolved_at = now if status in {"resolved", "rejected"} else None
            session.add(
                AdminAudit(
                    actor_telegram_user_id=principal.telegram_user_id,
                    action="support_case_status_changed",
                    target_type="support_case",
                    target_id=status_case.id,
                    confirmation_id=None,
                    outcome="succeeded",
                    occurred_at=now,
                )
            )
        return f"Support case {case_id}: {status}"
    if command == "/case_note" and len(parts) >= 3:
        case_id = _uuid_id(parts[1])
        note = " ".join(parts[2:]).strip()
        if case_id is None:
            return "Support case ID tidak valid."
        if not note or len(note) > 512:
            return "Catatan case tidak valid."
        with runtime.session_factory.begin() as session:
            note_case = session.get(SupportCase, case_id, with_for_update=True)
            if note_case is None:
                return "Support case tidak ditemukan."
            note_case.admin_note = note
            note_case.updated_at = now
            session.add(
                AdminAudit(
                    actor_telegram_user_id=principal.telegram_user_id,
                    action="support_case_note_updated",
                    target_type="support_case",
                    target_id=note_case.id,
                    confirmation_id=None,
                    outcome="succeeded",
                    occurred_at=now,
                )
            )
        return f"Catatan support case {case_id} disimpan."
    if command in {"/case_action", "/case_outcome"} and len(parts) >= 3:
        case_id = _uuid_id(parts[1])
        value = " ".join(parts[2:]).strip()
        if case_id is None:
            return "Support case ID tidak valid."
        if not value or len(value) > 512:
            return "Metadata case tidak valid."
        field_name = "action_taken" if command == "/case_action" else "outcome"
        audit_action = (
            "support_case_action_updated"
            if command == "/case_action"
            else "support_case_outcome_updated"
        )
        with runtime.session_factory.begin() as session:
            metadata_case = session.get(SupportCase, case_id, with_for_update=True)
            if metadata_case is None:
                return "Support case tidak ditemukan."
            setattr(metadata_case, field_name, value)
            metadata_case.updated_at = now
            session.add(
                AdminAudit(
                    actor_telegram_user_id=principal.telegram_user_id,
                    action=audit_action,
                    target_type="support_case",
                    target_id=metadata_case.id,
                    confirmation_id=None,
                    outcome="succeeded",
                    occurred_at=now,
                )
            )
        label = "Tindakan" if command == "/case_action" else "Hasil"
        return f"{label} support case {case_id} disimpan."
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
    if command == "/audit" and len(parts) == 1:
        with runtime.session_factory() as session:
            total = session.scalar(select(func.count()).select_from(AdminAudit)) or 0
            audits = session.scalars(
                select(AdminAudit).order_by(AdminAudit.occurred_at.desc(), AdminAudit.id).limit(20)
            ).all()
        if not audits:
            return "Admin audit: 0"
        lines = [f"Admin audit: {total} (menampilkan maksimal 20 terbaru)"]
        lines.extend(
            f"{_utc_iso(item.occurred_at)} | {item.action} | "
            f"{item.target_type}:{item.target_id} | {item.outcome}"
            for item in audits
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
    return "Perintah tidak dikenal. Gunakan /help untuk daftar command Owner."


def _invoice_id(value: str) -> UUID | None:
    try:
        return UUID(value)
    except ValueError:
        return None


def _uuid_id(value: str) -> UUID | None:
    try:
        return UUID(value)
    except ValueError:
        return None


def _telegram_user_id(value: str) -> int | None:
    try:
        parsed = int(value)
    except ValueError:
        return None
    return parsed if 0 < parsed <= 9_223_372_036_854_775_807 else None


def _command_name(text: str) -> str:
    first = text.strip().split(maxsplit=1)[0] if text.strip() else "empty"
    return first.split("@", 1)[0][:64]


def _positive_update_id(value: str) -> int | None:
    try:
        parsed = int(value)
    except ValueError:
        return None
    return parsed if 0 < parsed <= 9_223_372_036_854_775_807 else None


def _retry_reply_id(text: str) -> int | None:
    parts = text.strip().split()
    if len(parts) != 2 or parts[0].split("@", 1)[0] != "/retry_reply":
        return None
    return _positive_update_id(parts[1])


def _claim_reply_retry(
    runtime: AuthRuntime, *, update_id: int, principal: AdminPrincipal, now: datetime
) -> str | None:
    with runtime.session_factory.begin() as session:
        receipt = session.get(AdminBotUpdate, update_id, with_for_update=True)
        if receipt is None or receipt.actor_telegram_user_id != principal.telegram_user_id:
            return None
        retry_at = receipt.finalized_at
        if retry_at is not None and retry_at.tzinfo is None:
            retry_at = retry_at.replace(tzinfo=UTC)
        stale_retry = (
            receipt.status in ("reply_pending", "reply_retrying")
            and retry_at is not None
            and retry_at <= now - timedelta(minutes=2)
        )
        if receipt.status != "delivery_failed" and not stale_retry:
            return None
        receipt.status = "reply_retrying"
        receipt.finalized_at = now
        return receipt.command_name


def _finish_reply_retry(runtime: AuthRuntime, *, update_id: int, delivered: bool) -> None:
    with runtime.session_factory.begin() as session:
        receipt = session.get(AdminBotUpdate, update_id, with_for_update=True)
        if receipt is None or receipt.status != "reply_retrying":
            return
        receipt.status = "acknowledged" if delivered else "delivery_failed"
        receipt.finalized_at = datetime.now(UTC)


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


def _finalize_update(
    runtime: AuthRuntime, update_id: int, *, status: str, expected: str = "processing"
) -> None:
    with runtime.session_factory.begin() as session:
        receipt = session.get(AdminBotUpdate, update_id, with_for_update=True)
        if receipt is None or receipt.status != expected:
            return
        receipt.status = status
        receipt.finalized_at = datetime.now(UTC)
