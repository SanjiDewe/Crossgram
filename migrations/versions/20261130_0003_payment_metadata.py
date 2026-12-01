"""Add payment invoice and trusted verification metadata.

Revision ID: 20261130_0003
Revises: 20261130_0002
Create Date: 2026-11-30
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "20261130_0003"
down_revision: str | None = "20261130_0002"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "payment_invoices",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("subscription_id", sa.Uuid(), nullable=True),
        sa.Column("plan_code", sa.String(length=64), nullable=False),
        sa.Column("status", sa.String(length=32), nullable=False),
        sa.Column("network", sa.String(length=64), nullable=False),
        sa.Column("asset", sa.String(length=32), nullable=False),
        sa.Column("token_contract", sa.String(length=255), nullable=True),
        sa.Column("recipient_address", sa.String(length=255), nullable=False),
        sa.Column("fiat_currency", sa.String(length=8), nullable=False),
        sa.Column("fiat_amount", sa.Numeric(24, 8), nullable=False),
        sa.Column("quoted_asset_per_fiat", sa.Numeric(38, 18), nullable=False),
        sa.Column("expected_received_amount", sa.Numeric(38, 18), nullable=False),
        sa.Column("network_fee_amount", sa.Numeric(38, 18), nullable=False),
        sa.Column("transfer_amount", sa.Numeric(38, 18), nullable=False),
        sa.Column("price_source", sa.String(length=128), nullable=False),
        sa.Column("price_observed_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("completed_at", sa.DateTime(timezone=True), nullable=True),
        sa.CheckConstraint(
            "status IN ('pending', 'expired', 'complete', 'manual_review', 'verification_failed')",
            name="known_status",
        ),
        sa.CheckConstraint("expires_at > created_at", name="positive_lifetime"),
        sa.CheckConstraint("fiat_amount > 0", name="positive_fiat_amount"),
        sa.CheckConstraint(
            "expected_received_amount > 0",
            name="positive_expected_amount",
        ),
        sa.CheckConstraint("transfer_amount > 0", name="positive_transfer_amount"),
        sa.CheckConstraint("network_fee_amount >= 0", name="non_negative_fee"),
        sa.ForeignKeyConstraint(
            ["user_id"],
            ["users.id"],
            name="fk_payment_invoices_user_id_users",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["subscription_id"],
            ["subscriptions.id"],
            name="fk_payment_invoices_subscription_id_subscriptions",
            ondelete="RESTRICT",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_payment_invoices"),
        sa.UniqueConstraint("subscription_id", name="uq_payment_invoices_subscription_id"),
    )
    op.create_index("ix_payment_invoices_user_id", "payment_invoices", ["user_id"])
    op.create_index("ix_payment_invoices_status", "payment_invoices", ["status"])
    op.create_index("ix_payment_invoices_expires_at", "payment_invoices", ["expires_at"])

    op.create_table(
        "payment_transactions",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("invoice_id", sa.Uuid(), nullable=False),
        sa.Column("transaction_hash", sa.String(length=255), nullable=False),
        sa.Column("first_seen_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(
            ["invoice_id"],
            ["payment_invoices.id"],
            name="fk_payment_transactions_invoice_id_payment_invoices",
            ondelete="RESTRICT",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_payment_transactions"),
        sa.UniqueConstraint("transaction_hash", name="uq_payment_transactions_transaction_hash"),
    )
    op.create_index("ix_payment_transactions_invoice_id", "payment_transactions", ["invoice_id"])

    op.create_table(
        "payment_verifications",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("transaction_id", sa.Uuid(), nullable=False),
        sa.Column("trusted_source", sa.String(length=128), nullable=False),
        sa.Column("source_reference", sa.String(length=255), nullable=False),
        sa.Column("provider_status", sa.String(length=32), nullable=False),
        sa.Column("decision", sa.String(length=32), nullable=False),
        sa.Column("decision_reason", sa.String(length=64), nullable=False),
        sa.Column("finality_confirmed", sa.Boolean(), nullable=False),
        sa.Column("network", sa.String(length=64), nullable=False),
        sa.Column("asset", sa.String(length=32), nullable=False),
        sa.Column("token_contract", sa.String(length=255), nullable=True),
        sa.Column("recipient_address", sa.String(length=255), nullable=False),
        sa.Column("received_amount", sa.Numeric(38, 18), nullable=False),
        sa.Column("checked_at", sa.DateTime(timezone=True), nullable=False),
        sa.CheckConstraint(
            "decision IN ('complete', 'not_final', 'manual_review', 'rejected')",
            name="known_decision",
        ),
        sa.CheckConstraint(
            "received_amount >= 0",
            name="non_negative_received_amount",
        ),
        sa.ForeignKeyConstraint(
            ["transaction_id"],
            ["payment_transactions.id"],
            name="fk_payment_verifications_transaction_id_payment_transactions",
            ondelete="RESTRICT",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_payment_verifications"),
        sa.UniqueConstraint("source_reference", name="uq_payment_verifications_source_reference"),
    )
    op.create_index(
        "ix_payment_verifications_transaction_id",
        "payment_verifications",
        ["transaction_id"],
    )
    op.create_index("ix_payment_verifications_decision", "payment_verifications", ["decision"])


def downgrade() -> None:
    op.drop_table("payment_verifications")
    op.drop_table("payment_transactions")
    op.drop_table("payment_invoices")
