"""Add Owner confirmation, audit, and invoice completion mode metadata.

Revision ID: 20261130_0004
Revises: 20261130_0003
Create Date: 2026-11-30
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "20261130_0004"
down_revision: str | None = "20261130_0003"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "payment_invoices",
        sa.Column("completion_mode", sa.String(length=16), nullable=True),
    )
    op.execute(
        "UPDATE payment_invoices SET completion_mode = 'chain' "
        "WHERE status = 'complete' AND completion_mode IS NULL"
    )
    op.create_check_constraint(
        "known_completion_mode",
        "payment_invoices",
        "completion_mode IS NULL OR completion_mode IN ('chain', 'manual')",
    )
    op.create_check_constraint(
        "completion_mode_matches_status",
        "payment_invoices",
        "(status = 'complete' AND completion_mode IS NOT NULL) OR "
        "(status <> 'complete' AND completion_mode IS NULL)",
    )
    op.create_table(
        "admin_confirmations",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("actor_telegram_user_id", sa.BigInteger(), nullable=False),
        sa.Column("action", sa.String(length=64), nullable=False),
        sa.Column("target_type", sa.String(length=32), nullable=False),
        sa.Column("target_id", sa.Uuid(), nullable=False),
        sa.Column("token_hash", sa.LargeBinary(length=32), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("consumed_at", sa.DateTime(timezone=True), nullable=True),
        sa.CheckConstraint("expires_at > created_at", name="positive_lifetime"),
        sa.ForeignKeyConstraint(
            ["user_id"],
            ["users.id"],
            name="fk_admin_confirmations_user_id_users",
            ondelete="RESTRICT",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_admin_confirmations"),
        sa.UniqueConstraint("token_hash", name="uq_admin_confirmations_token_hash"),
    )
    op.create_index("ix_admin_confirmations_user_id", "admin_confirmations", ["user_id"])
    op.create_index(
        "ix_admin_confirmations_actor_telegram_user_id",
        "admin_confirmations",
        ["actor_telegram_user_id"],
    )
    op.create_index("ix_admin_confirmations_expires_at", "admin_confirmations", ["expires_at"])

    op.create_table(
        "admin_audits",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("actor_telegram_user_id", sa.BigInteger(), nullable=False),
        sa.Column("action", sa.String(length=64), nullable=False),
        sa.Column("target_type", sa.String(length=32), nullable=False),
        sa.Column("target_id", sa.Uuid(), nullable=False),
        sa.Column("confirmation_id", sa.Uuid(), nullable=True),
        sa.Column("outcome", sa.String(length=32), nullable=False),
        sa.Column("occurred_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(
            ["confirmation_id"],
            ["admin_confirmations.id"],
            name="fk_admin_audits_confirmation_id_admin_confirmations",
            ondelete="RESTRICT",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_admin_audits"),
    )
    op.create_index(
        "ix_admin_audits_actor_telegram_user_id",
        "admin_audits",
        ["actor_telegram_user_id"],
    )
    op.create_index("ix_admin_audits_action", "admin_audits", ["action"])
    op.create_index("ix_admin_audits_occurred_at", "admin_audits", ["occurred_at"])


def downgrade() -> None:
    op.drop_table("admin_audits")
    op.drop_table("admin_confirmations")
    op.drop_constraint(
        "ck_payment_invoices_completion_mode_matches_status",
        "payment_invoices",
        type_="check",
    )
    op.drop_constraint(
        "ck_payment_invoices_known_completion_mode",
        "payment_invoices",
        type_="check",
    )
    op.drop_column("payment_invoices", "completion_mode")
