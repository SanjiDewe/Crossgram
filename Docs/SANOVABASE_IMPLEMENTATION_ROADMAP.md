# Sanovabase Implementation Roadmap

Updated: 10 December 2026
Product source: [Canonical specification](SANOVABASE_CANONICAL_SPEC.md)

This is a forward-looking implementation plan, not a live CI dashboard. For current source and workflow evidence, use the [capability gap map](SANOVABASE_TELEGRAM_CAPABILITY_GAP_MAP.md), [project status](PROJECT_STATUS.md), and [CI handoff](CODEX_HANDOFF.md). Older development audits are retained locally under `docs/artifak/`.

## Current checkpoint — 9 December 2026

The current parity increment carries TDLib message timestamps through the
adapter/reducer and renders them in the conversation bubble beside outgoing
delivery state. Messages without a server date retain the existing delivery
fallback. Day boundaries in loaded history also render localized date dividers
using the same TDLib dates.

The `codex/unigram-ui-ux-parity` branch has started Phase 1 of the approved
Unigram parity contract. The chat shell now restores the desktop chat-list
pane width from a non-secret platform application-support preference, saves
resize changes with a debounce, clamps the restored width to the available
conversation area, and keeps missing avatar paths in a safe initials/icon
state. Analyzer and the full Flutter suite pass after this change. This is a
shell foundation only; it does not claim full visual parity or platform E2E.
The next chat-list increment adds selected/hover surfaces, compact row density,
and visible pinned/muted/unread state while preserving row-level context menus.

The local change set extends the earlier foundation with chat/contact/message search; mute/unmute, confirmed clear-history, and custom folders; media progress, download cancel, queued sending and retry; photo/video album send and receive grouping; in-app audio/video playback; thumbnail downloads; camera photo/video-note capture on supported platforms; and an Apple simulator timeout increase. The current checkpoint adds TDLib-backed standard/custom reaction state and add/remove UI, cursor-aware message search with a Load more action, localized content/chat-type/date/date-range and sender filters, localized incoming typing/voice-recording activity headers, debounced outgoing typing/cancel plus media upload/voice-recording chat actions, conversation-header navigation to TDLib-backed user/group/channel profiles by chat ID (without requiring a public username), and cursor-based profile shared-media loading. The root chat list also auto-pages as the user approaches its end, retaining a manual load-more fallback. The local full suite is now 260 tests; account/device E2E, hosted CI for the newest checkpoint, and platform builds remain separate gates. See the [capability gap map](SANOVABASE_TELEGRAM_CAPABILITY_GAP_MAP.md) for exact limits.

## Current implementation baseline

The historical checkpoint counts in the opening summary are superseded by the
10 December 2026 media-policy checkpoint below: the current local suite passes
260 tests.

Any earlier 254-test references in historical scope paragraphs are superseded
by this 260-test checkpoint.

The long product-scope paragraph below retains its original dated wording for
traceability; its embedded historical test count and CI wording do not describe
the current branch. Use the 260-test checkpoint and the capability gap map's
latest verification section as the authoritative current evidence.

- **Search parity checkpoint (10 December):** message search now exposes sender username/ID, date, content, and chat-type filters through a localized picker. Known chats, contacts, and public chats use TDLib search endpoints; public results are deduplicated against known-chat results. The adapter and widget suites cover sender payloads, public-chat resolution, and dialog lifecycle.
- **Search navigation checkpoint (10 December):** selecting a message result carries its TDLib message ID into the conversation and attempts to reveal it after the current history page renders; if older history is available, the client requests a bounded number of additional pages before giving up honestly.
- **Profile media checkpoint (10 December):** the internal profile surface exposes localized Media, Files, and Links sections only when the corresponding message data exists. It uses the local projection first and, when needed, loads a bounded page (up to 50 media messages) through TDLib `searchChatMessages`; an oldest-message cursor enables an in-profile Load more action, with TDLib photo/video, document, and URL filters selected by the active tab. Failures remain non-blocking and unsupported sections stay hidden. Member/profile management remains future parity work.
- **Conversation shell visual checkpoint (10 December):** incoming and outgoing message bubbles, including grouped media albums, use Telegram-style asymmetric tail corners while preserving existing selection, action, reaction, and translation behavior. Desktop chat-list rows now use compact rounded hover/selected surfaces with clipped native ripple feedback instead of full-width rectangular highlights. This is a visual increment, not a claim of complete Unigram theme/background parity.
- **Profile media paging checkpoint (10 December):** the Media, Files, and Links sections now keep independent TDLib cursors. Switching sections no longer reuses another section's pagination state, so each supported filter can continue from its own server page without mixing or prematurely hiding results.
- **Profile media separation checkpoint (10 December):** the Media section now renders only visual Telegram media (photos, videos, and animations); documents appear only in Files. This prevents the same document from being presented as both a visual media item and a file.
- **Profile detail surface checkpoint (10 December):** username, phone, and bio/description details now use a flat rounded section with native list rows and separators instead of a generic Material `Card`, reducing dashboard-like framing while retaining the same localized fields.
- **Search interaction checkpoint (10 December):** the chat search field now exposes a native clear action whenever a query is present, clearing the local query and re-running the same TDLib-backed search callback without changing active filters.
- **Search keyboard checkpoint (10 December):** desktop keyboard users can press `Ctrl+F` or `Cmd+F` to focus chat search, and `Escape` clears the active query while preserving the selected search filters. A widget regression test covers focus and clear behavior. This is a local interaction improvement; platform-wide shortcut and accessibility validation remain separate gates.
- **Message pinning checkpoint (10 December):** message context actions now expose Pin or Unpin only when TDLib `getMessageProperties` reports `can_be_pinned` or `can_be_unpinned`. Requests use TDLib `pinChatMessage`/`unpinChatMessage`; all supported application locales include the new labels. Real-account permission behavior and pinned-message update rendering remain E2E gates.
- **Pinned-message rendering checkpoint (10 December):** the client now maps TDLib `message.is_pinned` and `updateMessageIsPinned` into the local message projection, updates the existing bubble without replacing its content, and shows a pinned indicator beside the message timestamp. The adapter and reducer cover both state hydration and live pin/unpin updates; real-account rendering and permission behavior remain E2E gates.
- **Pinned-message navigation checkpoint (10 December):** when a loaded conversation contains a pinned message, the chat surface now shows a compact Telegram-style pinned banner. Tapping it scrolls to the pinned bubble; the banner remains additive and does not replace normal history pagination.
- **Reply-preview checkpoint (10 December):** TDLib `messageReplyToMessage.message_id` is retained in the local message projection. Conversation bubbles now show a compact preview of the referenced message, or its ID when the referenced history item is not loaded, while the existing Reply send path remains unchanged.
- **Custom-reaction visibility checkpoint (10 December):** custom reactions supplied by TDLib are no longer silently hidden. The picker and message chips expose them with a clearly labeled fallback icon and preserve the TDLib custom identifier for add/remove requests; this does not claim Telegram custom-emoji artwork rendering.

- The Python backend has FastAPI routes, PostgreSQL migrations, identity/device-binding foundations, quota and subscription logic, provider-neutral AI boundaries, payment state machines, maintenance workers, and Owner-only Admin Bot operations.
- The Flutter client has a composed runtime, secure storage, authentication and translation flows, local chat state, voice-to-text orchestration, and a concrete TDLib adapter over Dart FFI.
- **Product scope approved on 6 December 2026:** the communication baseline includes private chats, basic groups, supergroups, and channels, plus common photo, video, file, and voice/audio messages. The local client discovers those chat types and main/archive lists. Desktop uses a resizable two-pane shell with chat/contact/message search, a TDLib-sourced Archived Chats view, custom folders with chat membership actions and paging, and the selected conversation; mobile keeps single-screen chat navigation. Rows show names, avatars and previews. History uses TDLib message-ID pagination, explicit loading/error/empty states and retry; older-page merges preserve newer live updates and TDLib deletions. The adapter maps photos, video, video notes, documents, audio, voice notes, animations and unknown-content fallbacks; downloads media on request and fetches small photos/thumbnails. Photos render inline; audio/video use in-app players where platform plugins/codecs support them. Multi-file selection sends eligible 2–10 photo/video selections as TDLib albums and processes other selections in a sequential queue. The queue can be stopped before remaining items start; TDLib-authorized retry appears for failed messages that TDLib marks retryable. Camera capture provides photos and video-note recording on Android, iOS and Windows plugin targets; other targets can still attach files. Saved Messages is recognized as the TDLib self chat (`chatTypePrivate.user_id == getMe().id`), ensured with `createPrivateChat`, and displayed as a localized bookmark row; it opens the ordinary TDLib history/composer. The microphone tap records temporary mono AAC/M4A voice notes, distinct from hold-to-translate. Chat and message action visibility is derived from TDLib capabilities; opening loaded conversation history acknowledges incoming messages through `viewMessages`. Generic content-free local OS notifications are connected to TDLib notification updates. `Select Message` multi-select/copy and common formatted-text entities are implemented locally. The historical 246-test count in this scope paragraph is superseded by the current 254-test checkpoint above; format check passes and the latest local analyzer reports no issues. Secret scan and Android build passed on the latest completed checkpoint; Windows and Apple native jobs remain separate platform gates. The Owner's previously reported Windows login, history, and text send/receive remain manual observations from before the newest local changes. Current checks do not verify live group/channel behavior, Saved Messages visibility/history, real microphone/camera capture, media transfer/playback, notification delivery, restart behavior, or all four chat types; see the capability gap map for precise gates.
- **GitHub CI evidence:** the latest completed quality and secret-scan workflows passed; the Android build passed on the preceding media checkpoint. Windows and Apple native jobs are long-running platform gates and may be cancelled when a newer commit supersedes them. See the [CI handoff](CODEX_HANDOFF.md) for workflow limits and the [capability gap map](SANOVABASE_TELEGRAM_CAPABILITY_GAP_MAP.md) for current evidence.
- CI success is not physical-device E2E evidence. Apple integration last passed on `18be7a1`; it does not establish real iPhone or Mac behavior.
- The Owner previously confirmed a Windows Telegram login, loaded history, and normal text send/receive. The latest full-suite and analyzer results, plus their limits, are recorded in the capability gap map. Windows/Apple native builds and authorized-account E2E remain separate verification gates; Android and quality evidence is recorded per commit in CI.
- **Local chat UX work (8 December):** the header now distinguishes TDLib connection state from Telegram user presence, obtains private-chat presence from `getUser` plus `updateUserStatus`, and obtains group/channel member counts through TDLib group metadata. Group message sender rows now use TDLib user names and downloaded local profile photos when available. Telegram mention entities are clickable. Direct translation mode routes Enter and Send through translation and clears the submitted source draft only after a sent or uncertain send result. Translation target selection is a searchable picker with the documented Qwen-MT Flash/Plus 92-language catalog; app locale remains a separate preference. Profile title, error, username, bio, description, and peer-type labels now use the supported localization catalog. Current local test and analyzer results are recorded in the capability gap map; Windows E2E and platform builds remain unverified for this snapshot. See the capability gap map for privacy/metadata limits.
- **Profile parity verification (9 December):** the profile hero/detail surface is covered by a widget test using an isolated peer-profile port. The adapter also verifies loading a private supergroup profile directly from a TDLib chat ID, and the chat header has a widget test for opening the internal profile route. These tests verify localized labels and do not require a Telegram account or network connection.
- **Chat list and media surface verification (9 December):** the root list uses a scroll controller to request the next TDLib chat page near the viewport end, avoiding a Telegram-like list appearing truncated after the first page. Archived, search, and folder views remain scoped and keep their explicit paging controls. Photo and fallback video surfaces use bounded natural aspect ratios from TDLib metadata instead of square placeholders. The latest targeted adapter, profile, and widget suites pass; the full suite and platform builds remain separate gates.
- Backend deployment health, platform CI, real-device E2E, payment-provider configuration, and signing/release validation are separate readiness gates. The current evidence and distinctions are in [project status](PROJECT_STATUS.md) and the [CI handoff](CODEX_HANDOFF.md).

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
- The implementation and migration `20261207_0011` are included in local commit
  `771c75f` (`feat(subscription): implement free trial`). The migration was
  applied to the declared test database; production migration, deployment, and
  Windows E2E verification remain separate pending work.

### 1. Development and integration

- Verify the locally implemented `Select Message` multi-select/copy flow and
  common text-entity rendering on Windows. Remaining entity work includes
  dedicated behavior for semantic entities and custom emoji; review the
  product's three-minute voice-note cap before treating it as final policy.
- Verify the latest local source with an authorized Windows account before
  expanding the real-device matrix. The current local evidence is the
  260-test suite and clean analyzer; Windows debug build and authorized-account
  E2E remain separate gates.
- Validate normal voice-note capture/send/receive, media open/playback,
  permission updates for groups/channels, notifications, reconnect, and
  history restart behavior on Windows.
- Keep backend, Flutter, and native builds passing on their relevant source changes.
- Maintain Apple TDLib XCFramework, Flutter linking, macOS FFI, and iOS Simulator FFI validation; the latest hosted integration workflow passed, while target-device E2E remains separate.
- Preserve Android emulator, AVD, and KVM setup as part of the Android native smoke test.
- Continue validating cancellation, reconnect, per-chat isolation, send reconciliation, and no-content-retention behavior.

### 2. External service integration

- Configure Telegram OIDC registration, redirect allowlists, signing keys, and live account verification.
- Configure the Admin Bot token, webhook endpoint, Owner identity, and delivery monitoring.
- Select approved payment networks/assets, wallets, price sources, RPC/indexer providers, and finality policies.
- Verify provider credentials, regional availability, usage evidence, retention, retry, and reconciliation in an authorized test environment.

The following choices are intentionally not made by implementation work and
remain blocked until the Owner approves them: payment networks/assets, wallet
and RPC/indexer providers, transaction finality and pricing; production AI/STT
provider credentials or retention changes; refund-policy changes; and any
privacy disclosure that cannot be confirmed from the implemented retention
behavior. Do not infer approval from the existing provider-neutral interfaces.
Continue only with code and documentation that do not commit these choices.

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

### 10 December 2026 media-preference checkpoint

The global settings screen now persists video autoplay and separate Wi-Fi/mobile
auto-download preferences, including a selectable Wi-Fi per-item limit with a
10 MB default. Video playback consumes the autoplay setting, while
audio and voice notes remain explicit-click only. Existing preference records
continue to load with the contract defaults (video autoplay on, both
auto-download paths off); manual downloads remain available. The auto-download
switches are enforced through `MediaAutoDownloadPolicy` and a coordinator that
uses `connectivity_plus` on visible media only; unknown/offline transports,
missing sizes, existing local files, and over-limit Wi-Fi items fail closed.
Video autoplay is also gated by the same visible-media set, while audio and
voice notes remain explicit-click only. Manual downloads remain available. The remaining validation is real-device
behavior for platform connectivity and codec/storage failures; the coordinator
does not run a hidden retry loop. `flutter analyze --no-pub` is clean and the
  full Flutter suite passes 260 tests.
