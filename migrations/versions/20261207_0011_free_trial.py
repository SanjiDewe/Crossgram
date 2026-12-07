"""Add one-time Free Trial status and daily request counters.

Revision ID: 20261207_0011
Revises: 20261205_0010
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "20261207_0011"
down_revision: str | None = "20261205_0010"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.drop_constraint("known_status", "subscriptions", type_="check")
    op.create_check_constraint(
        "known_status",
        "subscriptions",
        "status IN ('active', 'queued', 'expired', 'trial_active')",
    )
    op.create_check_constraint(
        "trial_status_matches_plan",
        "subscriptions",
        "(status != 'trial_active' OR "
        "(plan_code = 'sanovabase_free_trial' AND queue_position IS NULL "
        "AND activation_reference IS NULL)) AND "
        "(plan_code != 'sanovabase_free_trial' OR status IN ('trial_active', 'expired'))",
    )
    op.create_index(
        "uq_subscriptions_one_free_trial_per_user",
        "subscriptions",
        ["user_id"],
        unique=True,
        postgresql_where=sa.text("plan_code = 'sanovabase_free_trial'"),
    )
    op.create_table(
        "trial_daily_request_usage",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("subscription_id", sa.Uuid(), nullable=False),
        sa.Column("usage_date", sa.Date(), nullable=False),
        sa.Column("kind", sa.String(length=16), nullable=False),
        sa.Column("request_count", sa.BigInteger(), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.CheckConstraint("kind IN ('text', 'voice')", name="known_kind"),
        sa.CheckConstraint(
            "(kind = 'text' AND request_count BETWEEN 0 AND 15) OR "
            "(kind = 'voice' AND request_count BETWEEN 0 AND 5)",
            name="within_daily_limit",
        ),
        sa.ForeignKeyConstraint(
            ["subscription_id"],
            ["subscriptions.id"],
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint(
            "subscription_id",
            "usage_date",
            "kind",
            name="uq_trial_daily_request_usage_window",
        ),
    )
    op.create_index(
        "ix_trial_daily_request_usage_subscription_id",
        "trial_daily_request_usage",
        ["subscription_id"],
    )


def downgrade() -> None:
    op.drop_index(
        "ix_trial_daily_request_usage_subscription_id",
        table_name="trial_daily_request_usage",
    )
    op.drop_table("trial_daily_request_usage")
    op.drop_index(
        "uq_subscriptions_one_free_trial_per_user",
        table_name="subscriptions",
    )
    op.drop_constraint("trial_status_matches_plan", "subscriptions", type_="check")
    op.execute(
        sa.text(
            "UPDATE subscriptions SET status = 'expired' "
            "WHERE plan_code = 'sanovabase_free_trial' AND status = 'trial_active'"
        )
    )
    op.drop_constraint("known_status", "subscriptions", type_="check")
    op.create_check_constraint(
        "known_status",
        "subscriptions",
        "status IN ('active', 'queued', 'expired')",
    )
