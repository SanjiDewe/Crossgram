# Free Trial Policy

Updated: 7 December 2026
Status: Product policy confirmed; implementation complete locally and verified on the declared test database
Canonical reference: [Subscription and quota specification](SANOVABASE_CANONICAL_SPEC.md)

This document records the approved Free Trial limits and the behavior required
around enrollment, expiry, account history, and abuse prevention. It describes
product policy; it does not claim that the backend or client currently enforces
these rules.

## 1. Approved limits

The Free Trial lasts seven days and has hard aggregate limits equal to 50% of
the paid seven-day plan:

- **Text translation:** 40,000 source characters total during the trial.
- **Voice transcription (STT):** 1,800 audio seconds total during the trial.
- **Text request rate:** at most 15 text requests per day.
- **Voice request rate:** at most 5 voice requests per day.
- **Per-request limits:** at most 1,500 text characters and 60 seconds of
  audio per voice request.

All limits apply together. A request is rejected when any applicable daily,
per-request, aggregate quota, or trial-time limit is reached. Text and STT use
separate aggregate ledgers. Reaching one aggregate limit does not replenish it
or consume the other ledger. Communication features that do not require AI
remain available after trial expiry or quota exhaustion.

The daily limits are ceilings, not promises of an allowance independent of the
aggregate caps. For example, the aggregate text cap can be reached before seven
full daily allowances are used. Daily counters reset at 00:00 UTC.

Voice translation follows the current backend accounting: each voice request
uses its actual processed audio seconds from the STT quota, and the resulting
transcript characters sent for translation also use the text-character quota.
Thus a voice request is subject to both aggregate quotas and its daily voice
request ceiling.

## 2. Enrollment and how an account is marked

The backend is the authority for trial eligibility and state. A trial belongs to
the verified Telegram account identity, not to a device, installation, local
TDLib database, or client-supplied claim.

Confirmed lifecycle:

1. A verified account with no prior trial record is `eligible`.
2. The trial becomes `active` when the account's first valid AI request is
   accepted. Its seven-day period starts at that server timestamp, using the
   backend clock, even if that request is served by an active paid package.
3. The backend stores a durable trial record and separate text/STT usage
   counters. State and remaining quota are returned through authenticated
   subscription metadata so the UI can show the trial badge, expiry, and usage.
4. The backend atomically reserves daily and aggregate quota before sending work
   to an AI provider, then settles or releases reservations under the existing
   quota-accounting rules.

Do not grant trial access merely because a client displays a trial label. The
server must authorize every AI request from its persisted account entitlement
and current counters.

## 3. What happens when the trial ends

The trial becomes `expired` when seven days elapse. Quota exhaustion is
feature-specific rather than erasing all remaining trial entitlement:

- If STT seconds are exhausted, reject voice requests; text translation remains
  available while text quota and trial time remain.
- If text characters are exhausted, reject text translation and voice
  translation because voice transcripts also consume text quota. Any remaining
  STT quota cannot produce a translated voice result without text quota.
- If both quota paths are exhausted, no AI trial request can be served.

Requests accepted before expiry follow the existing in-flight request and
quota-settlement policy. Normal Telegram messaging remains available.

The client should show a clear reason (time expired or quota exhausted), usage
and expiry details, and the paid-plan path when available. It must not present
AI as active merely because Telegram sign-in succeeded.

## 4. Whether prior trial use is remembered

Yes. Eligibility and the one-time trial marker are based on the verified
Telegram numeric user ID in the backend. No device fingerprint, IP address, or
additional identity verification is required to establish trial eligibility.
Reinstalling, changing devices, disconnecting/reconnecting, or waiting for a
new period must not create another trial for the same Telegram ID. Expiry
changes the trial's state; it does not erase the historical `trial_used_at`
marker. Buying a paid plan does not reset or hide the prior trial record.

This record is entitlement metadata only. It must not include Telegram session
material, chat content, translated text, voice content, or provider credentials.

## 5. Abuse and manipulation controls

Required controls:

- Enforce eligibility, trial state, time, daily request counts, aggregate usage,
  and per-request limits in the backend; never trust client clocks or counters.
- Bind the one-time trial record to the verified Telegram user ID using a
  database uniqueness constraint and transactional/atomic enrollment so
  concurrent requests cannot start duplicate trials.
- Reserve quota atomically before provider work; use request idempotency and
  reservation expiry/reconciliation so retries, duplicate submissions,
  timeouts, and parallel devices cannot exceed limits or double charge usage.
- Count each newly accepted request once against its daily request ceiling.
  Rejected requests that never pass backend admission do not count; retries
  using the same idempotency key do not count again. Provider failures without
  billable work release aggregate usage under the existing accounting rules,
  while the accepted attempt still counts against that day's request ceiling.
- Apply existing global and per-source login protections, plus per-user and
  global AI concurrency/backpressure and provider spend monitoring.
- Record only the minimum audit metadata needed to explain trial state and
  usage. Do not log message text, audio, OTPs, tokens, or secrets.
- Add operational alerts and a backend kill switch for abnormal trial starts,
  request volume, or provider cost.

Telegram identity limits straightforward repeat trials for the same account but
cannot prove that multiple Telegram accounts belong to different people. IP,
device, and behavioral signals can support rate limiting and risk review, but
must not be treated as definitive identity proof; shared networks and device
changes can affect legitimate users. Any stronger identity verification,
phone/device fingerprinting, CAPTCHA, payment-card requirement, or manual
review policy is out of scope and is not required by the Owner's current
decision.

## 6. Paid entitlement priority and fallback

When a paid package and a still-valid trial are both available, serve requests
from the paid package first. Do not decrement trial quotas while paid entitlement
is available; paid-covered requests do not consume trial aggregate or daily
quotas. If paid entitlement ends while the trial remains within its seven-day
validity period and has usable quota, the backend automatically falls back to
the trial. The trial's seven-day clock continues while paid entitlement is
active; paid usage does not pause or extend the trial. Therefore fallback is
available only when paid access ends before the trial's seven-day period expires.
Trial use history remains recorded regardless of which entitlement serves
requests.

## 7. Implementation and verification status

Free Trial is implemented in the local codebase. Migration `20261207_0011`
adds the one-time trial entitlement constraints and UTC daily request counters;
it has been applied to the declared test database, now at that migration head.
Backend unit/API tests cover first-use start, paid priority and fallback,
one-time expiry, per-request and aggregate limits, voice dependency on text
quota, daily reset, idempotency, and subscription overview. A PostgreSQL
concurrency regression verifies the 15-request text daily cap under parallel
reservations. Flutter parses the trial response and displays status and remaining
quotas in the chat header and subscription settings in the supported locales.

This local implementation has not been committed, pushed, or deployed. Production
migration and release remain separate owner-controlled deployment steps. A
physical Windows end-to-end test against the deployed backend is also still
needed before declaring the full user flow verified.
