"""Bounded in-process admission control for transient AI provider calls."""

import asyncio
from collections import deque
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager
from dataclasses import dataclass
from uuid import UUID


class AiBackpressureError(RuntimeError):
    pass


class AiAdmissionTimeoutError(RuntimeError):
    pass


@dataclass(frozen=True, slots=True)
class AiAdmissionSnapshot:
    active_global: int
    active_users: int
    waiting: int


@dataclass(frozen=True, slots=True)
class _Ticket:
    sequence: int
    user_id: UUID


class AiAdmissionController:
    """Enforce global/per-user concurrency and a short bounded waiting queue."""

    def __init__(
        self,
        *,
        global_limit: int = 8,
        per_user_limit: int = 2,
        max_waiters: int = 32,
        wait_timeout_seconds: float = 5.0,
    ) -> None:
        if not 1 <= global_limit <= 128:
            raise ValueError("global AI concurrency limit must be between 1 and 128")
        if not 1 <= per_user_limit <= global_limit:
            raise ValueError("per-user AI limit must be between 1 and the global limit")
        if not 0 <= max_waiters <= 1000:
            raise ValueError("AI waiter limit must be between 0 and 1000")
        if not 0.1 <= wait_timeout_seconds <= 60:
            raise ValueError("AI admission timeout must be between 0.1 and 60 seconds")
        self._global_limit = global_limit
        self._per_user_limit = per_user_limit
        self._max_waiters = max_waiters
        self._wait_timeout_seconds = wait_timeout_seconds
        self._condition = asyncio.Condition()
        self._active_global = 0
        self._active_by_user: dict[UUID, int] = {}
        self._waiters: deque[_Ticket] = deque()
        self._next_sequence = 0

    @asynccontextmanager
    async def slot(self, user_id: UUID) -> AsyncIterator[None]:
        await self._acquire(user_id)
        try:
            yield
        finally:
            await self._release(user_id)

    async def snapshot(self) -> AiAdmissionSnapshot:
        async with self._condition:
            return AiAdmissionSnapshot(
                active_global=self._active_global,
                active_users=len(self._active_by_user),
                waiting=len(self._waiters),
            )

    async def _acquire(self, user_id: UUID) -> None:
        async with self._condition:
            if not self._waiters and self._can_admit(user_id):
                self._grant(user_id)
                return
            if len(self._waiters) >= self._max_waiters:
                raise AiBackpressureError("AI admission queue is full")
            ticket = _Ticket(sequence=self._next_sequence, user_id=user_id)
            self._next_sequence += 1
            self._waiters.append(ticket)
            try:
                async with asyncio.timeout(self._wait_timeout_seconds):
                    while self._first_admissible_ticket() != ticket:
                        await self._condition.wait()
                self._waiters.remove(ticket)
                self._grant(user_id)
            except TimeoutError as error:
                self._discard_waiter(ticket)
                raise AiAdmissionTimeoutError("AI admission timed out") from error
            except BaseException:
                self._discard_waiter(ticket)
                raise

    async def _release(self, user_id: UUID) -> None:
        async with self._condition:
            active_for_user = self._active_by_user.get(user_id, 0)
            if active_for_user <= 0 or self._active_global <= 0:
                raise RuntimeError("AI admission slot release is unbalanced")
            self._active_global -= 1
            if active_for_user == 1:
                del self._active_by_user[user_id]
            else:
                self._active_by_user[user_id] = active_for_user - 1
            self._condition.notify_all()

    def _can_admit(self, user_id: UUID) -> bool:
        return (
            self._active_global < self._global_limit
            and self._active_by_user.get(user_id, 0) < self._per_user_limit
        )

    def _first_admissible_ticket(self) -> _Ticket | None:
        if self._active_global >= self._global_limit:
            return None
        return next((ticket for ticket in self._waiters if self._can_admit(ticket.user_id)), None)

    def _grant(self, user_id: UUID) -> None:
        self._active_global += 1
        self._active_by_user[user_id] = self._active_by_user.get(user_id, 0) + 1

    def _discard_waiter(self, ticket: _Ticket) -> None:
        try:
            self._waiters.remove(ticket)
        except ValueError:
            return
        self._condition.notify_all()
