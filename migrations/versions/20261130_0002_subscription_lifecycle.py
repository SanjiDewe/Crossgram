"""Add idempotent subscription activation metadata and status constraint.

Revision ID: 20261130_0002
Revises: 20261129_0001
Create Date: 2026-11-30
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "20261130_0002"
down_revision: str | None = "20261129_0001"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "subscriptions",
        sa.Column("activation_reference", sa.String(length=128), nullable=True),
    )
    op.create_unique_constraint(
        "uq_subscriptions_activation_reference",
        "subscriptions",
        ["activation_reference"],
    )
    op.create_check_constraint(
        "known_status",
        "subscriptions",
        "status IN ('active', 'queued', 'expired')",
    )


def downgrade() -> None:
    op.drop_constraint("ck_subscriptions_known_status", "subscriptions", type_="check")
    op.drop_constraint("uq_subscriptions_activation_reference", "subscriptions", type_="unique")
    op.drop_column("subscriptions", "activation_reference")
