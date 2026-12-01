import asyncio
from uuid import UUID, uuid4

import pytest

from sanovabase.ai.admission import (
    AiAdmissionController,
    AiAdmissionTimeoutError,
    AiBackpressureError,
)


async def test_waiting_user_at_limit_does_not_block_another_user() -> None:
    controller = AiAdmissionController(
        global_limit=2,
        per_user_limit=1,
        max_waiters=4,
        wait_timeout_seconds=1,
    )
    first_user = uuid4()
    second_user = uuid4()
    third_user = uuid4()
    release_first = asyncio.Event()
    release_second = asyncio.Event()
    first_entered = asyncio.Event()
    second_entered = asyncio.Event()

    async def hold(user_id: UUID, entered: asyncio.Event, release: asyncio.Event) -> None:
        async with controller.slot(user_id):
            entered.set()
            await release.wait()

    first_holder = asyncio.create_task(hold(first_user, first_entered, release_first))
    second_holder = asyncio.create_task(hold(second_user, second_entered, release_second))
    await asyncio.gather(first_entered.wait(), second_entered.wait())

    first_waiter_entered = asyncio.Event()
    third_waiter_entered = asyncio.Event()
    release_waiters = asyncio.Event()
    first_waiter = asyncio.create_task(hold(first_user, first_waiter_entered, release_waiters))
    third_waiter = asyncio.create_task(hold(third_user, third_waiter_entered, release_waiters))
    await _wait_for_waiters(controller, expected=2)

    release_second.set()
    await asyncio.wait_for(third_waiter_entered.wait(), timeout=1)
    assert not first_waiter_entered.is_set()

    release_first.set()
    await asyncio.wait_for(first_waiter_entered.wait(), timeout=1)
    release_waiters.set()
    await asyncio.gather(first_holder, second_holder, first_waiter, third_waiter)
    assert (await controller.snapshot()).active_global == 0


async def test_full_queue_fails_fast_without_starting_work() -> None:
    controller = AiAdmissionController(
        global_limit=1,
        per_user_limit=1,
        max_waiters=0,
        wait_timeout_seconds=1,
    )
    async with controller.slot(uuid4()):
        with pytest.raises(AiBackpressureError, match="queue is full"):
            async with controller.slot(uuid4()):
                pytest.fail("backpressured work must not start")


async def test_wait_timeout_removes_ticket_and_preserves_active_slot() -> None:
    controller = AiAdmissionController(
        global_limit=1,
        per_user_limit=1,
        max_waiters=1,
        wait_timeout_seconds=0.1,
    )
    active_user = uuid4()
    async with controller.slot(active_user):
        with pytest.raises(AiAdmissionTimeoutError, match="timed out"):
            async with controller.slot(uuid4()):
                pytest.fail("timed-out work must not start")
        snapshot = await controller.snapshot()
        assert snapshot.active_global == 1
        assert snapshot.waiting == 0


async def test_cancelled_waiter_is_removed_without_leaking_capacity() -> None:
    controller = AiAdmissionController(
        global_limit=1,
        per_user_limit=1,
        max_waiters=1,
        wait_timeout_seconds=1,
    )
    async with controller.slot(uuid4()):
        waiter = asyncio.create_task(_enter_once(controller, uuid4()))
        await _wait_for_waiters(controller, expected=1)
        waiter.cancel()
        with pytest.raises(asyncio.CancelledError):
            await waiter
        snapshot = await controller.snapshot()
        assert snapshot.active_global == 1
        assert snapshot.waiting == 0
    assert (await controller.snapshot()).active_global == 0


async def _enter_once(controller: AiAdmissionController, user_id: UUID) -> None:
    async with controller.slot(user_id):
        return


async def _wait_for_waiters(
    controller: AiAdmissionController,
    *,
    expected: int,
) -> None:
    for _ in range(100):
        if (await controller.snapshot()).waiting == expected:
            return
        await asyncio.sleep(0.01)
    pytest.fail(f"expected {expected} admission waiters")
