"""Add content-free Admin Bot webhook receipts.

Revision ID: 20261130_0005
Revises: 20261130_0004
Create Date: 2026-11-30
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "20261130_0005"
down_revision: str | None = "20261130_0004"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "admin_bot_updates",
        sa.Column("update_id", sa.BigInteger(), nullable=False),
        sa.Column("actor_telegram_user_id", sa.BigInteger(), nullable=False),
        sa.Column("command_name", sa.String(length=64), nullable=False),
        sa.Column("status", sa.String(length=32), nullable=False),
        sa.Column("received_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("finalized_at", sa.DateTime(timezone=True), nullable=True),
        sa.CheckConstraint(
            "status IN ('processing', 'completed', 'delivery_failed')",
            name="known_status",
        ),
        sa.PrimaryKeyConstraint("update_id", name="pk_admin_bot_updates"),
    )
    op.create_index(
        "ix_admin_bot_updates_actor_telegram_user_id",
        "admin_bot_updates",
        ["actor_telegram_user_id"],
    )
    op.create_index("ix_admin_bot_updates_status", "admin_bot_updates", ["status"])


def downgrade() -> None:
    op.drop_table("admin_bot_updates")
