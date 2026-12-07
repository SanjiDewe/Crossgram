"""Persistent metadata models.

This module deliberately contains no message, audio, transcription, prompt,
context, or translation payload columns.
"""

from datetime import date, datetime
from decimal import Decimal
from uuid import UUID, uuid4

from sqlalchemy import (
    BigInteger,
    CheckConstraint,
    Date,
    DateTime,
    ForeignKey,
    Index,
    LargeBinary,
    Numeric,
    String,
    UniqueConstraint,
    text,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from sanovabase.db.base import Base


def _uuid() -> UUID:
    return uuid4()


def _invoice_reference() -> str:
    return f"internal:{uuid4()}"


class User(Base):
    __tablename__ = "users"
    __table_args__ = (
        UniqueConstraint("oidc_subject", name="uq_users_oidc_subject"),
        UniqueConstraint("telegram_user_id", name="uq_users_telegram_user_id"),
    )

    id: Mapped[UUID] = mapped_column(primary_key=True, default=_uuid)
    oidc_subject: Mapped[str] = mapped_column(String(255), index=True)
    telegram_user_id: Mapped[int] = mapped_column(BigInteger, index=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))

    devices: Mapped[list[DeviceBinding]] = relationship(back_populates="user")
    device_challenges: Mapped[list[DeviceChallenge]] = relationship(back_populates="user")
    app_sessions: Mapped[list[AppSession]] = relationship(back_populates="user")
    subscriptions: Mapped[list[Subscription]] = relationship(back_populates="user")
    payment_invoices: Mapped[list[PaymentInvoice]] = relationship(back_populates="user")
    admin_confirmations: Mapped[list[AdminConfirmation]] = relationship(back_populates="user")
    paid_entitlements: Mapped[list[PaidEntitlement]] = relationship(back_populates="user")
    support_cases: Mapped[list[SupportCase]] = relationship(back_populates="user")


class OidcLoginAttempt(Base):
    __tablename__ = "oidc_login_attempts"

    id: Mapped[UUID] = mapped_column(primary_key=True, default=_uuid)
    state_hash: Mapped[bytes] = mapped_column(LargeBinary(32), unique=True)
    nonce_hash: Mapped[bytes] = mapped_column(LargeBinary(32))
    code_challenge: Mapped[str] = mapped_column(String(43))
    redirect_uri: Mapped[str] = mapped_column(String(2048))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), index=True)
    consumed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))


class DeviceBinding(Base):
    __tablename__ = "device_bindings"
    __table_args__ = (
        Index(
            "uq_device_bindings_one_active_per_user",
            "user_id",
            unique=True,
            postgresql_where=text("revoked_at IS NULL"),
            sqlite_where=text("revoked_at IS NULL"),
        ),
    )

    id: Mapped[UUID] = mapped_column(primary_key=True, default=_uuid)
    user_id: Mapped[UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"),
        index=True,
    )
    public_key_thumbprint: Mapped[str] = mapped_column(String(128), unique=True)
    public_key: Mapped[bytes] = mapped_column(LargeBinary(32))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    last_seen_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    revoked_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

    user: Mapped[User] = relationship(back_populates="devices")
    app_sessions: Mapped[list[AppSession]] = relationship(back_populates="device_binding")


class DeviceChallenge(Base):
    __tablename__ = "device_challenges"

    id: Mapped[UUID] = mapped_column(primary_key=True, default=_uuid)
    user_id: Mapped[UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"),
        index=True,
    )
    public_key: Mapped[bytes] = mapped_column(LargeBinary(32))
    public_key_thumbprint: Mapped[str] = mapped_column(String(128), index=True)
    nonce_hash: Mapped[bytes] = mapped_column(LargeBinary(32), unique=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), index=True)
    consumed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

    user: Mapped[User] = relationship(back_populates="device_challenges")


class AppSession(Base):
    __tablename__ = "app_sessions"

    id: Mapped[UUID] = mapped_column(primary_key=True, default=_uuid)
    user_id: Mapped[UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"),
        index=True,
    )
    device_binding_id: Mapped[UUID] = mapped_column(
        ForeignKey("device_bindings.id", ondelete="CASCADE"),
        index=True,
    )
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), index=True)
    revoked_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    revocation_reason: Mapped[str | None] = mapped_column(String(64))

    user: Mapped[User] = relationship(back_populates="app_sessions")
    device_binding: Mapped[DeviceBinding] = relationship(back_populates="app_sessions")
    refresh_credentials: Mapped[list[RefreshCredential]] = relationship(
        back_populates="app_session"
    )
    access_proofs: Mapped[list[AccessProof]] = relationship(back_populates="app_session")


class RefreshCredential(Base):
    __tablename__ = "refresh_credentials"

    id: Mapped[UUID] = mapped_column(primary_key=True, default=_uuid)
    app_session_id: Mapped[UUID] = mapped_column(
        ForeignKey("app_sessions.id", ondelete="CASCADE"),
        index=True,
    )
    token_hash: Mapped[bytes] = mapped_column(LargeBinary(32), unique=True)
    issued_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), index=True)
    used_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    revoked_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

    app_session: Mapped[AppSession] = relationship(back_populates="refresh_credentials")


class AccessProof(Base):
    __tablename__ = "access_proofs"
    __table_args__ = (
        UniqueConstraint("app_session_id", "jti_hash", name="uq_access_proof_session_jti"),
    )

    id: Mapped[UUID] = mapped_column(primary_key=True, default=_uuid)
    app_session_id: Mapped[UUID] = mapped_column(
        ForeignKey("app_sessions.id", ondelete="CASCADE"),
        index=True,
    )
    jti_hash: Mapped[bytes] = mapped_column(LargeBinary(32))
    accepted_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))

    app_session: Mapped[AppSession] = relationship(back_populates="access_proofs")


class Subscription(Base):
    __tablename__ = "subscriptions"
    __table_args__ = (
        CheckConstraint(
            "ends_at > starts_at",
            name="positive_duration",
        ),
        CheckConstraint(
            "queue_position IS NULL OR queue_position BETWEEN 1 AND 3",
            name="queue_position_range",
        ),
        CheckConstraint(
            "status IN ('active', 'queued', 'expired', 'trial_active')",
            name="known_status",
        ),
        CheckConstraint(
            "(status != 'trial_active' OR "
            "(plan_code = 'sanovabase_free_trial' AND queue_position IS NULL "
            "AND activation_reference IS NULL)) AND "
            "(plan_code != 'sanovabase_free_trial' OR status IN ('trial_active', 'expired'))",
            name="trial_status_matches_plan",
        ),
        Index(
            "uq_subscriptions_one_active_per_user",
            "user_id",
            unique=True,
            postgresql_where=text("status = 'active'"),
            sqlite_where=text("status = 'active'"),
        ),
        UniqueConstraint("user_id", "queue_position", name="uq_subscription_queue_slot"),
        Index(
            "uq_subscriptions_one_free_trial_per_user",
            "user_id",
            unique=True,
            postgresql_where=text("plan_code = 'sanovabase_free_trial'"),
            sqlite_where=text("plan_code = 'sanovabase_free_trial'"),
        ),
    )

    id: Mapped[UUID] = mapped_column(primary_key=True, default=_uuid)
    user_id: Mapped[UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"),
        index=True,
    )
    plan_code: Mapped[str] = mapped_column(String(64))
    activation_reference: Mapped[str | None] = mapped_column(String(128), unique=True)
    status: Mapped[str] = mapped_column(String(16))
    starts_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    ends_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    queue_position: Mapped[int | None]
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))

    user: Mapped[User] = relationship(back_populates="subscriptions")
    quota_balances: Mapped[list[QuotaBalance]] = relationship(
        back_populates="subscription",
    )
    usage_reservations: Mapped[list[UsageReservation]] = relationship(
        back_populates="subscription",
    )
    ai_requests: Mapped[list[AiRequest]] = relationship(back_populates="subscription")
    trial_daily_usage: Mapped[list[TrialDailyRequestUsage]] = relationship(
        back_populates="subscription",
    )


class TrialDailyRequestUsage(Base):
    __tablename__ = "trial_daily_request_usage"
    __table_args__ = (
        UniqueConstraint(
            "subscription_id",
            "usage_date",
            "kind",
            name="uq_trial_daily_request_usage_window",
        ),
        CheckConstraint("kind IN ('text', 'voice')", name="known_kind"),
        CheckConstraint(
            "(kind = 'text' AND request_count BETWEEN 0 AND 15) OR "
            "(kind = 'voice' AND request_count BETWEEN 0 AND 5)",
            name="within_daily_limit",
        ),
    )

    id: Mapped[UUID] = mapped_column(primary_key=True, default=_uuid)
    subscription_id: Mapped[UUID] = mapped_column(
        ForeignKey("subscriptions.id", ondelete="CASCADE"),
        index=True,
    )
    usage_date: Mapped[date] = mapped_column(Date)
    kind: Mapped[str] = mapped_column(String(16))
    request_count: Mapped[int] = mapped_column(BigInteger, default=0)
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))

    subscription: Mapped[Subscription] = relationship(back_populates="trial_daily_usage")


class AiRequest(Base):
    __tablename__ = "ai_requests"
    __table_args__ = (
        CheckConstraint(
            "kind IN ('translation', 'speech_recognition')",
            name="known_kind",
        ),
        CheckConstraint(
            "status IN ('processing', 'cancel_requested', 'cancelled', "
            "'succeeded', 'failed', 'reconciliation_required')",
            name="known_status",
        ),
    )

    id: Mapped[UUID] = mapped_column(primary_key=True, default=_uuid)
    request_key: Mapped[str] = mapped_column(String(128), unique=True)
    user_id: Mapped[UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"),
        index=True,
    )
    subscription_id: Mapped[UUID] = mapped_column(
        ForeignKey("subscriptions.id", ondelete="CASCADE"),
        index=True,
    )
    kind: Mapped[str] = mapped_column(String(32))
    status: Mapped[str] = mapped_column(String(32), index=True)
    provider_request_id: Mapped[str | None] = mapped_column(String(255))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    cancel_requested_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    finalized_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

    subscription: Mapped[Subscription] = relationship(back_populates="ai_requests")


class QuotaBalance(Base):
    __tablename__ = "quota_balances"
    __table_args__ = (
        UniqueConstraint("subscription_id", "kind", name="uq_quota_kind_per_subscription"),
        CheckConstraint("limit_units >= 0", name="non_negative_limit"),
        CheckConstraint("consumed_units >= 0", name="non_negative_consumed"),
        CheckConstraint("reserved_units >= 0", name="non_negative_reserved"),
        CheckConstraint(
            "consumed_units + reserved_units <= limit_units",
            name="within_limit",
        ),
        CheckConstraint("kind IN ('text_characters', 'stt_seconds')", name="known_kind"),
    )

    id: Mapped[UUID] = mapped_column(primary_key=True, default=_uuid)
    subscription_id: Mapped[UUID] = mapped_column(
        ForeignKey("subscriptions.id", ondelete="CASCADE"),
        index=True,
    )
    kind: Mapped[str] = mapped_column(String(32))
    limit_units: Mapped[int] = mapped_column(BigInteger)
    consumed_units: Mapped[int] = mapped_column(BigInteger, default=0)
    reserved_units: Mapped[int] = mapped_column(BigInteger, default=0)
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))

    subscription: Mapped[Subscription] = relationship(back_populates="quota_balances")


class UsageReservation(Base):
    __tablename__ = "usage_reservations"
    __table_args__ = (
        CheckConstraint("reserved_units > 0", name="positive_reserved_units"),
        CheckConstraint(
            "settled_units IS NULL OR settled_units >= 0",
            name="non_negative_settled_units",
        ),
        CheckConstraint(
            "settled_units IS NULL OR settled_units <= reserved_units",
            name="settled_within_reservation",
        ),
        CheckConstraint(
            "kind IN ('text_characters', 'stt_seconds')",
            name="known_kind",
        ),
        CheckConstraint(
            "status IN ('active', 'settled', 'released')",
            name="known_status",
        ),
    )

    id: Mapped[UUID] = mapped_column(primary_key=True, default=_uuid)
    request_key: Mapped[str] = mapped_column(String(128), unique=True)
    subscription_id: Mapped[UUID] = mapped_column(
        ForeignKey("subscriptions.id", ondelete="CASCADE"),
        index=True,
    )
    kind: Mapped[str] = mapped_column(String(32))
    reserved_units: Mapped[int] = mapped_column(BigInteger)
    settled_units: Mapped[int | None] = mapped_column(BigInteger)
    status: Mapped[str] = mapped_column(String(16), default="active")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    finalized_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

    subscription: Mapped[Subscription] = relationship(
        back_populates="usage_reservations",
    )


class PaidEntitlement(Base):
    __tablename__ = "paid_entitlements"
    __table_args__ = (
        CheckConstraint(
            "status IN ('waiting_capacity', 'promoted')",
            name="known_status",
        ),
        CheckConstraint(
            "(status = 'waiting_capacity' AND promoted_subscription_id IS NULL) OR "
            "(status = 'promoted' AND promoted_subscription_id IS NOT NULL)",
            name="promotion_matches_status",
        ),
    )

    id: Mapped[UUID] = mapped_column(primary_key=True, default=_uuid)
    user_id: Mapped[UUID] = mapped_column(ForeignKey("users.id", ondelete="RESTRICT"), index=True)
    plan_code: Mapped[str] = mapped_column(String(64))
    activation_reference: Mapped[str] = mapped_column(String(128), unique=True)
    status: Mapped[str] = mapped_column(String(32), index=True)
    paid_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), index=True)
    promoted_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    promoted_subscription_id: Mapped[UUID | None] = mapped_column(
        ForeignKey("subscriptions.id", ondelete="RESTRICT"), unique=True
    )

    user: Mapped[User] = relationship(back_populates="paid_entitlements")


class PaymentInvoice(Base):
    __tablename__ = "payment_invoices"
    __table_args__ = (
        CheckConstraint(
            "status IN ('pending', 'expired', 'complete', 'manual_review', 'verification_failed')",
            name="known_status",
        ),
        CheckConstraint("expires_at > created_at", name="positive_lifetime"),
        CheckConstraint("fiat_amount > 0", name="positive_fiat_amount"),
        CheckConstraint("expected_received_amount > 0", name="positive_expected_amount"),
        CheckConstraint("transfer_amount > 0", name="positive_transfer_amount"),
        CheckConstraint(
            "transfer_amount = expected_received_amount + network_fee_amount",
            name="transfer_matches_expected_plus_fee",
        ),
        CheckConstraint("network_fee_amount >= 0", name="non_negative_fee"),
        CheckConstraint(
            "completion_mode IS NULL OR completion_mode IN ('chain', 'manual')",
            name="known_completion_mode",
        ),
        CheckConstraint(
            "(status = 'complete' AND completion_mode IS NOT NULL) OR "
            "(status <> 'complete' AND completion_mode IS NULL)",
            name="completion_mode_matches_status",
        ),
        CheckConstraint(
            "status <> 'complete' OR "
            "((subscription_id IS NOT NULL AND paid_entitlement_id IS NULL) OR "
            "(subscription_id IS NULL AND paid_entitlement_id IS NOT NULL))",
            name="complete_has_one_entitlement_target",
        ),
        CheckConstraint(
            "status = 'complete' OR (subscription_id IS NULL AND paid_entitlement_id IS NULL)",
            name="noncomplete_has_no_entitlement_target",
        ),
    )

    id: Mapped[UUID] = mapped_column(primary_key=True, default=_uuid)
    issuance_reference: Mapped[str] = mapped_column(
        String(128), unique=True, default=_invoice_reference
    )
    user_id: Mapped[UUID] = mapped_column(ForeignKey("users.id", ondelete="RESTRICT"), index=True)
    subscription_id: Mapped[UUID | None] = mapped_column(
        ForeignKey("subscriptions.id", ondelete="RESTRICT"), unique=True
    )
    paid_entitlement_id: Mapped[UUID | None] = mapped_column(
        ForeignKey("paid_entitlements.id", ondelete="RESTRICT"), unique=True
    )
    plan_code: Mapped[str] = mapped_column(String(64))
    status: Mapped[str] = mapped_column(String(32), index=True)
    completion_mode: Mapped[str | None] = mapped_column(String(16))
    network: Mapped[str] = mapped_column(String(64))
    asset: Mapped[str] = mapped_column(String(32))
    token_contract: Mapped[str | None] = mapped_column(String(255))
    recipient_address: Mapped[str] = mapped_column(String(255))
    fiat_currency: Mapped[str] = mapped_column(String(8))
    fiat_amount: Mapped[Decimal] = mapped_column(Numeric(24, 8))
    quoted_asset_per_fiat: Mapped[Decimal] = mapped_column(Numeric(38, 18))
    expected_received_amount: Mapped[Decimal] = mapped_column(Numeric(38, 18))
    network_fee_amount: Mapped[Decimal] = mapped_column(Numeric(38, 18))
    transfer_amount: Mapped[Decimal] = mapped_column(Numeric(38, 18))
    price_source: Mapped[str] = mapped_column(String(128))
    price_observed_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), index=True)
    completed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

    user: Mapped[User] = relationship(back_populates="payment_invoices")
    transactions: Mapped[list[PaymentTransaction]] = relationship(back_populates="invoice")


class PaymentTransaction(Base):
    __tablename__ = "payment_transactions"

    id: Mapped[UUID] = mapped_column(primary_key=True, default=_uuid)
    invoice_id: Mapped[UUID] = mapped_column(
        ForeignKey("payment_invoices.id", ondelete="RESTRICT"), index=True
    )
    transaction_hash: Mapped[str] = mapped_column(String(255), unique=True)
    first_seen_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))

    invoice: Mapped[PaymentInvoice] = relationship(back_populates="transactions")
    verifications: Mapped[list[PaymentVerification]] = relationship(back_populates="transaction")


class PaymentVerification(Base):
    __tablename__ = "payment_verifications"
    __table_args__ = (
        CheckConstraint(
            "decision IN ('complete', 'not_final', 'manual_review', 'rejected')",
            name="known_decision",
        ),
        CheckConstraint("received_amount >= 0", name="non_negative_received_amount"),
    )

    id: Mapped[UUID] = mapped_column(primary_key=True, default=_uuid)
    transaction_id: Mapped[UUID] = mapped_column(
        ForeignKey("payment_transactions.id", ondelete="RESTRICT"), index=True
    )
    trusted_source: Mapped[str] = mapped_column(String(128))
    source_reference: Mapped[str] = mapped_column(String(255), unique=True)
    provider_status: Mapped[str] = mapped_column(String(32))
    decision: Mapped[str] = mapped_column(String(32), index=True)
    decision_reason: Mapped[str] = mapped_column(String(64))
    finality_confirmed: Mapped[bool]
    network: Mapped[str] = mapped_column(String(64))
    asset: Mapped[str] = mapped_column(String(32))
    token_contract: Mapped[str | None] = mapped_column(String(255))
    recipient_address: Mapped[str] = mapped_column(String(255))
    received_amount: Mapped[Decimal] = mapped_column(Numeric(38, 18))
    checked_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))

    transaction: Mapped[PaymentTransaction] = relationship(back_populates="verifications")


class AdminConfirmation(Base):
    __tablename__ = "admin_confirmations"
    __table_args__ = (CheckConstraint("expires_at > created_at", name="positive_lifetime"),)

    id: Mapped[UUID] = mapped_column(primary_key=True, default=_uuid)
    user_id: Mapped[UUID] = mapped_column(ForeignKey("users.id", ondelete="RESTRICT"), index=True)
    actor_telegram_user_id: Mapped[int] = mapped_column(BigInteger, index=True)
    action: Mapped[str] = mapped_column(String(64))
    target_type: Mapped[str] = mapped_column(String(32))
    target_id: Mapped[UUID]
    token_hash: Mapped[bytes] = mapped_column(LargeBinary(32), unique=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), index=True)
    consumed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

    user: Mapped[User] = relationship(back_populates="admin_confirmations")


class AdminAudit(Base):
    __tablename__ = "admin_audits"

    id: Mapped[UUID] = mapped_column(primary_key=True, default=_uuid)
    actor_telegram_user_id: Mapped[int] = mapped_column(BigInteger, index=True)
    action: Mapped[str] = mapped_column(String(64), index=True)
    target_type: Mapped[str] = mapped_column(String(32))
    target_id: Mapped[UUID]
    confirmation_id: Mapped[UUID | None] = mapped_column(
        ForeignKey("admin_confirmations.id", ondelete="RESTRICT")
    )
    outcome: Mapped[str] = mapped_column(String(32))
    occurred_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), index=True)


class AdminBotUpdate(Base):
    __tablename__ = "admin_bot_updates"
    __table_args__ = (
        CheckConstraint(
            "status IN ('processing', 'reply_pending', 'reply_retrying', "
            "'completed', 'acknowledged', 'delivery_failed', 'action_failed', 'legacy_unknown')",
            name="known_status",
        ),
    )

    update_id: Mapped[int] = mapped_column(BigInteger, primary_key=True)
    actor_telegram_user_id: Mapped[int] = mapped_column(BigInteger, index=True)
    command_name: Mapped[str] = mapped_column(String(64))
    status: Mapped[str] = mapped_column(String(32), index=True)
    received_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    finalized_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))


class SupportCase(Base):
    """Operational support metadata; never store user message/content here."""

    __tablename__ = "support_cases"
    __table_args__ = (
        CheckConstraint(
            "status IN ('open', 'in_progress', 'resolved', 'rejected')",
            name="known_status",
        ),
    )

    id: Mapped[UUID] = mapped_column(primary_key=True, default=_uuid)
    user_id: Mapped[UUID] = mapped_column(
        ForeignKey("users.id", ondelete="RESTRICT"),
        index=True,
    )
    category: Mapped[str] = mapped_column(String(64))
    status: Mapped[str] = mapped_column(String(16), index=True)
    admin_note: Mapped[str | None] = mapped_column(String(512))
    action_taken: Mapped[str | None] = mapped_column(String(512))
    outcome: Mapped[str | None] = mapped_column(String(512))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), index=True)
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    resolved_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

    user: Mapped[User] = relationship(back_populates="support_cases")
