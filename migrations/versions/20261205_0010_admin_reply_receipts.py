"""Track Admin Bot action and reply delivery separately.

Revision ID: 20261205_0010
Revises: 20261203_0009
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "20261205_0010"
down_revision: str | None = "20261203_0009"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.drop_constraint("known_status", "admin_bot_updates", type_="check")
    op.create_check_constraint(
        "known_status",
        "admin_bot_updates",
        "status IN ('processing', 'reply_pending', 'reply_retrying', "
        "'completed', 'acknowledged', 'delivery_failed', 'action_failed')",
    )


def downgrade() -> None:
    op.execute(
        sa.text("UPDATE admin_bot_updates SET status = 'completed' WHERE status = 'acknowledged'")
    )
    op.execute(
        sa.text(
            "UPDATE admin_bot_updates SET status = 'delivery_failed' "
            "WHERE status IN ('reply_pending', 'reply_retrying', 'action_failed')"
        )
    )
    op.drop_constraint("known_status", "admin_bot_updates", type_="check")
    op.create_check_constraint(
        "known_status",
        "admin_bot_updates",
        "status IN ('processing', 'completed', 'delivery_failed')",
    )
