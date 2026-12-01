"""Atomic single-active-device replacement."""

import base64
import hashlib
from datetime import datetime
from uuid import UUID

from sqlalchemy import select, update
from sqlalchemy.orm import Session

from sanovabase.db.models import AppSession, DeviceBinding, RefreshCredential, User


class UserNotFoundError(LookupError):
    pass


class DeviceKeyConflictError(RuntimeError):
    pass


def replace_active_device(
    session: Session,
    *,
    user_id: UUID,
    public_key: bytes,
    now: datetime,
) -> DeviceBinding:
    """Replace a user's active device inside the caller's transaction.

    PostgreSQL serializes competing replacements by locking the user row. The
    partial unique index remains the final invariant guard.
    """

    if len(public_key) != 32:
        raise ValueError("Ed25519 public key must be exactly 32 bytes")
    thumbprint = public_key_thumbprint(public_key)

    user = session.scalar(select(User).where(User.id == user_id).with_for_update())
    if user is None:
        raise UserNotFoundError(str(user_id))

    existing_for_key = session.scalar(
        select(DeviceBinding)
        .where(DeviceBinding.public_key_thumbprint == thumbprint)
        .with_for_update()
    )
    if existing_for_key is not None and existing_for_key.user_id != user_id:
        raise DeviceKeyConflictError("device key is already bound to another user")

    current = session.scalar(
        select(DeviceBinding)
        .where(
            DeviceBinding.user_id == user_id,
            DeviceBinding.revoked_at.is_(None),
        )
        .with_for_update()
    )

    if current is not None and current.id == getattr(existing_for_key, "id", None):
        current.last_seen_at = now
        return current

    if current is not None:
        session.execute(
            update(AppSession)
            .where(AppSession.device_binding_id == current.id, AppSession.revoked_at.is_(None))
            .values(revoked_at=now, revocation_reason="device_replaced")
        )
        current.revoked_at = now
        session.flush()

    if existing_for_key is not None:
        existing_for_key.revoked_at = None
        existing_for_key.last_seen_at = now
        session.flush()
        return existing_for_key

    replacement = DeviceBinding(
        user_id=user_id,
        public_key_thumbprint=thumbprint,
        public_key=public_key,
        created_at=now,
        last_seen_at=now,
    )
    session.add(replacement)
    session.flush()
    return replacement


def public_key_thumbprint(public_key: bytes) -> str:
    """Return an RFC 4648 base64url SHA-256 thumbprint without padding."""

    digest = hashlib.sha256(public_key).digest()
    return base64.urlsafe_b64encode(digest).rstrip(b"=").decode("ascii")


def revoke_device_binding(
    session: Session,
    *,
    device_binding_id: UUID,
    now: datetime,
    reason: str = "unlink",
) -> bool:
    """Revoke one device and every token family issued to it.

    The operation is idempotent and deliberately preserves the User plus billing
    history. Local TDLib state is outside the backend boundary and is removed by
    the client only after this revocation succeeds.
    """

    binding = session.scalar(
        select(DeviceBinding).where(DeviceBinding.id == device_binding_id).with_for_update()
    )
    if binding is None:
        return False
    app_sessions = list(
        session.scalars(
            select(AppSession).where(AppSession.device_binding_id == binding.id).with_for_update()
        )
    )
    app_session_ids = [item.id for item in app_sessions]
    credentials = (
        list(
            session.scalars(
                select(RefreshCredential)
                .where(RefreshCredential.app_session_id.in_(app_session_ids))
                .with_for_update()
            )
        )
        if app_session_ids
        else []
    )
    for app_session in app_sessions:
        if app_session.revoked_at is None:
            app_session.revoked_at = now
            app_session.revocation_reason = reason
    for credential in credentials:
        if credential.revoked_at is None:
            credential.revoked_at = now
    if binding.revoked_at is None:
        binding.revoked_at = now
    session.flush()
    return True
