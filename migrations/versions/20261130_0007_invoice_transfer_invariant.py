"""Enforce the Owner-approved fee-inclusive transfer amount invariant.

Revision ID: 20261130_0007
Revises: 20261130_0006
Create Date: 2026-11-30
"""

from collections.abc import Sequence

from alembic import op

revision: str = "20261130_0007"
down_revision: str | None = "20261130_0006"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_check_constraint(
        "transfer_matches_expected_plus_fee",
        "payment_invoices",
        "transfer_amount = expected_received_amount + network_fee_amount",
    )


def downgrade() -> None:
    op.drop_constraint(
        "ck_payment_invoices_transfer_matches_expected_plus_fee",
        "payment_invoices",
        type_="check",
    )
