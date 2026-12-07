# Sanovabase Implementation Roadmap

Updated: 7 December 2026
Product source: [Canonical specification](SANOVABASE_CANONICAL_SPEC.md)

This is a forward-looking implementation plan, not a live CI dashboard. For current code and workflow evidence, use the [development implementation audit](DEVELOPMENT_IMPLEMENTATION_AUDIT_2026-12-06.md) and [CI handoff](CODEX_HANDOFF.md). Older dated progress reports are historical snapshots.

## Current implementation baseline

- The Python backend has FastAPI routes, PostgreSQL migrations, identity/device-binding foundations, quota and subscription logic, provider-neutral AI boundaries, payment state machines, maintenance workers, and Owner-only Admin Bot operations.
- The Flutter client has a composed runtime, secure storage, authentication and translation flows, local chat state, voice-to-text orchestration, and a concrete TDLib adapter over Dart FFI.
- **Product scope approved on 6 December 2026:** the communication baseline includes private chats, basic groups, supergroups, and channels, plus common photo, video, file, and voice/audio messages. Current local client work discovers those chat types and both main/archive lists. The desktop chat shell now uses a two-pane layout with a searchable chat list, a real Archived Chats folder sourced from TDLib's archive flag, and the selected conversation beside it; mobile keeps single-screen chat navigation. Chat rows show names, avatars, and recent previews without exposing private/group/channel type as a status label. The client loads synchronized text/media history from TDLib with message-ID pagination, explicit loading/error/empty states, and retry; merges older pages without overwriting newer live updates or resurrecting TDLib-deleted messages; downloads media on request; renders local photos inline; opens downloaded files with the platform handler; loads small chat profile photos; and sends selected photo, video, audio, and document files through TDLib. App-language changes use the localization delegates supplied by the UI packages. TDLib's configured local database path is stable across runtime restarts; this does not replace an end-to-end restart check against a real TDLib database. Text message actions remain available. Media playback is delegated to the operating system, video compatibility depends on the selected file's encoding, and end-to-end confirmation on the Owner's Telegram QA accounts is still pending. The Owner's 6 December screenshot confirms that chat types and archived chats appear in the chat list, but does not confirm that message history is visible after reopening a conversation or restarting the app. Group sender identity and permission-specific UI also still require real-account verification.
- The latest visible CI run per workflow on `main` is successful as of 6 December 2026; the results cover different commits. Only Secret Scan ran on current remote `main` (`56652b1`) because other workflows are path-scoped. Run IDs and SHAs are recorded in the [CI handoff](CODEX_HANDOFF.md).
- The Apple integration workflow has a successful run on `6ece432`; it supersedes the older timed-out/cancelled attempt. This CI result is not a physical Apple-device E2E result.
- Local Windows TDLib startup/login still requires a developer run with the Windows TDLib artifact and Telegram API ID/hash. A TDLib startup fix is currently local and has not yet received GitHub CI coverage.
- Backend deployment health, platform CI, real-device E2E, payment-provider configuration, and signing/release validation are separate readiness gates. The current evidence and distinctions are in the [development audit](DEVELOPMENT_IMPLEMENTATION_AUDIT_2026-12-06.md).

## Approved multi-chat communication scope

The Owner approved this scope on 6 December 2026. Telegram remains authoritative
for which chats the account can access and which operations its current
permissions allow. Sanovabase must not introduce a separate permission policy or
depend on AI availability for ordinary communication. The earlier Owner decision
record remains historical and unchanged; the [canonical specification](SANOVABASE_CANONICAL_SPEC.md)
records the approved update.

Deliver this in small, verifiable increments:

1. **Chat model and contracts:** represent private chat, basic group, supergroup,
   and channel distinctly; retain stable Telegram chat/message identities; add
   only the metadata needed for display and Telegram-reported capabilities. Keep
   the existing private-chat path compatible.
2. **TDLib discovery and text communication:** load accessible chat types without
   the private-only filter; support synchronized/live updates, history, text
   send, reply, forward, edit, and delete where Telegram allows them. Handle
   read-only channels and permission changes from Telegram responses.
3. **Telegram-native UI:** identify chat type, show sender identity in groups,
   present relevant actions and composer state for each chat, and make unsupported
   operations/content understandable instead of silently dropping them.
4. **Common media:** add view/send support for photo, video, file, and ordinary
   voice/audio messages separately from AI translation. Keep media on-device and
   send it to Telegram only through explicit user actions. Do not send ordinary
   media to AI. Voice Translation remains a separate opt-in AI action.
5. **AI coverage by chat type:** add manual translation first, then per-chat
   incoming auto-translation only when the user explicitly enables it. Preserve
   per-chat isolation, no-history-backfill, no-content-retention, quota behavior,
   and normal chat operation when AI is unavailable.

Each increment must add adapter/domain tests for all four chat types, action
permissions, live updates, reconnect/history deduplication, media fallbacks, and
the existing private-chat behavior. Add UI tests for channel read-only state,
group sender display, and AI-disabled operation. Before enabling a type on a
platform, verify it with an authorized Telegram test account that can access a
test group, supergroup, and channel, including both channel member and posting
permissions. Do not use production users or messages for these checks.

Forum topic management, polls/quizzes, calls, stories, and other advanced
Telegram-specific features remain outside this approved baseline and require a
separate prioritization decision. The baseline media list does not imply AI media
understanding.

## Architecture boundaries

```text
Flutter product UI
  -> Dart domain/application contracts
  -> TDLib bridge interface
  -> platform package -> local TDLib

Flutter client
  -> authenticated backend API

Backend API
  -> configuration, security, and persistence
  -> identity/device binding
  -> subscription/quota services
  -> AI service -> provider port -> configured adapter
  -> payment service -> verified provider/chain evidence

Admin Bot
  -> backend application services
  -> metadata-only operations
```

Keep core and product code independent of Telegram and concrete AI/payment providers. Keep TDLib credentials and chat content on the device. Activate payment entitlements only through idempotent application services with audit records.

## Remaining work by phase

### 0. Free Trial entitlement (implemented locally; test-database migration applied)

- Implemented one-time seven-day trial enrollment tied to the verified Telegram
  account. The clock starts on the first accepted AI request, including when a
  paid package serves that request, and continues while paid access is active.
- Implemented 40,000 aggregate text characters, 1,800 aggregate STT seconds,
  daily ceilings of 15 text and 5 voice requests, and per-request ceilings of
  1,500 text characters and 60 audio seconds.
- Implemented UTC daily counters, idempotent retries, transactional quota
  reservation, feature-specific exhaustion, voice charging against STT and
  transcript text quotas, and automatic fallback after paid access ends when
  the trial remains valid and usable.
- Added backend service/API tests and a PostgreSQL concurrency test for the
  daily request cap; added Flutter response parsing and localized trial status
  and quota display.
- Migration `20261207_0011` is applied to the declared test database. Production
  migration, deployment, and physical Windows end-to-end verification remain
  pending; local implementation is not yet committed or pushed.

### 1. Development and integration

- Keep backend, Flutter, and native builds passing on their relevant source changes.
- Maintain Apple TDLib XCFramework, Flutter linking, macOS FFI, and iOS Simulator FFI validation; the latest hosted integration workflow passed, while target-device E2E remains separate.
- Preserve Android emulator, AVD, and KVM setup as part of the Android native smoke test.
- Continue validating cancellation, reconnect, per-chat isolation, send reconciliation, and no-content-retention behavior.

### 2. External service integration

- Configure Telegram OIDC registration, redirect allowlists, signing keys, and live account verification.
- Configure the Admin Bot token, webhook endpoint, Owner identity, and delivery monitoring.
- Select approved payment networks/assets, wallets, price sources, RPC/indexer providers, and finality policies.
- Verify provider credentials, regional availability, usage evidence, retention, retry, and reconciliation in an authorized test environment.

### 3. Production deployment and release

- Deploy the backend with managed secrets, PostgreSQL operations, migrations, monitoring, backup/restore, rollback, and incident procedures.
- Complete release signing and package validation for Android, iOS, Windows, and macOS.
- Run platform-specific device and distribution checks. Hosted CI emulator/simulator tests do not prove all physical-device behavior.
- Do not claim production readiness until external service, deployment, security, and release gates have current evidence.

## CI and change scope

Source-specific workflows use path filters so unrelated documentation changes do not start platform builds. Secret Scan also skips documentation-only pushes and pull requests. Workflow files remain included in their corresponding filters; manual dispatch can run a workflow regardless of changed paths.

Native dependency and compiler outputs are cached. First runs that populate a cache can take longer. The Android emulator SDK cache is being expanded to retain the emulator package, platform tools, and system image; the next successful run must confirm the warm-cache behavior.

## Reporting format

For each implementation phase, record the goal, changed files, verification commands and results, workflow commit SHA, remaining risks, external decisions required, and next work.
