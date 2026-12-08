# Sanovabase Telegram Capability and Gap Map

**Assessment date:** 7 December 2026
**Purpose:** Evidence-based inventory of Telegram/TDLib capabilities, native app
integration opportunities, and the capabilities found or not found in the
current Sanovabase Flutter client source.
**Code baseline:** branch `main`, commit `771c75ffd1d251f8f7e439efa58fac112c0c753a`.
**Important:** the worktree contained local Flutter UI, localization, and
Phase 1 implementation changes not included in the baseline commit above. This
note describes the current inspected working-tree source; use the verification
section below for the latest local test/build results. No claim is made that
those changes are committed, deployed, or E2E-verified.

**Evidence boundary:** This is a capability-family comparison, not a claim to
enumerate every generated TDLib class or every MTProto method. The current
complete method/class indexes are the official [TDLib generated API](https://core.telegram.org/tdlib/docs/classes.html)
and [MTProto method index](https://core.telegram.org/methods); they evolve.
An MTProto method being documented does not prove that the bundled TDLib build
exposes it, that the account may use it, or that Sanovabase implements it.
This review used official Telegram documentation and inspected client source;
it did not execute a live account or physical-device test. Owner-provided
screenshots and reports are useful product evidence but are not independent
verification of every row below.

## 1. How to read this assessment

The statuses below describe evidence in this repository, not successful
end-to-end behavior on every platform:

- **Implemented in source** — a client contract, TDLib request/update mapping,
  or UI path exists. This is not a claim that physical-device or live-account
  behavior has passed E2E.
- **Partial** — a useful subset exists, with material functionality or data
  still missing.
- **Not found in inspected client** — no corresponding flow was found in the
  reviewed Flutter/TDLib client source. This does not mean Telegram or TDLib
  cannot support it.
- **Outside approved Phase 1 scope** — the canonical product specification
  explicitly defers the feature. Do not treat this as a defect or start it
  without the required product decision.
- **Platform/Telegram dependent** — availability is constrained by OS APIs,
  TDLib build/runtime support, Telegram account permissions, chat type, or
  Telegram server policy.
- **Unverified local change** — source exists locally, but no required regression
  or real-account result has been established for that change.

## 2. What TDLib and MTProto actually provide

Telegram describes TDLib as a cross-platform, asynchronous Telegram client
library that handles networking, local storage, data consistency, and local
database encryption. The application using TDLib still builds its own interface,
maps Telegram objects into its own models, processes TDLib updates, and chooses
which operations to expose. TDLib is therefore not a ready-made Telegram UI and
does not make Sanovabase feature-complete by itself.

MTProto is Telegram's client-server protocol/API surface. Sanovabase's approved
architecture uses TDLib locally through a native bridge rather than
implementing raw MTProto flows in Flutter. The practical capability boundary
for this codebase is the TDLib version/schema bundled for each target platform
plus the operations and updates Sanovabase actually maps. Telegram's official
TDLib guide says correct update handling is crucial and documents more than 45
message-content constructors; this client currently maps only a small subset.

Official references:

1. [TDLib overview](https://core.telegram.org/tdlib) — cross-platform client
   library, local storage/encryption, asynchronous interface.
2. [TDLib getting started](https://core.telegram.org/tdlib/getting-started) —
   chat lists, message/history concepts, update-driven client model, and message
   content types.
3. [TDLib method reference](https://core.telegram.org/tdlib/docs/) — the
   generated API classes, functions, updates, options, and types for the
   bundled TDLib schema.
4. [Telegram API methods](https://core.telegram.org/methods) — MTProto method
   inventory; capability is not an assertion that every method is exposed by
   every TDLib build or permitted for every account.

### Telegram client capability domains

The official method/schema references are generated and evolve over time; this
note is a user-facing capability-domain inventory, not a frozen transcription
of every individual method/class. The Telegram/TDLib surface spans at least:

- **Account and security:** authorization, sessions/devices, password and
  recovery, profile and privacy settings, blocked users, contact sync, user
  status, and profile photos.
- **Chat discovery and organization:** main/archive/custom folders, pinned and
  unread state, drafts, chat settings, saved messages, secret chats, invite and
  join flows, and search across chats/contacts/messages.
- **Groups, channels and forums:** members, roles/admin rights, moderation,
  invite links, join requests, admin log, channel posting, forum topics, topic
  history and topic permissions.
- **Messaging:** text/entities, reply/quote, forward/copy, edit/delete, pin,
  scheduling, silent sends, send-as identity, message effects, reactions,
  polls/quizzes, checklists, and bot reply markup.
- **Media and files:** photos, albums, video, round/video notes, audio, voice
  notes, documents, animations/GIFs, stickers/custom emoji, locations, live
  locations, contacts, games, invoices, paid media, streaming, upload/download
  progress, and chat/profile photo changes.
- **Presence and notifications:** online/last-seen states subject to privacy,
  typing/chat actions, read/unread state, notification settings, grouped
  notification updates and push-notification handoff.
- **Real-time and social features:** one-to-one calls, group calls/video chats,
  livestreams, screen sharing, stories, story interactions, gifts, emoji
  statuses and profile audio.
- **Bots, business and payments:** bot commands/inline results/callbacks,
  Telegram Web Apps, business connections and related messages, bot invoices,
  Telegram Stars, gifts, Premium and payment flows.
- **Client/runtime services:** connection/network state, proxy configuration,
  update synchronization, local cache/database management, file transfer and
  notification synchronization.

This list identifies Telegram/TDLib feature families, not unconditional
permissions: availability can depend on the logged-in account, Telegram policy,
chat role, premium/boost eligibility, platform, TDLib version, and OS permission.
The current Sanovabase approval baseline is deliberately smaller; see Sections
4 and 7 below and the canonical specification.

## 3. Current Sanovabase integration boundary

The source exposes a small set of ports: account/session startup, account
identity, loading a bounded chat page, text send/reconciliation, history, media
download/send, and message reply/edit/delete/forward. The concrete
`TdJsonTelegramClient` implements those ports through TDLib JSON over FFI.

Evidence:

- [Telegram client contract](../apps/client/lib/src/telegram/application/telegram_client_port.dart)
- [History, message-action, and media contracts](../apps/client/lib/src/telegram/application/telegram_chat_history_port.dart), [actions](../apps/client/lib/src/telegram/application/telegram_message_actions_port.dart), [media](../apps/client/lib/src/telegram/application/telegram_media_port.dart)
- [TDLib JSON adapter](../apps/client/lib/src/telegram/infrastructure/td_json_telegram_client.dart)
- [Local Telegram models](../apps/client/lib/src/telegram/domain/telegram_models.dart)
- [Runtime projection and history orchestration](../apps/client/lib/src/features/chat/application/telegram_runtime_controller.dart)
- [Current chat UI](../apps/client/lib/src/features/chat/presentation/chat_list_screen.dart) and [message UI](../apps/client/lib/src/features/chat/presentation/chat_screen.dart)
- [Client dependencies and platform integration packages](../apps/client/pubspec.yaml)
- [Approved product boundary](SANOVABASE_CANONICAL_SPEC.md), [forward roadmap](SANOVABASE_IMPLEMENTATION_ROADMAP.md)

The adapter loads the main and archive chat lists, recognizes private chats,
basic groups, supergroups, and channels, retrieves chat summaries and small
avatars, maps selected message content, pages history, downloads files, and
sends text/media. `loadChats` accepts a maximum of 100 items per list call. The
runtime's current hydration requests 100 and does not expose another chat-list
page action. Thus displaying several chat types is present in source, but full
account-wide chat-list completeness is not established.

## 4. Capability comparison

| Capability area | Telegram / TDLib capability (official surface) | Sanovabase evidence now | Status / factual gap |
|---|---|---|---|
| Local account authorization | Phone, code, 2-step password, QR and other supported authorization states through TDLib | Adapter maps phone, email, code, password, registration, QR, and other-device confirmation; TDLib data remains local | **Implemented in source.** This is auth plumbing, not all Telegram account-management screens. |
| Local data and encryption | TDLib local database/files and user-provided database encryption key | Client config supplies local database/files directories and encryption key; secure storage integration exists | **Implemented in source.** Per-platform storage and restart behavior still require platform E2E. |
| Account profile, privacy and devices | Telegram/TDLib exposes profile editing, privacy rules, blocked users, and active-session management | The reviewed client exposes local authorization, `getMe`, and Sanovabase device binding/revocation, but no Telegram account privacy/device-management UI | **Not found for Telegram account management.** Sanovabase's backend device session is a different state from Telegram's active sessions. |
| Main and archived chat lists | TDLib main/archive/folder lists, load/paginate chat items, position updates | Local implementation now requests additional main/archive pages, expands the `getChats` query, exposes a Load more control, and maps TDLib chat-position/unread/title/photo/last-message updates to the list | **Implemented locally for basic main/archive paging and metadata; E2E unverified.** Custom folders remain outside Phase 1; real account ordering, large lists, and reconnect behavior still require verification. |
| Drafts, scheduled messages and saved messages | TDLib has chat draft, scheduled-message and Saved Messages operations | Ordinary message history/send exists; no draft persistence, scheduling UI/request, or special Saved Messages handling was found | **Partial.** A Saved Messages chat may appear as an ordinary accessible chat, but that does not establish Telegram's dedicated saved-message experience. |
| Supported chat types | Private, basic group, supergroup/channel are different TDLib chat types | Mapping recognizes private, basic group, supergroup, channel | **Implemented in source for type mapping.** Forum/topic subtype behavior and permissions are not represented. |
| Group sender identity | Messages identify sender as user/chat; member information and rights are provided by TDLib | Current adapter/model/reducer/UI retain `messageSenderUser` and `messageSenderChat`, resolve names through TDLib and display them on incoming group messages | **Implemented locally; E2E unverified.** Adapter/reducer/widget regressions pass. A real Telegram group with normal and anonymous senders is still required for runtime verification. |
| Chat metadata and profile | Users/chats provide names, usernames, photos, bio/about, status, member/admin data, etc. | `getMe` keeps numeric ID and display name. Chat summary keeps ID/title/type/archive/photo path. | **Partial.** No profile/details screen, username/bio, member list, admin rights/capabilities, or presence/status projection found. |
| Chat avatars | TDLib exposes chat/user photos and downloadable file metadata | Small chat photo is mapped and downloaded; local file updates update avatar path | **Partial.** User/profile-photo details and photo selection/history are not implemented in the reviewed UI. |
| Text history | `getChatHistory` with cursor pagination and live updates | History adapter maps up to 100 messages/page; runtime has older-page cursor and merge behavior | **Implemented in source, bounded.** End-to-end completeness, saved messages and topic history not established. |
| Text communication | Send, reply, edit/delete where account and message permissions allow | Text send with reconciliation; reply/edit/delete/forward ports and TDLib requests. The local message menu asks TDLib `getMessageProperties` before offering reply/copy/edit/forward/delete; composer controls use TDLib chat send capabilities. | **Partial.** Permission-aware message and composer controls are implemented in source; current-account behavior after permission changes still needs Windows E2E. Telegram remains final authority. The canonical `Select Message` action is not implemented in the message menu. |
| Send receipts/read state | TDLib sends pending/success/failure and read updates | Adapter maps selected outgoing send states and `updateChatReadOutbox` to sent/read; maps incoming `updateChatReadInbox` to message read state and unread badge; maps `updateChatUnreadCount` by refreshing the summary from TDLib; runtime calls `viewMessages(force_read: true)` for loaded incoming messages when a conversation is opened | **Implemented locally for opening loaded history; E2E unverified.** It acknowledges all loaded incoming messages on chat open, not only the currently visible viewport. Typing/read marker parity and a comprehensive delivery state model are not established. |
| Chat management | Pin/unpin, archive/unarchive, mute, mark read/unread, delete/clear, folders, chat settings | Archive list is read; no corresponding chat-management methods in the client port/adapter/UI found | **Not found in inspected client.** Existing context menu is not equivalent to Telegram's chat-management menu. |
| Chat membership and discovery | Telegram clients can search contacts, join/leave supported groups/channels, use invite links and inspect member information subject to permissions | The reviewed ports expose existing accessible chats only; no contact, invite/join/leave, or member-management flow was found | **Not found.** This is distinct from listing chats already joined by the account. |
| Search | Search chats/contacts and message history, including server-side queries, subject to API semantics | Chat list filters already loaded titles and last local message preview | **Partial.** Search is local-only; no TDLib search request, contacts search, or message search UI found. |
| Photo/video/file/audio receive | TDLib supports many media constructors, file download state and local paths | Maps photo, video, video note, document, audio, voice note, animation; download on request; photo rendered inline, others opened with OS handler | **Partial.** No in-app video/audio player, albums, streaming/thumbnail variants, or verified type-specific unsupported-content fallback. |
| Photo/video/file/audio send | TDLib supports input media, captions, albums, effects and additional options | UI file picker sends photo, video, audio and document; microphone tap records temporary mono AAC/M4A and maps it to TDLib `inputMessageVoiceNote`; long-press remains a separate AI Voice Translation flow. Recorder currently enforces a three-minute maximum. | **Implemented in local source for common send types; runtime/E2E partially unverified.** Ordinary voice-note capture, permission/error/cleanup, and TDLib request mapping have regression tests, and Windows/Android debug builds pass. No real Telegram voice-note send/receive test has been run on the latest source. The three-minute limit is a Sanovabase implementation constraint whose product approval/desired value should be confirmed; it is not established here as a Telegram limit. Albums, native camera, video-note recording, spoiler/TTL options, and message effects remain unimplemented. |
| File transfer control | TDLib reports file state and supports download/upload management | Adapter handles `updateFile`, triggers avatar downloads and offers manual message-media download | **Partial.** No general transfer queue, visible progress/cancel/retry UI, or in-app playback/streaming pipeline found. |
| Unsupported message content | TDLib defines many content constructors beyond the eight mapped here, including sticker, poll, contact, location, game, invoice, story and paid media | `_mapMessageContent` returns `null` for unknown constructors; the adapter/reducer/UI retains an `unsupportedContentType` marker and displays a generic fallback | **Partial; local regression verified, E2E unverified.** Adapter/reducer/widget tests pass; unsupported content is still not functionally rendered. |
| Text formatting and entities | TDLib formatted text may include entities for links, formatting, mentions, spoilers, custom emoji, etc. | `_formattedText` extracts only the `text` string; models do not carry entities | **Confirmed gap.** Rich formatting, link semantics, mentions, spoilers, and custom emoji rendering are not preserved in the local model. |
| Emoji | Unicode emoji are regular text; Telegram custom emoji are document-backed message entities | Plain text can carry Unicode code points; no entity/custom-emoji document pipeline found | **Partial.** Ordinary emoji rely on installed fonts; Telegram custom static/animated emoji are not rendered as Telegram does. See [custom emoji API](https://core.telegram.org/api/custom-emoji). |
| Reactions | TDLib exposes available/recent reactions and add/remove reaction operations | No reaction fields, update mappings, adapter requests, or UI found | **Not found.** |
| Polls/quizzes/checklists | TDLib message-content constructors and poll/vote/update operations | No models or UI mappings found; the fallback can only show an unsupported-content notice | **Not found as functional content; excluded from approved Phase 1 scope.** |
| Stickers/GIF/animation | TDLib sticker-set/search/send APIs and animation/sticker content | `messageAnimation` is reduced to a generic media attachment; sticker constructors not mapped; no picker/search UI | **Partial / not found.** Generic animation metadata is not a Telegram sticker/emoji experience. |
| Forum topics | TDLib supports forum topics, topic lists and topic-specific history/replies | Send request hard-codes `topic_id: null`; no topic model/list/navigation found | **Not found in inspected client.** Forum topics are also explicitly outside the currently approved Phase 1 scope. |
| Notifications | TDLib Notification API produces grouped active-notification updates; OS presentation is implemented by the client | Adapter enables TDLib notification groups and maps active/add/update/remove events; Flutter local notifications displays one generic, content-free OS notification per TDLib notification ID and removes it when TDLib removes it | **Implemented in source; OS E2E unverified.** Native permission settings, Windows toast activation/packaging, and push/background delivery are not verified. No message body is exposed in OS previews. See [TDLib Notification API](https://core.telegram.org/tdlib/notification-api). |
| Online/last-seen status | TDLib can expose user status subject to Telegram privacy settings | Current chat model has no status field; UI shows connection-to-Telegram state, not peer presence | **Not found.** No fake presence should be added; real status requires TDLib mapping and privacy-aware UI. |
| Typing and activity | TDLib exposes chat-action updates and send-chat-action requests | No `updateChatAction` handling or `sendChatAction` request found in the reviewed adapter | **Not found.** UI cannot accurately show peer typing or report local typing from this implementation. |
| Calls and live streams | Telegram API/TDLib surfaces private calls, group calls/video chats, livestreams and related state | No call API port, audio/video engine integration, call UI, or call updates found | **Not found.** Requires substantial native media/device integration; group calls are outside approved Phase 1 scope. See [group calls](https://core.telegram.org/api/group-calls). |
| Stories | Telegram API supports viewing/posting/managing stories subject to eligibility and permissions | No story model, request mapping, viewer, capture or posting UI found | **Not found; outside Phase 1 scope.** See [Stories API](https://core.telegram.org/api/stories). |
| Contacts and member management | Contacts, groups, member roles, invite links, admin rights and moderation APIs are available with account/chat restrictions | No contact/member/admin ports or UI found | **Not found.** Permission-aware admin/member operations are not in approved Phase 1 scope. |
| Bots and interactive keyboards | TDLib represents bot messages, reply markup, callback and Web App interactions | Message content/reply markup/bot actions are not represented in the local models/UI | **Not found in inspected client.** Ordinary chat with a bot is not equivalent to supporting bot buttons or Web Apps. |
| Telegram payments, Stars, gifts, Premium | Telegram exposes separate payment, Stars, gifts and Premium APIs/features | Sanovabase has its own backend subscription/payment UI; no Telegram-native payment/Stars/gifts integration found | **Not found.** Sanovabase billing is a different system. Telegram bot payments are documented separately and are not implied by current subscription code. |
| Secret chats | TDLib has secret-chat APIs with their own E2E/device semantics | `setTdlibParameters` explicitly sets `use_secret_chats: false` | **Disabled by current configuration.** Do not claim secret-chat support. |
| Themes and visual settings | Telegram clients can offer themes/chat backgrounds and OS-aware presentation; source APIs vary | `SanovabaseApp` uses `ThemeMode.system`; no Telegram theme/settings synchronization found | **Partial.** System theme exists in source; Telegram theme/background parity does not. |
| Native OS integrations | Flutter plugins/native code can connect file picker, camera, microphone, share, local notifications, system audio/video, secure storage, deep links and accessibility | Dependencies include FFI, file selector, microphone recorder, secure storage, path provider, URL launcher, app links. The desktop chat list has a resize handle and right-click menu; message bubbles also have right-click handling | **Partial.** Desktop interactions compile and have UI coverage, but need interactive Windows E2E. No camera, share-sheet, in-app video/audio playback, contact, or call-system plugin appears in `pubspec.yaml`. These are implementation opportunities, not proof of impossibility. |
| Platform TDLib delivery | TDLib can be used on multiple OSes, but each app must ship/link a compatible native library and handle OS policies | Dart FFI adapter exists; platform integration/build files exist in client | **Partial / requires per-platform evidence.** A source bridge does not prove Windows/macOS/iOS/Android artifacts, permissions, lifecycle, or physical-device E2E. |

### Approved Phase 1 versus Telegram's broader feature set

The comparison above is deliberately broader than the implementation mandate.
The [canonical specification](SANOVABASE_CANONICAL_SPEC.md) and
[roadmap](SANOVABASE_IMPLEMENTATION_ROADMAP.md) are the authority for product
scope. The following are **approved Phase 1 obligations** where this source
review still finds incomplete or unverified evidence:

1. Complete and live-correct access to the main/archive lists and conversations
   for private chats, basic groups, supergroups and channels, including group
   sender identity and Telegram-reported permission-aware controls.
2. Normal text and common photo/video/file/voice/audio communication, with
   honest fallback for unsupported content. Ordinary voice-note composition is
   now separate from AI Voice Translation and locally covered through recorder,
   TDLib payload, permission, and widget tests. The latest source has Windows
   and Android debug builds, but a real-account voice-note send/receive E2E has
   not been performed. The generic fallback also lacks real-account verification.
3. TDLib-derived message state, one-message/one-bubble reconciliation and at
   most one Sanovabase notification per incoming message. The local source now
   maps inbox/outbox read updates and unread counts, calls TDLib `viewMessages`
   when a chat is opened, and connects TDLib's notification update stream to
   platform local notifications. Native notification behavior still needs OS
   and Windows packaged-app verification.
4. A familiar, responsive chat experience that keeps working when AI is
   inactive. Desktop resize/right-click source changes exist locally, but
   source presence alone does not prove the Windows experience or other
   platforms' behavior. The current message menu also lacks the canonical
   `Select Message` action.

Custom folders, rich Telegram account management, custom emoji/stickers,
reactions, advanced search, bots/Web Apps and Telegram-native payments are
**documented gaps or extension opportunities**, not automatically approved
Phase 1 deliverables. Complex forum topics, polls/quizzes, calls, stories and
other advanced Telegram-specific features are explicitly **deferred** by the
canonical specification. Their absence must not be mislabeled as a Phase 1
implementation failure, and their feasibility does not authorize adding them.

## 5. Source evidence for the strongest gaps

These are code facts from the inspected working tree:

1. `TelegramChatSummary` only carries chat ID, title, last activity, type,
   archived flag, and avatar metadata. `TelegramMessageUpdate`
   now carries sender identity, but still no formatted-text entity list:
   [telegram_models.dart](../apps/client/lib/src/telegram/domain/telegram_models.dart).
2. `loadChats` loads main and archive lists with a caller-supplied maximum of
   100; runtime hydration asks for 100: [TDLib adapter](../apps/client/lib/src/telegram/infrastructure/td_json_telegram_client.dart), [runtime](../apps/client/lib/src/features/chat/application/telegram_runtime_controller.dart).
3. The chat type mapper handles private/basic group/supergroup/channel. The
   adapter's update switch handles authorization/connection/file, new message,
   message content, delete, send outcomes, chat-position/title/photo/last-message,
   unread-count, incoming-read, permissions, outgoing-read and TDLib notification
   API updates. It does not handle profile-status/reaction updates in the reviewed switch:
   [TDLib adapter](../apps/client/lib/src/telegram/infrastructure/td_json_telegram_client.dart).
4. The content mapper handles only text, photo, video, video note, document,
   audio, voice note, and animation; its default branch is `null`. The current
   caller paths retain a generic unsupported-content marker rather
   than dropping the message; local adapter/reducer/widget tests now cover it.
   Captions and formatted text retain only the raw text value, discarding
   entities: same [TDLib adapter](../apps/client/lib/src/telegram/infrastructure/td_json_telegram_client.dart).
5. Outgoing media supports photo, video, audio, document, and voice note. The
   voice-note composer records an AAC/M4A file into the application temporary
   directory and removes it after send/cancel, on recorder disposal, or on next
   process startup. The adapter maps it to `inputMessageVoiceNote`; regression
   tests assert this request. A physical microphone permission/capture and live
   Telegram delivery check remain unverified: [recorder](../apps/client/lib/src/features/chat/infrastructure/transient_telegram_voice_note_recorder.dart),
   [adapter](../apps/client/lib/src/telegram/infrastructure/td_json_telegram_client.dart).
6. The outgoing message request supplies `topic_id: null`; no chat-management,
   reaction, poll, or notification ports were found in the Telegram client
   contracts listed above.
7. The approved Phase 1 specification requires common text/media communication
   across private chats, groups, supergroups and channels; it explicitly defers
   complex forum topics, polls/quizzes, calls, stories, and other advanced
   features: [canonical specification](SANOVABASE_CANONICAL_SPEC.md), [roadmap](SANOVABASE_IMPLEMENTATION_ROADMAP.md).
8. The current chat-list UI contains a resize handle and
   `onSecondaryTapDown` context-menu handler. These are UI affordances; the
   reviewed Telegram client ports still do not implement archive/unarchive,
   pin, mute, or mark-as-read actions: [chat-list UI](../apps/client/lib/src/features/chat/presentation/chat_list_screen.dart),
   [client port](../apps/client/lib/src/telegram/application/telegram_client_port.dart).
9. The voice-note recorder defaults to a three-minute maximum via
   `TransientTelegramVoiceNoteRecorder._maximumDuration`; confirm this product
   constraint before treating it as final policy: [recorder](../apps/client/lib/src/features/chat/infrastructure/transient_telegram_voice_note_recorder.dart).
10. The canonical specification includes `Select Message`, but the current
    message action enum contains reply, translate, copy, edit, forward and
    delete only: [canonical requirement](SANOVABASE_CANONICAL_SPEC.md),
    [chat screen](../apps/client/lib/src/features/chat/presentation/chat_screen.dart).

### Direct official API anchors for selected gaps

- [Chat permissions](https://core.telegram.org/tdlib/docs/classtd_1_1td__api_1_1chat_permissions.html)
  distinguish allowed text, photo, video, document, audio and voice actions;
  the adapter projects these send capabilities and the composer gates controls
  using them. Telegram remains authoritative and may still reject an operation.
- [MessageSender](https://core.telegram.org/tdlib/docs/classtd_1_1td__api_1_1_message_sender.html)
  has user and chat variants; the local model now retains both.
- [getChatHistory](https://core.telegram.org/tdlib/docs/classtd_1_1td__api_1_1get_chat_history.html)
  supports cursor-based history, which the client calls in bounded pages.
- [updateChatPosition](https://core.telegram.org/tdlib/docs/classtd_1_1td__api_1_1update_chat_position.html)
  changes chat-list ordering; the adapter refreshes the corresponding summary
  from TDLib when this update arrives.
- [searchChats](https://core.telegram.org/tdlib/docs/classtd_1_1td__api_1_1search_chats.html)
  searches known chats; the current UI only filters its loaded list. Broader
  server/message search uses other APIs and is not implied by this method.
- [addMessageReaction](https://core.telegram.org/tdlib/docs/classtd_1_1td__api_1_1add_message_reaction.html)
  is available in TDLib; no corresponding request or reaction projection was
  found in the client.

## 6. Native integrations that can make Sanovabase better

TDLib provides the Telegram client/data plane; native Flutter/platform
integrations can improve the experience around it. Examples are not claims of
current support:

- **Windows/macOS:** native menus/context menus,
  global keyboard shortcuts, system file open/save, notifications, window
  sizing beyond the current resizable chat-list pane, taskbar/dock unread badge, multi-window behavior, accessibility and
  OS media playback.
- **Android:** share intents, notification channels, notification actions,
  microphone/camera permissions, Android audio focus, background execution and
  OS media controls where product policy permits.
- **iOS:** share sheet, notification permissions/actions, microphone/camera
  permissions, audio session, background/push behavior and OS media controls
  within iOS restrictions.
- **All platforms:** accessible keyboard navigation, selectable/rich text,
  emoji rendering, in-app media viewing, drag-and-drop files on desktop, and
  theme/locale adaptation.

Native integration must keep the architectural boundary: TDLib session,
encryption key and message/media cache stay on-device. Sending message/media to
Telegram or submitting selected text/audio to the AI backend must remain an
explicit user action or an explicitly enabled per-chat preference, as required
by the canonical specification.

## 7. Priority implied by approved product decisions

This is a fact-based sequencing suggestion, not a change to Owner-approved
scope:

1. **Finish Phase 1 communication parity foundations:** prove complete chat
   discovery/pagination, group sender identity, chat metadata/avatars, recent
   previews/unread/read status, message entities, the canonical `Select Message`
   action, and permission-aware actions.
2. **Complete common media:** add inline photo/video/audio experiences and
   proper voice-note handling, send progress/cancellation, and clear fallbacks
   for unsupported content.
3. **Complete Telegram-like desktop/mobile UX around those capabilities:** the
   resizable desktop chat-list pane and right-click menus exist in local source;
   verify them interactively, then add chat-level context actions backed by real
   TDLib operations, keyboard and
   native window behavior, empty/loading/error states, notifications and
   accessibility.
4. **Integrate AI without weakening communication:** translation and voice
   translation should remain optional overlays/workflows; normal messaging must
   work with AI inactive, expired, offline, or unavailable.
5. **Evaluate advanced Telegram surfaces only with explicit prioritization:**
   forum topics, polls, calls, stories, bots/Web Apps, reactions, stickers,
   Telegram-native payments and secret chats are not interchangeable with the
   approved Phase 1 acceptance baseline.

Every row labelled implemented in source still needs appropriate unit/widget,
TDLib-adapter, and authorized real-account E2E evidence before being called
verified. Platform readiness is a separate axis from source feature coverage.

### Latest local verification

On 7 December 2026, from `apps/client`, after ordinary voice-note
recording/sending was added:

- Focused recorder/adapter/widget/runtime-bootstrap command covering four test
  files: **65 tests passed**, exit code 0.
- Full `flutter test --no-pub`: **224 tests passed**, exit code 0.
- `flutter analyze --no-pub`: exit code 0, **No issues found**.
- `dart format lib test`: exit code 0, **0 files changed**.
- `flutter build windows --debug --no-pub`, with the configured local TDLib
  package: exit code 0, Windows debug executable built.
- `flutter build apk --debug --no-pub`: exit code 0, Android debug APK built.

The latest observed Windows launch did not reach Telegram authorization because
the Telegram API ID and API hash were not supplied as compile-time `dart-define`
values. Therefore there is no fresh Windows account E2E result for that source.
These local checks also do not establish GitHub CI for later local changes.

The voice-note tests cover temporary-file lifecycle, permission and encoder
failures, duration limit, disposal/cancel, and the TDLib voice-note request
payload. The notification tests verify deduplication by TDLib notification ID,
queuing before OS permission initialization, generic previews, and applying
TDLib removals. These are local source/build checks; they do not replace a
physical microphone test, authorized Telegram voice-note send/receive E2E,
actual notification permission/delivery testing, Windows toast
packaging/activation, or push/background receipt checks on a running device.
No production account, endpoint, or data was used.

## 8. Official source index

- [TDLib](https://core.telegram.org/tdlib)
- [Getting started with TDLib](https://core.telegram.org/tdlib/getting-started)
- [TDLib API docs](https://core.telegram.org/tdlib/docs/)
- [TDLib Notification API](https://core.telegram.org/tdlib/notification-api)
- [Telegram API method index](https://core.telegram.org/methods)
- [Uploading and downloading files](https://core.telegram.org/api/files)
- [Message entities](https://core.telegram.org/api/entities)
- [Custom emoji](https://core.telegram.org/api/custom-emoji)
- [Stories](https://core.telegram.org/api/stories)
- [Group calls](https://core.telegram.org/api/group-calls)
- [Payments API](https://core.telegram.org/api/payments)
