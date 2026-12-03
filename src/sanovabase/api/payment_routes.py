"""Read-only, device-bound payment history for the authenticated user."""

from datetime import UTC, datetime
from decimal import Decimal
from typing import Annotated
from uuid import UUID

import jwt
from fastapi import APIRouter, Header, HTTPException, status
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from sanovabase.api.auth_routes import AuthDependency
from sanovabase.db.models import (
    PaidEntitlement,
    PaymentInvoice,
    PaymentTransaction,
    Subscription,
)
from sanovabase.identity.request_proof import (
    InvalidRequestProofError,
    RequestProofReplayError,
    verify_request_proof,
)
from sanovabase.payment.contracts import (
    InvoiceQuoteUnavailableError,
    PaymentRouteCatalogUnavailableError,
)
from sanovabase.payment.invoice_service import (
    InvoiceCapacityFullError,
    InvoiceIssuanceConflictError,
    InvoiceQuoteInvalidError,
    issue_payment_invoice,
)
from sanovabase.subscription.plan_catalog import PLANS, UnknownPlanError, get_plan

router = APIRouter(prefix="/v1/payments", tags=["payments"])


class PaymentInvoiceHistoryItem(BaseModel):
    id: UUID
    plan_code: str
    status: str
    completion_mode: str | None
    network: str
    asset: str
    token_contract: str | None
    recipient_address: str
    fiat_currency: str
    fiat_amount: Decimal
    quoted_asset_per_fiat: Decimal
    expected_received_amount: Decimal
    network_fee_amount: Decimal
    transfer_amount: Decimal
    price_source: str
    price_observed_at: datetime
    created_at: datetime
    expires_at: datetime
    completed_at: datetime | None
    entitlement_status: str | None
    waiting_position: int | None
    transaction_hashes: list[str]


class PaymentHistoryResponse(BaseModel):
    server_time: datetime
    invoice_validity_seconds: int = 1800
    invoices: list[PaymentInvoiceHistoryItem]


class PaymentInvoiceIssuanceRequest(BaseModel):
    request_key: str = Field(min_length=1, max_length=128)
    plan_code: str = Field(min_length=1, max_length=64)
    network: str = Field(min_length=1, max_length=64)
    asset: str = Field(min_length=1, max_length=32)
    proof: str = Field(min_length=1, max_length=4096)


class SubscriptionPlanOption(BaseModel):
    code: str
    duration_seconds: int
    text_character_quota: int
    stt_seconds_quota: int


class PaymentRouteOption(BaseModel):
    network: str
    asset: str
    token_contract: str | None


class PaymentOptionsResponse(BaseModel):
    plans: list[SubscriptionPlanOption]
    routes: list[PaymentRouteOption]


@router.get("/options", response_model=PaymentOptionsResponse)
async def payment_options(
    runtime: AuthDependency,
    authorization: Annotated[str | None, Header()] = None,
    dpop: Annotated[str | None, Header(alias="DPoP")] = None,
) -> PaymentOptionsResponse:
    target = "/v1/payments/options"
    access_token = _dpop_access_token(authorization)
    if dpop is None:
        raise HTTPException(status_code=401, detail="DPoP proof is required")
    try:
        with runtime.session_factory.begin() as session:
            verify_request_proof(
                session,
                access_token=access_token,
                proof_token=dpop,
                method="GET",
                target=target,
                access_verification_key=runtime.signing_key.public_key(),
                issuer=runtime.issuer,
                audience=runtime.audience,
                now=datetime.now(UTC),
            )
    except (jwt.PyJWTError, InvalidRequestProofError, RequestProofReplayError) as error:
        raise HTTPException(status_code=401, detail="payment authorization failed") from error

    provider = runtime.payment_route_catalog_provider
    if provider is None:
        raise HTTPException(status_code=503, detail="payment routes are not configured")
    try:
        configured_routes = await provider.list_active_routes()
    except PaymentRouteCatalogUnavailableError as error:
        raise HTTPException(status_code=503, detail="payment routes unavailable") from error
    if len(configured_routes) > 100:
        raise HTTPException(status_code=503, detail="invalid payment route catalog")
    route_keys = {
        (route.network, route.asset, route.token_contract) for route in configured_routes
    }
    if len(route_keys) != len(configured_routes):
        raise HTTPException(status_code=503, detail="invalid payment route catalog")
    routes = sorted(
        configured_routes,
        key=lambda route: (route.network, route.asset, route.token_contract or ""),
    )
    return PaymentOptionsResponse(
        plans=[
            SubscriptionPlanOption(
                code=plan.code,
                duration_seconds=int(plan.duration.total_seconds()),
                text_character_quota=plan.text_characters,
                stt_seconds_quota=plan.stt_seconds,
            )
            for plan in PLANS.values()
        ],
        routes=[
            PaymentRouteOption(
                network=route.network,
                asset=route.asset,
                token_contract=route.token_contract,
            )
            for route in routes
        ],
    )


@router.post(
    "/invoices",
    response_model=PaymentInvoiceHistoryItem,
    status_code=status.HTTP_201_CREATED,
)
async def issue_invoice(
    payload: PaymentInvoiceIssuanceRequest,
    runtime: AuthDependency,
    authorization: Annotated[str | None, Header()] = None,
) -> PaymentInvoiceHistoryItem:
    target = "/v1/payments/invoices"
    access_token = _dpop_access_token(authorization)
    now = datetime.now(UTC)
    try:
        get_plan(payload.plan_code)
    except UnknownPlanError as error:
        raise HTTPException(status_code=422, detail="unknown subscription plan") from error
    try:
        with runtime.session_factory.begin() as session:
            proof = verify_request_proof(
                session,
                access_token=access_token,
                proof_token=payload.proof,
                method="POST",
                target=target,
                access_verification_key=runtime.signing_key.public_key(),
                issuer=runtime.issuer,
                audience=runtime.audience,
                now=now,
            )
            user_id = proof.app_session.user_id
            existing = session.scalar(
                select(PaymentInvoice).where(
                    PaymentInvoice.issuance_reference == payload.request_key
                )
            )
            if existing is not None:
                if not _invoice_matches_request(existing, user_id=user_id, payload=payload):
                    raise InvoiceIssuanceConflictError(payload.request_key)
                existing_response = _single_history_item(session, existing)
    except (jwt.PyJWTError, InvalidRequestProofError, RequestProofReplayError) as error:
        raise HTTPException(status_code=401, detail="payment authorization failed") from error
    except InvoiceIssuanceConflictError as error:
        raise HTTPException(status_code=409, detail="invoice request key conflict") from error
    if existing is not None:
        return existing_response
    provider = runtime.invoice_quote_provider
    if provider is None:
        raise HTTPException(status_code=503, detail="invoice issuance is not configured")
    try:
        quote = await provider.quote(
            plan_code=payload.plan_code,
            network=payload.network,
            asset=payload.asset,
            now=now,
        )
    except InvoiceQuoteUnavailableError as error:
        raise HTTPException(status_code=503, detail="verified invoice quote unavailable") from error
    if (
        quote.plan_code != payload.plan_code
        or quote.network != payload.network
        or quote.asset != payload.asset
    ):
        raise HTTPException(status_code=503, detail="verified invoice quote mismatch")
    try:
        with runtime.session_factory.begin() as session:
            invoice = issue_payment_invoice(
                session,
                user_id=user_id,
                issuance_reference=payload.request_key,
                quote=quote,
                now=now,
            )
            response = _single_history_item(session, invoice)
    except InvoiceCapacityFullError as error:
        raise HTTPException(status_code=409, detail="subscription queue is full") from error
    except InvoiceIssuanceConflictError as error:
        raise HTTPException(status_code=409, detail="invoice request key conflict") from error
    except InvoiceQuoteInvalidError as error:
        raise HTTPException(status_code=503, detail="verified invoice quote is stale") from error
    except IntegrityError as error:
        with runtime.session_factory() as session:
            concurrent = session.scalar(
                select(PaymentInvoice).where(
                    PaymentInvoice.issuance_reference == payload.request_key
                )
            )
            if concurrent is not None and _invoice_matches_request(
                concurrent,
                user_id=user_id,
                payload=payload,
            ):
                return _single_history_item(session, concurrent)
        raise HTTPException(status_code=409, detail="invoice request key conflict") from error
    return response


@router.get("/invoices", response_model=PaymentHistoryResponse)
def payment_history(
    runtime: AuthDependency,
    authorization: Annotated[str | None, Header()] = None,
    dpop: Annotated[str | None, Header(alias="DPoP")] = None,
) -> PaymentHistoryResponse:
    target = "/v1/payments/invoices"
    access_token = _dpop_access_token(authorization)
    if dpop is None:
        raise HTTPException(status_code=401, detail="DPoP proof is required")
    now = datetime.now(UTC)
    try:
        with runtime.session_factory.begin() as session:
            proof = verify_request_proof(
                session,
                access_token=access_token,
                proof_token=dpop,
                method="GET",
                target=target,
                access_verification_key=runtime.signing_key.public_key(),
                issuer=runtime.issuer,
                audience=runtime.audience,
                now=now,
            )
            user_id = proof.app_session.user_id
            invoices = list(
                session.scalars(
                    select(PaymentInvoice)
                    .where(PaymentInvoice.user_id == user_id)
                    .order_by(PaymentInvoice.created_at.desc(), PaymentInvoice.id.desc())
                    .limit(50)
                )
            )
            transaction_rows = (
                list(
                    session.scalars(
                        select(PaymentTransaction)
                        .where(PaymentTransaction.invoice_id.in_([item.id for item in invoices]))
                        .order_by(
                            PaymentTransaction.invoice_id,
                            PaymentTransaction.first_seen_at,
                        )
                    )
                )
                if invoices
                else []
            )
            subscription_ids = [item.subscription_id for item in invoices if item.subscription_id]
            subscriptions = (
                {
                    item.id: item
                    for item in session.scalars(
                        select(Subscription).where(Subscription.id.in_(subscription_ids))
                    )
                }
                if subscription_ids
                else {}
            )
            entitlement_ids = [
                item.paid_entitlement_id for item in invoices if item.paid_entitlement_id
            ]
            entitlements = (
                {
                    item.id: item
                    for item in session.scalars(
                        select(PaidEntitlement).where(PaidEntitlement.id.in_(entitlement_ids))
                    )
                }
                if entitlement_ids
                else {}
            )
            waiting = list(
                session.scalars(
                    select(PaidEntitlement)
                    .where(
                        PaidEntitlement.user_id == user_id,
                        PaidEntitlement.status == "waiting_capacity",
                    )
                    .order_by(PaidEntitlement.paid_at, PaidEntitlement.id)
                )
            )
    except (jwt.PyJWTError, InvalidRequestProofError, RequestProofReplayError) as error:
        raise HTTPException(status_code=401, detail="payment authorization failed") from error

    hashes: dict[UUID, list[str]] = {}
    for transaction in transaction_rows:
        hashes.setdefault(transaction.invoice_id, []).append(transaction.transaction_hash)
    waiting_positions = {item.id: position for position, item in enumerate(waiting, start=1)}
    return PaymentHistoryResponse(
        server_time=now,
        invoices=[
            _history_item(
                invoice,
                subscription=(
                    subscriptions.get(invoice.subscription_id)
                    if invoice.subscription_id is not None
                    else None
                ),
                entitlement=(
                    entitlements.get(invoice.paid_entitlement_id)
                    if invoice.paid_entitlement_id is not None
                    else None
                ),
                waiting_position=(
                    waiting_positions.get(invoice.paid_entitlement_id)
                    if invoice.paid_entitlement_id is not None
                    else None
                ),
                transaction_hashes=hashes.get(invoice.id, []),
            )
            for invoice in invoices
        ],
    )


def _history_item(
    invoice: PaymentInvoice,
    *,
    subscription: Subscription | None,
    entitlement: PaidEntitlement | None,
    waiting_position: int | None,
    transaction_hashes: list[str],
) -> PaymentInvoiceHistoryItem:
    entitlement_status: str | None
    if entitlement is not None and entitlement.status == "waiting_capacity":
        entitlement_status = "paid_waiting_capacity"
    elif entitlement is not None and entitlement.status == "promoted":
        entitlement_status = "promoted"
    else:
        entitlement_status = subscription.status if subscription is not None else None
    expected_received = _fixed_decimal(invoice.expected_received_amount, places=18)
    network_fee = _fixed_decimal(invoice.network_fee_amount, places=18)
    return PaymentInvoiceHistoryItem(
        id=invoice.id,
        plan_code=invoice.plan_code,
        status=invoice.status,
        completion_mode=invoice.completion_mode,
        network=invoice.network,
        asset=invoice.asset,
        token_contract=invoice.token_contract,
        recipient_address=invoice.recipient_address,
        fiat_currency=invoice.fiat_currency,
        fiat_amount=_fixed_decimal(invoice.fiat_amount, places=8),
        quoted_asset_per_fiat=_fixed_decimal(invoice.quoted_asset_per_fiat, places=18),
        expected_received_amount=expected_received,
        network_fee_amount=network_fee,
        transfer_amount=expected_received + network_fee,
        price_source=invoice.price_source,
        price_observed_at=_as_utc(invoice.price_observed_at),
        created_at=_as_utc(invoice.created_at),
        expires_at=_as_utc(invoice.expires_at),
        completed_at=_as_utc(invoice.completed_at) if invoice.completed_at else None,
        entitlement_status=entitlement_status,
        waiting_position=waiting_position,
        transaction_hashes=transaction_hashes,
    )


def _single_history_item(
    session: Session,
    invoice: PaymentInvoice,
) -> PaymentInvoiceHistoryItem:
    subscription = (
        session.get(Subscription, invoice.subscription_id)
        if invoice.subscription_id is not None
        else None
    )
    entitlement = (
        session.get(PaidEntitlement, invoice.paid_entitlement_id)
        if invoice.paid_entitlement_id is not None
        else None
    )
    waiting_position = None
    if entitlement is not None and entitlement.status == "waiting_capacity":
        waiting = list(
            session.scalars(
                select(PaidEntitlement)
                .where(
                    PaidEntitlement.user_id == invoice.user_id,
                    PaidEntitlement.status == "waiting_capacity",
                )
                .order_by(PaidEntitlement.paid_at, PaidEntitlement.id)
            )
        )
        waiting_position = next(
            (
                position
                for position, item in enumerate(waiting, start=1)
                if item.id == entitlement.id
            ),
            None,
        )
    transaction_hashes = list(
        session.scalars(
            select(PaymentTransaction.transaction_hash)
            .where(PaymentTransaction.invoice_id == invoice.id)
            .order_by(PaymentTransaction.first_seen_at)
        )
    )
    return _history_item(
        invoice,
        subscription=subscription,
        entitlement=entitlement,
        waiting_position=waiting_position,
        transaction_hashes=transaction_hashes,
    )


def _invoice_matches_request(
    invoice: PaymentInvoice,
    *,
    user_id: UUID,
    payload: PaymentInvoiceIssuanceRequest,
) -> bool:
    return (
        invoice.user_id == user_id
        and invoice.plan_code == payload.plan_code
        and invoice.network == payload.network
        and invoice.asset == payload.asset
    )


def _dpop_access_token(authorization: str | None) -> str:
    if authorization is None:
        raise HTTPException(status_code=401, detail="DPoP authorization is required")
    scheme, separator, value = authorization.partition(" ")
    if separator != " " or scheme != "DPoP" or not value:
        raise HTTPException(status_code=401, detail="invalid authorization scheme")
    return value


def _as_utc(value: datetime) -> datetime:
    if value.tzinfo is None:
        return value.replace(tzinfo=UTC)
    return value.astimezone(UTC)


def _fixed_decimal(value: Decimal, *, places: int) -> Decimal:
    return value.quantize(Decimal(1).scaleb(-places))
