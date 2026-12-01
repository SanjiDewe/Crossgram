"""Add an idempotent issuance reference to every payment invoice.

Revision ID: 20261201_0008
Revises: 20261130_0007
Create Date: 2026-12-01
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "20261201_0008"
down_revision: str | None = "20261130_0007"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "payment_invoices",
        sa.Column("issuance_reference", sa.String(length=128), nullable=True),
    )
    op.execute(
        "UPDATE payment_invoices "
        "SET issuance_reference = 'legacy:' || CAST(id AS VARCHAR) "
        "WHERE issuance_reference IS NULL"
    )
    op.alter_column("payment_invoices", "issuance_reference", nullable=False)
    op.create_unique_constraint(
        "uq_payment_invoices_issuance_reference",
        "payment_invoices",
        ["issuance_reference"],
    )


def downgrade() -> None:
    op.drop_constraint(
        "uq_payment_invoices_issuance_reference",
        "payment_invoices",
        type_="unique",
    )
    op.drop_column("payment_invoices", "issuance_reference")
