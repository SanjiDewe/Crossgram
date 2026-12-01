"""Add Owner-approved paid entitlement waiting capacity lifecycle.

Revision ID: 20261130_0006
Revises: 20261130_0005
Create Date: 2026-11-30
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "20261130_0006"
down_revision: str | None = "20261130_0005"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "paid_entitlements",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("plan_code", sa.String(length=64), nullable=False),
        sa.Column("activation_reference", sa.String(length=128), nullable=False),
        sa.Column("status", sa.String(length=32), nullable=False),
        sa.Column("paid_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("promoted_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("promoted_subscription_id", sa.Uuid(), nullable=True),
        sa.CheckConstraint(
            "status IN ('waiting_capacity', 'promoted')",
            name="known_status",
        ),
        sa.CheckConstraint(
            "(status = 'waiting_capacity' AND promoted_subscription_id IS NULL) OR "
            "(status = 'promoted' AND promoted_subscription_id IS NOT NULL)",
            name="promotion_matches_status",
        ),
        sa.ForeignKeyConstraint(
            ["user_id"],
            ["users.id"],
            name="fk_paid_entitlements_user_id_users",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["promoted_subscription_id"],
            ["subscriptions.id"],
            name="fk_paid_entitlements_promoted_subscription_id_subscriptions",
            ondelete="RESTRICT",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_paid_entitlements"),
        sa.UniqueConstraint(
            "activation_reference", name="uq_paid_entitlements_activation_reference"
        ),
        sa.UniqueConstraint(
            "promoted_subscription_id",
            name="uq_paid_entitlements_promoted_subscription_id",
        ),
    )
    op.create_index("ix_paid_entitlements_user_id", "paid_entitlements", ["user_id"])
    op.create_index("ix_paid_entitlements_status", "paid_entitlements", ["status"])
    op.create_index("ix_paid_entitlements_paid_at", "paid_entitlements", ["paid_at"])

    op.add_column(
        "payment_invoices",
        sa.Column("paid_entitlement_id", sa.Uuid(), nullable=True),
    )
    op.create_foreign_key(
        "fk_payment_invoices_paid_entitlement_id_paid_entitlements",
        "payment_invoices",
        "paid_entitlements",
        ["paid_entitlement_id"],
        ["id"],
        ondelete="RESTRICT",
    )
    op.create_unique_constraint(
        "uq_payment_invoices_paid_entitlement_id",
        "payment_invoices",
        ["paid_entitlement_id"],
    )
    op.create_check_constraint(
        "complete_has_one_entitlement_target",
        "payment_invoices",
        "status <> 'complete' OR "
        "((subscription_id IS NOT NULL AND paid_entitlement_id IS NULL) OR "
        "(subscription_id IS NULL AND paid_entitlement_id IS NOT NULL))",
    )
    op.create_check_constraint(
        "noncomplete_has_no_entitlement_target",
        "payment_invoices",
        "status = 'complete' OR (subscription_id IS NULL AND paid_entitlement_id IS NULL)",
    )


def downgrade() -> None:
    op.drop_constraint(
        "ck_payment_invoices_noncomplete_has_no_entitlement_target",
        "payment_invoices",
        type_="check",
    )
    op.drop_constraint(
        "ck_payment_invoices_complete_has_one_entitlement_target",
        "payment_invoices",
        type_="check",
    )
    op.drop_constraint(
        "uq_payment_invoices_paid_entitlement_id",
        "payment_invoices",
        type_="unique",
    )
    op.drop_constraint(
        "fk_payment_invoices_paid_entitlement_id_paid_entitlements",
        "payment_invoices",
        type_="foreignkey",
    )
    op.drop_column("payment_invoices", "paid_entitlement_id")
    op.drop_table("paid_entitlements")
