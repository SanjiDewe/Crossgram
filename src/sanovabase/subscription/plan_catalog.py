"""Owner-approved package entitlements, excluding unapproved production prices."""

from dataclasses import dataclass
from datetime import timedelta


@dataclass(frozen=True, slots=True)
class PlanDefinition:
    code: str
    duration: timedelta
    text_characters: int
    stt_seconds: int


PLANS: dict[str, PlanDefinition] = {
    "sanovabase_7d": PlanDefinition(
        code="sanovabase_7d",
        duration=timedelta(hours=168),
        text_characters=80_000,
        stt_seconds=60 * 60,
    ),
    "sanovabase_14d": PlanDefinition(
        code="sanovabase_14d",
        duration=timedelta(hours=336),
        text_characters=160_000,
        stt_seconds=120 * 60,
    ),
    "sanovabase_30d": PlanDefinition(
        code="sanovabase_30d",
        duration=timedelta(hours=720),
        text_characters=320_000,
        stt_seconds=240 * 60,
    ),
}


class UnknownPlanError(LookupError):
    pass


def get_plan(plan_code: str) -> PlanDefinition:
    try:
        return PLANS[plan_code]
    except KeyError as error:
        raise UnknownPlanError(plan_code) from error
