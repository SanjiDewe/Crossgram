"""Create identity, session, subscription, quota, and AI request metadata tables.

Revision ID: 20261129_0001
Revises: None
Create Date: 2026-11-29
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "20261129_0001"
down_revision: str | None = None
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "users",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("oidc_subject", sa.String(length=255), nullable=False),
        sa.Column("telegram_user_id", sa.BigInteger(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.PrimaryKeyConstraint("id", name="pk_users"),
        sa.UniqueConstraint("oidc_subject", name="uq_users_oidc_subject"),
        sa.UniqueConstraint("telegram_user_id", name="uq_users_telegram_user_id"),
    )
    op.create_index("ix_users_oidc_subject", "users", ["oidc_subject"])
    op.create_index("ix_users_telegram_user_id", "users", ["telegram_user_id"])

    op.create_table(
        "oidc_login_attempts",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("state_hash", sa.LargeBinary(length=32), nullable=False),
        sa.Column("nonce_hash", sa.LargeBinary(length=32), nullable=False),
        sa.Column("code_challenge", sa.String(length=43), nullable=False),
        sa.Column("redirect_uri", sa.String(length=2048), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("consumed_at", sa.DateTime(timezone=True), nullable=True),
        sa.PrimaryKeyConstraint("id", name="pk_oidc_login_attempts"),
        sa.UniqueConstraint("state_hash", name="uq_oidc_login_attempts_state_hash"),
    )
    op.create_index(
        "ix_oidc_login_attempts_expires_at",
        "oidc_login_attempts",
        ["expires_at"],
    )

    op.create_table(
        "device_bindings",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("public_key_thumbprint", sa.String(length=128), nullable=False),
        sa.Column("public_key", sa.LargeBinary(length=32), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("last_seen_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("revoked_at", sa.DateTime(timezone=True), nullable=True),
        sa.ForeignKeyConstraint(
            ["user_id"], ["users.id"], name="fk_device_bindings_user_id_users", ondelete="CASCADE"
        ),
        sa.PrimaryKeyConstraint("id", name="pk_device_bindings"),
        sa.UniqueConstraint(
            "public_key_thumbprint",
            name="uq_device_bindings_public_key_thumbprint",
        ),
    )
    op.create_index("ix_device_bindings_user_id", "device_bindings", ["user_id"])
    op.create_index(
        "uq_device_bindings_one_active_per_user",
        "device_bindings",
        ["user_id"],
        unique=True,
        postgresql_where=sa.text("revoked_at IS NULL"),
    )

    op.create_table(
        "device_challenges",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("public_key", sa.LargeBinary(length=32), nullable=False),
        sa.Column("public_key_thumbprint", sa.String(length=128), nullable=False),
        sa.Column("nonce_hash", sa.LargeBinary(length=32), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("consumed_at", sa.DateTime(timezone=True), nullable=True),
        sa.ForeignKeyConstraint(
            ["user_id"],
            ["users.id"],
            name="fk_device_challenges_user_id_users",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_device_challenges"),
        sa.UniqueConstraint("nonce_hash", name="uq_device_challenges_nonce_hash"),
    )
    op.create_index("ix_device_challenges_user_id", "device_challenges", ["user_id"])
    op.create_index(
        "ix_device_challenges_public_key_thumbprint",
        "device_challenges",
        ["public_key_thumbprint"],
    )
    op.create_index(
        "ix_device_challenges_expires_at",
        "device_challenges",
        ["expires_at"],
    )

    op.create_table(
        "app_sessions",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("device_binding_id", sa.Uuid(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("revoked_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("revocation_reason", sa.String(length=64), nullable=True),
        sa.ForeignKeyConstraint(
            ["user_id"], ["users.id"], name="fk_app_sessions_user_id_users", ondelete="CASCADE"
        ),
        sa.ForeignKeyConstraint(
            ["device_binding_id"],
            ["device_bindings.id"],
            name="fk_app_sessions_device_binding_id_device_bindings",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_app_sessions"),
    )
    op.create_index("ix_app_sessions_user_id", "app_sessions", ["user_id"])
    op.create_index(
        "ix_app_sessions_device_binding_id",
        "app_sessions",
        ["device_binding_id"],
    )
    op.create_index("ix_app_sessions_expires_at", "app_sessions", ["expires_at"])

    op.create_table(
        "refresh_credentials",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("app_session_id", sa.Uuid(), nullable=False),
        sa.Column("token_hash", sa.LargeBinary(length=32), nullable=False),
        sa.Column("issued_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("used_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("revoked_at", sa.DateTime(timezone=True), nullable=True),
        sa.ForeignKeyConstraint(
            ["app_session_id"],
            ["app_sessions.id"],
            name="fk_refresh_credentials_app_session_id_app_sessions",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_refresh_credentials"),
        sa.UniqueConstraint("token_hash", name="uq_refresh_credentials_token_hash"),
    )
    op.create_index(
        "ix_refresh_credentials_app_session_id",
        "refresh_credentials",
        ["app_session_id"],
    )
    op.create_index(
        "ix_refresh_credentials_expires_at",
        "refresh_credentials",
        ["expires_at"],
    )

    op.create_table(
        "access_proofs",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("app_session_id", sa.Uuid(), nullable=False),
        sa.Column("jti_hash", sa.LargeBinary(length=32), nullable=False),
        sa.Column("accepted_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(
            ["app_session_id"],
            ["app_sessions.id"],
            name="fk_access_proofs_app_session_id_app_sessions",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_access_proofs"),
        sa.UniqueConstraint(
            "app_session_id",
            "jti_hash",
            name="uq_access_proof_session_jti",
        ),
    )
    op.create_index(
        "ix_access_proofs_app_session_id",
        "access_proofs",
        ["app_session_id"],
    )

    op.create_table(
        "subscriptions",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("plan_code", sa.String(length=64), nullable=False),
        sa.Column("status", sa.String(length=16), nullable=False),
        sa.Column("starts_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("ends_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("queue_position", sa.Integer(), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.CheckConstraint("ends_at > starts_at", name="positive_duration"),
        sa.CheckConstraint(
            "queue_position IS NULL OR queue_position BETWEEN 1 AND 3",
            name="queue_position_range",
        ),
        sa.ForeignKeyConstraint(
            ["user_id"], ["users.id"], name="fk_subscriptions_user_id_users", ondelete="CASCADE"
        ),
        sa.PrimaryKeyConstraint("id", name="pk_subscriptions"),
        sa.UniqueConstraint(
            "user_id", "queue_position", name="uq_subscription_queue_slot"
        ),
    )
    op.create_index("ix_subscriptions_user_id", "subscriptions", ["user_id"])
    op.create_index(
        "uq_subscriptions_one_active_per_user",
        "subscriptions",
        ["user_id"],
        unique=True,
        postgresql_where=sa.text("status = 'active'"),
    )

    op.create_table(
        "ai_requests",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("request_key", sa.String(length=128), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("subscription_id", sa.Uuid(), nullable=False),
        sa.Column("kind", sa.String(length=32), nullable=False),
        sa.Column("status", sa.String(length=32), nullable=False),
        sa.Column("provider_request_id", sa.String(length=255), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("cancel_requested_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("finalized_at", sa.DateTime(timezone=True), nullable=True),
        sa.CheckConstraint(
            "kind IN ('translation', 'speech_recognition')",
            name="known_kind",
        ),
        sa.CheckConstraint(
            "status IN ('processing', 'cancel_requested', 'cancelled', "
            "'succeeded', 'failed', 'reconciliation_required')",
            name="known_status",
        ),
        sa.ForeignKeyConstraint(
            ["user_id"], ["users.id"], name="fk_ai_requests_user_id_users", ondelete="CASCADE"
        ),
        sa.ForeignKeyConstraint(
            ["subscription_id"],
            ["subscriptions.id"],
            name="fk_ai_requests_subscription_id_subscriptions",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_ai_requests"),
        sa.UniqueConstraint("request_key", name="uq_ai_requests_request_key"),
    )
    op.create_index("ix_ai_requests_user_id", "ai_requests", ["user_id"])
    op.create_index(
        "ix_ai_requests_subscription_id",
        "ai_requests",
        ["subscription_id"],
    )
    op.create_index("ix_ai_requests_status", "ai_requests", ["status"])

    op.create_table(
        "quota_balances",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("subscription_id", sa.Uuid(), nullable=False),
        sa.Column("kind", sa.String(length=32), nullable=False),
        sa.Column("limit_units", sa.BigInteger(), nullable=False),
        sa.Column("consumed_units", sa.BigInteger(), nullable=False),
        sa.Column("reserved_units", sa.BigInteger(), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.CheckConstraint("limit_units >= 0", name="non_negative_limit"),
        sa.CheckConstraint(
            "consumed_units >= 0", name="non_negative_consumed"
        ),
        sa.CheckConstraint(
            "reserved_units >= 0", name="non_negative_reserved"
        ),
        sa.CheckConstraint(
            "consumed_units + reserved_units <= limit_units",
            name="within_limit",
        ),
        sa.CheckConstraint(
            "kind IN ('text_characters', 'stt_seconds')",
            name="known_kind",
        ),
        sa.ForeignKeyConstraint(
            ["subscription_id"],
            ["subscriptions.id"],
            name="fk_quota_balances_subscription_id_subscriptions",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_quota_balances"),
        sa.UniqueConstraint(
            "subscription_id", "kind", name="uq_quota_kind_per_subscription"
        ),
    )
    op.create_index(
        "ix_quota_balances_subscription_id",
        "quota_balances",
        ["subscription_id"],
    )

    op.create_table(
        "usage_reservations",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("request_key", sa.String(length=128), nullable=False),
        sa.Column("subscription_id", sa.Uuid(), nullable=False),
        sa.Column("kind", sa.String(length=32), nullable=False),
        sa.Column("reserved_units", sa.BigInteger(), nullable=False),
        sa.Column("settled_units", sa.BigInteger(), nullable=True),
        sa.Column("status", sa.String(length=16), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("finalized_at", sa.DateTime(timezone=True), nullable=True),
        sa.CheckConstraint("reserved_units > 0", name="positive_reserved_units"),
        sa.CheckConstraint(
            "settled_units IS NULL OR settled_units >= 0",
            name="non_negative_settled_units",
        ),
        sa.CheckConstraint(
            "settled_units IS NULL OR settled_units <= reserved_units",
            name="settled_within_reservation",
        ),
        sa.CheckConstraint(
            "kind IN ('text_characters', 'stt_seconds')",
            name="known_kind",
        ),
        sa.CheckConstraint(
            "status IN ('active', 'settled', 'released')",
            name="known_status",
        ),
        sa.ForeignKeyConstraint(
            ["subscription_id"],
            ["subscriptions.id"],
            name="fk_usage_reservations_subscription_id_subscriptions",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_usage_reservations"),
        sa.UniqueConstraint("request_key", name="uq_usage_reservations_request_key"),
    )
    op.create_index(
        "ix_usage_reservations_subscription_id",
        "usage_reservations",
        ["subscription_id"],
    )


def downgrade() -> None:
    op.drop_table("usage_reservations")
    op.drop_table("quota_balances")
    op.drop_table("ai_requests")
    op.drop_table("subscriptions")
    op.drop_table("access_proofs")
    op.drop_table("refresh_credentials")
    op.drop_table("app_sessions")
    op.drop_table("device_challenges")
    op.drop_table("device_bindings")
    op.drop_table("oidc_login_attempts")
    op.drop_table("users")
