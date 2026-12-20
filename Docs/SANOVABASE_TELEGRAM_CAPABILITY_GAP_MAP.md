# Sanovabase Telegram Capability and Gap Map

**Assessment date:** 13 December 2026
**Purpose:** Evidence-based inventory of Telegram/TDLib capabilities, native app
integration opportunities, and the capabilities found or not found in the
current Sanovabase Flutter client source.
**Review baseline:** commit `79cd1819d3a75d7ebdf76c5c14feb02e049ecb18` on
`Crossgram-AndroidTest-Firebase` and the current local source tree. Hosted CI,
physical-device native-loader E2E, and real-account E2E remain separate
evidence gates.
**Current source under review:** the local tree includes later client work
for onboarding/session recovery, media, Saved Messages, peer profiles and
presence, searchable translation targets, direct-send behavior, and localized
message states. The current local work adds contact/message search;
mute/unmute, confirmed clear-history, and custom chat-folder actions; per-file
transfer progress, download cancellation, queued multi-file sends, TDLib
photo/video album send and receive grouping, retry for failed sends when TDLib
marks them retryable, camera photo capture, video-note capture, and in-app
media previews/players. These source changes have no real-account E2E yet. The
latest full Flutter suite passed 260 tests, formatting passed, and analyzer
reported no issues in the latest completed quality run. Platform builds, hosted
native jobs for the latest media checkpoint, and real-account E2E remain
separate evidence gates. Phase 1 shell work now persists the desktop
chat-list pane width and hardens avatar fallback rendering; this does not close
the broader layout, media, profile, or interaction parity gaps. The latest
conversation-shell increment applies Telegram-style asymmetric message-bubble
corners and compact rounded chat-row hover/selection surfaces; this remains a
visual parity increment rather than complete theme/background parity.

The profile media loader keeps independent pagination cursors for the Media,
Files, and Links sections, so switching tabs does not reuse another filter's
cursor or hide its remaining page. This improves local parity but does not
change the bounded-page or real-account E2E limitations below.
The Media section also filters its local projection to visual media (photo,
video, and animation); documents are shown only in Files rather than duplicated
across both sections. Profile detail metadata now uses a flat rounded list
section rather than a generic Card, which is closer to Telegram's native
profile surface without changing the available data.
The chat search field now has an explicit clear action that resets only the
query and reissues the existing TDLib search callback; active content, chat
type, date, and sender filters remain intact.

The current local checkpoint additionally implements TDLib-backed standard and
custom reaction parsing, reaction interaction updates, add/remove requests, and
an emoji reaction picker/chips. Custom reactions are shown with an explicit
fallback icon/label and retain their TDLib identifier; they are not presented as
Telegram artwork until a dedicated custom-emoji document renderer exists. The
local targeted reducer, TDLib adapter, and widget tests pass; real-account
reaction permissions and platform rendering remain unverified.

Telegram settings now also expose active TDLib sessions in a device list. The
current session is identified and other sessions can be terminated only after a
confirmation dialog; live-account behavior remains an E2E gate.

Message selection now supports confirmed bulk deletion and multi-message
forwarding through dedicated TDLib `deleteMessages`/`forwardMessages` requests.
Forwarding checks the destination chat's send capabilities before transmission;
authorized-account behavior remains an E2E gate.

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
runtime's initial hydration requests 100, and the root chat list requests the
next page automatically near the scroll end while retaining an explicit
fallback button. Search, archive, and folder views remain separately scoped.
Thus displaying several chat types is present in source, but full account-wide
chat-list completeness is not established.

## 4. Capability comparison

| Capability area | Telegram / TDLib capability (official surface) | Sanovabase evidence now | Status / factual gap |
|---|---|---|---|
| Local account authorization | Phone, code, 2-step password, QR and other supported authorization states through TDLib | Adapter maps phone, email, code, password, registration, QR, and other-device confirmation; TDLib data remains local | **Implemented in source.** This is auth plumbing, not all Telegram account-management screens. |
| Local data and encryption | TDLib local database/files and user-provided database encryption key | Client config supplies local database/files directories and encryption key; secure storage integration exists | **Implemented in source.** Per-platform storage and restart behavior still require platform E2E. |
| Account profile, privacy and devices | Telegram/TDLib exposes profile editing, privacy rules, blocked users, and active-session management | The client exposes local authorization, `getMe`, and Sanovabase device binding/revocation. Telegram settings load TDLib active sessions, identify the current session, and terminate other sessions after confirmation. The account settings surface now edits the authenticated account's first name, last name and bio through dedicated `setName`/`setBio` calls. Privacy rules and blocked-user management remain absent. | **Partial.** Telegram session management and basic profile editing are implemented locally; privacy/blocked-user flows and live-account verification remain open. Sanovabase backend sessions remain a separate state. |
| Main, archived and custom chat lists | TDLib main/archive/folder lists, load/paginate chat items, position updates | Main/archive use TDLib loading and pagination. Custom folders can be created/deleted, loaded with a Load more control, and chats can be added/removed through the chat context menu. Folder membership and updates are sourced from TDLib. | **Implemented in source; live-account behavior unverified.** Each folder page loads up to 100 additional chats; ordering, limits and reconnect behavior need E2E. |
| Drafts, scheduled messages and saved messages | TDLib represents Saved Messages as the account's private chat with itself; drafts and scheduled messages have separate TDLib operations | Client identifies the self chat from `chatTypePrivate.user_id == getMe().id`, persists topic-aware drafts, sends scheduled/silent/when-online text, lists scheduled messages, and supports cancellation through TDLib | **Implemented in source; real-account E2E unverified.** Telegram Saved Messages tags/search organization and scheduled-message editing/repeat controls are not represented. |
| Supported chat types | Private, basic group, supergroup/channel are different TDLib chat types | Mapping recognizes private, basic group, supergroup, channel | **Implemented in source for type mapping.** Forum/topic subtype behavior and permissions are not represented. |
| Group sender identity | Messages identify sender as user/chat; member information and rights are provided by TDLib | Current adapter/model/reducer/UI retain `messageSenderUser` and `messageSenderChat`, resolve names through TDLib and display them on incoming group messages | **Implemented locally; E2E unverified.** Adapter/reducer/widget regressions pass. A real Telegram group with normal and anonymous senders is still required for runtime verification. |
| Chat metadata and profile | Users/chats provide names, usernames, photos, bio/about, status, member/admin data, etc. | TDLib peer-profile requests populate a dedicated in-app profile/details screen for users, basic groups, supergroups and channels. It shows available name, username, bio/about, photo and member counts; chat headers use TDLib member counts where available. Group/supergroup/channel profiles now expose a Members tab populated from TDLib member IDs, user records and authoritative member statuses. The conversation header opens that internal profile by TDLib chat ID, including private groups/channels without a public username. Public usernames and message mention entities also route to the in-app profile flow. The profile loads a bounded shared-media page through `searchChatMessages` when the local projection has no media, then exposes localized Media, Files, and Links sections only when corresponding message data exists; Media supports an in-profile Load more action when TDLib returns an oldest-message cursor. The Media section filters visual media while Files contains documents, and each section maintains its own pagination cursor. | **Partial / local source implemented; E2E unverified.** The remote page is bounded to 50 items and the member list is bounded to 200 requests/50 UI items. Admin rights/actions, privacy controls, and peer-photo editing/history remain open. The authenticated account's basic profile editing is available from Telegram Settings. Missing fields stay omitted rather than fabricated. |
| Chat avatars | TDLib exposes chat/user photos and downloadable file metadata | Small chat photos are mapped/downloaded for rows and headers; peer-profile requests expose user/chat photo data and local file updates update paths | **Partial.** Profile display is implemented, but photo editing/history and verified behavior across all platforms remain absent. |
| Text history | `getChatHistory` with cursor pagination and live updates | History adapter maps up to 100 messages/page; runtime has older-page cursor and merge behavior; Saved Messages opens through the same history port | **Implemented in source, bounded.** End-to-end completeness, saved-message history, and topic history still need account-level E2E verification. |
| Text communication | Send, reply, edit/delete/select/copy/forward where account and message permissions allow | Text send with reconciliation; reply, edit/delete/forward ports and TDLib requests. Reply metadata is retained from `messageReplyToMessage` and rendered as a compact preview in the bubble. The local message menu asks TDLib `getMessageProperties` before offering permission-gated actions; composer controls use TDLib chat send capabilities. `Select Message` enters local multi-select mode with a selected-count toolbar, copy, confirmed bulk delete, and destination capability-checked multi-forward. | **Implemented locally; live-account action results remain an E2E gate.** Telegram remains final authority for permissions and revoke behavior. |
| Send receipts/read state | TDLib sends pending/success/failure and read updates | Adapter maps selected outgoing send states and `updateChatReadOutbox` to sent/read; maps incoming `updateChatReadInbox` to message read state and unread badge; maps `updateChatUnreadCount` by refreshing the summary from TDLib; runtime calls `viewMessages(force_read: true)` for loaded incoming messages when a conversation is opened | **Implemented locally for opening loaded history; E2E unverified.** It acknowledges all loaded incoming messages on chat open, not only the currently visible viewport. Typing/read marker parity and a comprehensive delivery state model are not established. |
| Chat management | Pin/unpin, archive/unarchive, mute, mark read/unread, delete/clear, folders, chat settings | Chat-list context menu exposes archive/unarchive, pin/unpin, mark read/unread, mute/unmute, confirmed clear-history, and add/remove chat in custom folders. Message context actions also expose Pin/Unpin from TDLib message capabilities and call `pinChatMessage`/`unpinChatMessage`. Pinned state is hydrated from `message.is_pinned`, updated live through `updateMessageIsPinned`, shown on the message bubble, and surfaced in a tappable in-conversation banner. Folders can be created, listed, paged and deleted. Clear-history removes the in-memory projection only after TDLib confirms; Saved Messages excludes destructive/action entries. | **Core requested actions implemented in source; account behavior unverified.** Advanced folder filters/share links and Telegram's broader per-chat settings are not implemented. Pinned rendering/navigation still needs real-account E2E validation. |
| Chat membership and discovery | Telegram clients can search contacts, join/leave supported groups/channels, use invite links and inspect member information subject to permissions | Search now combines TDLib `searchChats` and `searchContacts`; contact results resolve to private chats via `createPrivateChat` without sending a message. Public search results outside the current chat list expose Join, backed by TDLib `joinChat`. Pasting a `t.me/+…` or `t.me/joinchat/…` invite into the search field exposes a Join action backed by normalized `joinChatByInviteLink`. Group, supergroup and channel chat menus expose a confirmed Leave action backed by TDLib `leaveChat`; Telegram remains authoritative on permissions and approval. | **Partial.** Contact discovery, public/invite-link join, and leaving an existing group/channel are implemented locally; member-management flows remain open. |
| Search | Search chats/contacts and message history, including server-side queries, subject to API semantics | Search field combines TDLib known-chat, public-chat, contact, and message-text search. Results preserve their source category and the UI groups them as Chats, Contacts, and Messages. Message results retain separate TDLib cursors for the main and archived chat lists, expose a Load more result action, support TDLib content filters for all, photos, videos, documents, URLs, chat-type filters for private/group/supergroup/channel, an optional date range, and a sender username or numeric user-ID filter resolved through TDLib. Selecting a message result carries its message ID into the conversation and reveals it when loaded, requesting older pages when necessary. The search field also exposes a clear button and `Ctrl+F`/`Cmd+F` focus plus `Escape` clear shortcuts. | **Partial; local source implemented.** Exact navigation for a target outside the bounded history retry window and account/server result completeness remain open. Sender resolution is limited by Telegram visibility and username rules. Shortcut behavior still needs platform/accessibility validation. |
| Photo/video/file/audio receive | TDLib supports many media constructors, file download state and local paths | Maps photo, video, video note, document, audio, voice note, animation; file updates expose download/upload progress and cancel-download. Small photos and thumbnails are downloaded in the background. Messages with a shared TDLib album ID render as a grouped media layout; photos and audio/video can be previewed/played in-app where the plugin supports the platform. Photo and fallback-video surfaces use bounded natural aspect ratios from TDLib width/height metadata. | **Implemented in source for mapped formats; E2E unverified.** Codec/plugin availability is platform-dependent; unsupported formats retain a generic fallback. Streaming and broad content coverage remain open. |
| Photo/video/file/audio send | TDLib supports input media, captions, albums, effects and additional options | Multi-select file picker sends eligible 2–10 photo/video selections with TDLib `sendMessageAlbum`; other selections use a sequential queue. Camera dialog captures photos and records video notes using the platform camera plugin. Microphone tap records temporary mono AAC/M4A voice notes; long-press remains a separate AI Voice Translation flow. | **Implemented in source; E2E unverified.** Camera plugin dependencies are present for Android, iOS, and Windows; unsupported targets report camera unavailable and retain file-picker sending. The voice recorder's three-minute maximum is a Sanovabase constraint, not a Telegram limit. Spoiler/TTL options and message effects remain unimplemented. |
| File transfer control | TDLib reports file state and supports download/upload management | `updateFile` drives per-file progress; downloads can be cancelled and retried by invoking download again. Multi-file sends run sequentially and the user can stop items that have not started. Failed outgoing messages show a retry action only when TDLib marks that message retryable. | **Implemented in source with bounded controls; E2E unverified.** Stopping the app queue does not cancel the currently uploading message. There is no persistent transfer history or generic active sent-message upload cancellation. |
| Unsupported message content | TDLib defines many content constructors beyond the common media set | `_mapMessageContent` covers text, poll, checklist, media, sticker, contact/location, games, invoices, stories, calls, paid media, gifts/giveaways, payments and suggested-post content; unknown constructors retain an `unsupportedContentType` marker | **Partial; local regression verified, E2E unverified.** Unknown future constructors still use an honest generic fallback. |
| Text formatting and entities | TDLib formatted text may include entities for links, formatting, mentions, spoilers, custom emoji, etc. | The model preserves TDLib entity type, UTF-16 offset/length, and constructor payload. The renderer styles bold, italic, underline, strikethrough, code/pre and spoiler ranges; spoilers reveal on tap. URL, text-URL, email and phone entities render as links and open only `http`, `https`, `tg`, `mailto` or `tel` targets. | **Core formatting and common link entities implemented and unit-tested locally; Windows E2E unverified.** Other semantic entities remain preserved but do not yet have dedicated navigation/rendering; custom emoji still lacks its document/render pipeline. |
| Emoji | Unicode emoji are regular text; Telegram custom emoji are document-backed message entities | Plain text can carry Unicode code points; no entity/custom-emoji document pipeline found | **Partial.** Ordinary emoji rely on installed fonts; Telegram custom static/animated emoji are not rendered as Telegram does. See [custom emoji API](https://core.telegram.org/api/custom-emoji). |
| Reactions | TDLib exposes available/recent reactions and add/remove reaction operations | Message models/reducer retain reaction type, count and chosen state; TDLib maps `interaction_info`, handles `updateMessageInteractionInfo`, loads account-available reactions, and sends add/remove requests. The message context menu opens a picker for standard and custom reactions; custom reactions use an explicit fallback icon/label while preserving their TDLib identifier. Message bubbles show selectable counts for both kinds. | **Implemented locally with honest fallback for custom artwork.** Real-account permissions, premium/custom availability, custom-emoji artwork rendering and E2E remain unverified. |
| Polls/quizzes/checklists | TDLib message-content constructors and poll/vote/update operations | Poll and quiz models/rendering/voting, checklist readable rendering, and composer poll creation are implemented through dedicated ports and TDLib mappings | **Implemented in source; real-account E2E and advanced checklist editing remain open.** |
| Stickers/GIF/animation | TDLib sticker-set/search/send APIs and animation/sticker content | Adapter maps `messageSticker` to a dedicated sticker attachment, loads installed/searchable sets and custom emoji documents, sends `inputMessageSticker`, renders downloaded sticker files, and exposes a composer picker with custom-emoji ID loading. GIF/animation remains a separate generic media path. | **Sticker/custom-emoji contract and UI implemented locally; real-account eligibility, premium/custom availability, remote asset rendering, and E2E remain unverified.** |
| Forum topics | TDLib supports forum topics, topic lists and topic-specific history/replies | Topic list/history, main-pane topic navigation, topic-aware replies/sends, drafts and topic close navigation are implemented | **Implemented in source; real-account E2E and full topic administration remain open.** |
| Notifications | TDLib Notification API produces grouped active-notification updates; OS presentation is implemented by the client | Adapter enables TDLib notification groups and maps active/add/update/remove events; Flutter local notifications displays one generic, content-free OS notification per TDLib notification ID and removes it when TDLib removes it | **Implemented in source; OS E2E unverified.** Native permission settings, Windows toast activation/packaging, and push/background delivery are not verified. No message body is exposed in OS previews. See [TDLib Notification API](https://core.telegram.org/tdlib/notification-api). |
| Online/last-seen status | TDLib can expose user status subject to Telegram privacy settings | User presence is projected from TDLib status updates and peer lookup into private-chat headers; readiness of the local TDLib connection is not used as peer presence | **Implemented locally; E2E unverified.** Telegram privacy may return approximate or unavailable presence, which the UI preserves without inventing a timestamp. Group/channel headers use member counts or omit the subtitle. |
| Typing and activity | TDLib exposes chat-action updates and send-chat-action requests | Adapter maps `updateChatAction` into per-chat activity state for typing, voice recording, media upload, and sticker selection; conversation headers show localized typing/voice-recording feedback. The composer sends a debounced `chatActionTyping` while a non-empty draft is active, sends upload/recording actions around outgoing media operations, and sends `chatActionCancel` after clearing, completion, or timeout. | **Implemented locally; real-account E2E remains open.** |
| Calls and live streams | Telegram API/TDLib surfaces private calls, group calls/video chats, livestreams and related state | One-to-one Windows x64 voice-call slice now maps TDLib `updateCall`/`updateNewCallSignalingData`, uses the pinned tgcalls/WebRTC native DLL through Dart FFI, packages the required DLLs, and exposes outgoing plus process-level incoming/accept/reject/mute/end controls. Group calls, video calls, livestreams, duration/reconnect UX, and real-account media interoperability remain unverified. | **Windows x64 native source/package implemented; two-account real voice-call E2E still required.** Group calls are outside approved Phase 1 scope. See [group calls](https://core.telegram.org/api/group-calls) and the [Windows Calls readiness record](TELEGRAM_CALLS_WINDOWS_X64_READINESS.md). |
| Stories | Telegram API supports viewing/posting/managing stories subject to eligibility and permissions | Story model/port, active-story loading, photo/video posting and camera capture are exposed in the Telegram-native features surface | **Implemented in source; real-account eligibility, viewer parity and E2E remain open.** See [Stories API](https://core.telegram.org/api/stories). |
| Contacts and member management | Contacts, groups, member roles, invite links, admin rights and moderation APIs are available with account/chat restrictions | Contact messages, group sender/member lookup, bounded group member listing with TDLib role mapping, profile metadata and contact/location composer flows exist; invite-link/public join and leave flows are available. Group profiles expose invite-link list/create/copy/revoke and pending join-request approve/reject through TDLib, guarded by `can_invite_users`. The Members tab only exposes Ban/Unban, Restrict/Remove-restrictions, or Promote/Demote controls after TDLib confirms the corresponding creator/admin rights. Mutations use explicit `setChatMemberStatus` payloads with confirmation; promotion opens a localized editor for the modeled TDLib administrator rights and serializes the selected flags. | **Partial.** Member read/listing, guarded moderation, configurable modeled promotion/demotion, invite-link lifecycle, join-request processing, and join/leave operations are implemented locally; newer TDLib rights not in the model, granular restriction presets, invite analytics and broader moderation remain open. |
| Bots and interactive keyboards | TDLib represents bot messages, reply markup, callback and Web App interactions | Inline keyboard models/rendering, callback-query actions, bot command discovery and Telegram Web App launch surfaces are implemented through dedicated ports | **Implemented in source; real bot/account E2E and broader Web App capability coverage remain open.** |
| Telegram payments, Stars, gifts, Premium | Telegram exposes separate payment, Stars, gifts and Premium APIs/features | Telegram-native invoice/payment form, provider Web App validation, Stars options and modern gift/giveaway message mapping are present; Crossgram subscription billing remains separate | **Partial.** Gift purchase/Premium management and full payment E2E remain open. Telegram bot payments are distinct from Crossgram billing. |
| Secret chats | TDLib has secret-chat APIs with their own E2E/device semantics | `setTdlibParameters` explicitly sets `use_secret_chats: false` | **Disabled by current configuration.** Do not claim secret-chat support. |
| Themes and visual settings | Telegram clients can offer themes/chat backgrounds and OS-aware presentation; source APIs vary | Crossgram now persists an app-level system/light/dark choice and applies the Telegram-like light/dark palettes; Telegram theme/background synchronization is not yet wired | **Partial.** App theme choice is implemented and verified; Telegram theme/background parity does not. |
| Native OS integrations | Flutter plugins/native code can connect file picker, camera, microphone, share, local notifications, system audio/video, secure storage, deep links and accessibility | Dependencies include camera/camera_windows, file selector, microphone recorder, audio/video playback, secure storage, path provider, URL launcher and app links. Android CAMERA and iOS camera usage text are declared. The desktop chat list has resizing/right-click; message bubbles and chat rows support right-click menus. | **Partial; platform E2E needed.** Camera plugin availability and codecs differ by target. Share sheet, call system, accessibility audit, OS permission flows and packaged builds are not verified. |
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
   inactive. Desktop resize/right-click source changes and message selection
   exist locally, but source presence alone does not prove the Windows
   experience or other platforms' behavior.

Rich Telegram account management, custom emoji/stickers, advanced
search, bots/Web Apps and Telegram-native payments are **documented gaps or
extension opportunities**, not automatically approved Phase 1 deliverables.
Custom-folder basics, mute/unmute, and confirmed clear-history are now explicit
Owner-requested local implementation work; the broad Telegram settings surface
and advanced folder rules/sharing remain outside this completed change set.
Complex forum topics, polls/quizzes, calls, stories and
other advanced Telegram-specific features are explicitly **deferred** by the
canonical specification. Their absence must not be mislabeled as a Phase 1
implementation failure, and their feasibility does not authorize adding them.

## 5. Source evidence for the strongest gaps

These are code facts from the inspected working tree:

1. `TelegramChatSummary` only carries chat ID, title, last activity, type,
   archived flag, and avatar metadata. `TelegramMessageUpdate` carries sender
   identity and the local text entity list:
   [telegram_models.dart](../apps/client/lib/src/telegram/domain/telegram_models.dart).
2. `loadChats` loads main and archive lists with a caller-supplied maximum of
   100; runtime hydration asks for 100: [TDLib adapter](../apps/client/lib/src/telegram/infrastructure/td_json_telegram_client.dart), [runtime](../apps/client/lib/src/features/chat/application/telegram_runtime_controller.dart).
3. The chat type mapper handles private/basic group/supergroup/channel. The
   adapter's update switch handles authorization/connection/file, new message,
   message content, delete, send outcomes, chat-position/title/photo/last-message,
   unread-count, incoming-read, permissions, outgoing-read, chat activity,
   reaction interaction info, and TDLib notification API updates. User presence
   remains a separate status lookup/update path:
   [TDLib adapter](../apps/client/lib/src/telegram/infrastructure/td_json_telegram_client.dart).
4. The content mapper handles only text, photo, video, video note, document,
   audio, voice note, and animation; its default branch is `null`. The current
   caller paths retain a generic unsupported-content marker rather
   than dropping the message; local adapter/reducer/widget tests now cover it.
   Captions and formatted text now retain validated TDLib entities and the raw
   text value: same [TDLib adapter](../apps/client/lib/src/telegram/infrastructure/td_json_telegram_client.dart).
5. Outgoing media supports photo, video, audio, document, and voice note. The
   voice-note composer records an AAC/M4A file into the application temporary
   directory and removes it after send/cancel, on recorder disposal, or on next
   process startup. The adapter maps it to `inputMessageVoiceNote`; regression
   tests assert this request. A physical microphone permission/capture and live
   Telegram delivery check remain unverified: [recorder](../apps/client/lib/src/features/chat/infrastructure/transient_telegram_voice_note_recorder.dart),
   [adapter](../apps/client/lib/src/telegram/infrastructure/td_json_telegram_client.dart).
6. The outgoing message request supplies `topic_id: null`; reaction operations
   now have a dedicated port and TDLib adapter mapping, while no poll port was
   found in the Telegram client contracts. The notification stream and
   local-notification port are implemented separately as described in the
   capability table above.
7. The approved Phase 1 specification requires common text/media communication
   across private chats, groups, supergroups and channels; it explicitly defers
   complex forum topics, polls/quizzes, calls, stories, and other advanced
   features: [canonical specification](SANOVABASE_CANONICAL_SPEC.md), [roadmap](SANOVABASE_IMPLEMENTATION_ROADMAP.md).
8. The current local chat-list UI contains a resize handle, right-click menu,
   TDLib chat search and action ports for archive/pin/read state:
   [chat-list UI](../apps/client/lib/src/features/chat/presentation/chat_list_screen.dart),
   [chat actions](../apps/client/lib/src/telegram/application/telegram_chat_actions_port.dart),
   [chat search](../apps/client/lib/src/telegram/application/telegram_chat_search_port.dart),
   [TDLib adapter](../apps/client/lib/src/telegram/infrastructure/td_json_telegram_client.dart).
   These edits have analyzer evidence only; they are not E2E verified.
9. The voice-note recorder defaults to a three-minute maximum via
   `TransientTelegramVoiceNoteRecorder._maximumDuration`; confirm this product
   constraint before treating it as final policy: [recorder](../apps/client/lib/src/features/chat/infrastructure/transient_telegram_voice_note_recorder.dart).
10. The canonical `Select Message` action now opens local multi-select mode;
    the toolbar supports copy and cancel. Bulk forward/delete are not wired to
    the existing single-message actions: [canonical requirement](SANOVABASE_CANONICAL_SPEC.md),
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
  searches chats known to the local TDLib client; the current UI delegates to
  this method. It does not imply global/server/contact/message search.
- [addChatToList](https://core.telegram.org/tdlib/docs/classtd_1_1td__api_1_1add_chat_to_list.html),
  [toggleChatIsPinned](https://core.telegram.org/tdlib/docs/classtd_1_1td__api_1_1toggle_chat_is_pinned.html),
  and [toggleChatIsMarkedAsUnread](https://core.telegram.org/tdlib/docs/classtd_1_1td__api_1_1toggle_chat_is_marked_as_unread.html)
  back the newly wired chat-list actions. Telegram remains authoritative for
  operation results and resulting chat state.
- [addMessageReaction](https://core.telegram.org/tdlib/docs/classtd_1_1td__api_1_1add_message_reaction.html)
  and [removeMessageReaction](https://core.telegram.org/tdlib/docs/classtd_1_1td__api_1_1remove_message_reaction.html)
  are available in TDLib and are now mapped by the client for standard and
  custom reaction identifiers. Account permission and real-account behavior
  remain E2E gates.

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

1. **Verify Phase 1 communication parity foundations:** prove complete chat
   discovery/pagination, group sender identity, chat metadata/avatars, recent
   previews/unread/read status, the implemented common text-entity rendering,
   message selection, and permission-aware actions on Windows.
2. **Validate common media:** the local source now has per-file transfer
   progress, download cancellation, background thumbnails, in-app audio/video
   playback, sequential multi-file sending, photo/video album send and receive
   grouping, camera photo capture and video-note recording, and TDLib-authorized
   retry for failed sends. These flows still need authorized-account E2E and
   platform builds. The active upload itself cannot be stopped by the app's
   queue cancel action; cancel stops queued items that have not started.
3. **Complete Telegram-like desktop/mobile UX around those capabilities:** the
   resizable desktop chat-list pane, right-click menu, chat/contact/message
   search, archive/pin/read-state/mute actions, and confirmed history clearing
   now exist in local source; verify them interactively. Custom folders also
   have create/delete, paging, and chat membership actions in source. Remaining
   chat settings, keyboard/native-window behavior, notifications and
   accessibility remain open.
4. **Integrate AI without weakening communication:** translation and voice
   translation should remain optional overlays/workflows; normal messaging must
   work with AI inactive, expired, offline, or unavailable.
5. **Evaluate advanced Telegram surfaces only with explicit prioritization:**
   forum topics, polls, calls, stories, bots/Web Apps, stickers,
   Telegram-native payments and secret chats are not interchangeable with the
   approved Phase 1 acceptance baseline.

Every row labelled implemented in source still needs appropriate unit/widget,
TDLib-adapter, and authorized real-account E2E evidence before being called
verified. Platform readiness is a separate axis from source feature coverage.

### Latest local verification

The current checkpoint supersedes earlier 254-test references in historical
paragraphs; the latest full suite has 260 passing tests.

The profile media loader now selects TDLib photo/video, document, or URL
filters from the active profile tab for subsequent pages; the bounded page and
real-account E2E limitations described above remain unchanged.

On 10 December 2026, the full Flutter suite passed all 260 tests after the
visible-media auto-download and network-change wiring. The focused widget,
composition-root, and media-policy tests also passed. `dart
format --output=none --set-exit-if-changed lib test` and
`flutter analyze --no-pub` reported no issues. The latest hosted secret scan
and Flutter quality workflow remain separate evidence gates; Windows and Apple
native builds and authorized real-account E2E still require their own runs.
`.agents/` and
`skills-lock.json` remain ignored local skill-installation files.

The current search implementation uses TDLib `searchChats` for known chats,
`searchContacts` for contact discovery, and `searchMessages` for text matching
in main and archived chat lists. Message search is bounded to 30 results per
list. Chat actions now include mute/unmute and confirmed `deleteChatHistory`
with `revoke:false`; local visible messages clear after TDLib confirms.
`updateFile` projects byte-based download/upload progress and active downloads
can call TDLib `cancelDownloadFile`. Small photo files and thumbnails download
in the background. Audio/video play inside the app where platform plugins and
codecs support them. A multi-file selection sends 2–10 photos/videos as a
TDLib album; other selections use an in-memory sequential queue, whose cancel
action stops only not-yet-started items. Failed messages expose retry only when
TDLib's sending state says it is retryable. Camera capture offers photos and
video notes; the camera plugin is configured for Android, iOS, and Windows.
These are source implementations covered by the current 260-test local suite;
authorized-account checks and platform builds remain separate gates. There is
no persistent transfer history, no cancellation of the active sent-message
upload, and no support for every camera platform/codec.

The dated 8 December source verification below remains historical. The current
Android checkpoint is separately verified by GitHub Actions run `49118199168`
on commit `79cd181`: all three TDLib ABIs, universal Flutter packaging,
instrumentation APK packaging, and native-library validation passed. The same
CI artifact passed one physical-device Firebase Test Lab instrumentation test
on Pixel 8a/API 34 (`matrix-3sx5f1wmkyvcp`). This is native-loader evidence,
not real-account Telegram E2E or release evidence.

The latest local UI adjustment removes the nested media card, renders photos
inline, presents videos as an in-chat play surface that delegates playback to
the OS, and removes the permanently visible message overflow button (right
click/long-press remain). It also fixes a Flutter `SnackBar` assertion caused
by setting both `width` and `margin`; the Owner's log showed this assertion
masking a TDLib media-send rejection. The current full test suite and analyzer results are recorded in the verification
section below. A new Windows build has not been run for this checkpoint; the exact
TDLib reason for rejecting the Owner's media send is still unknown from the supplied
log.

Saved Messages is implemented locally by recognizing the account's self chat
through TDLib, ensuring the chat with `createPrivateChat`, and pinning a
localized bookmark row in the main chat list. It is covered by local source
checks; real-account E2E remains pending.

### New UX defects reported on 8 December 2026

Local source edits now address these reports across the shared Flutter client:

- A `ready` TDLib connection is no longer presented as a peer's “Connected to
  Telegram” status. Private chats read the peer status through TDLib and apply
  live `updateUserStatus` changes. Telegram privacy restrictions can return
  approximate status or no status; the UI does not infer a more precise value.
- Group/channel header metadata comes from TDLib member counts. If TDLib does
  not provide a count, the subtitle is omitted instead of showing a fabricated
  connection status.
- Group messages display the TDLib sender name and local profile photo when
  available. Telegram mention entities open the referenced peer inside the
  in-app profile flow; profile fields depend on TDLib and Telegram privacy.
- In direct-translation mode, Enter and the send/translate controls translate
  the draft and send only the translated text. The source draft is cleared only
  after a confirmed send or an uncertain send outcome, preventing an accidental
  raw-source duplicate. In review mode, Enter continues to send ordinary text;
  the translation control opens the existing review flow.
- Translation targets are separate from app locale and can be searched in a
  modal. The catalog matches the 92 languages currently documented for Alibaba
  Qwen-MT Flash/Plus. Per-chat settings remain available for private chats,
  groups, supergroups and channels.

The current source is shared Flutter/TDLib code; local test and analyzer
results are recorded below. Windows build and real-account E2E remain
unverified, while the Android native-loader CI/FTL evidence is recorded above.
The Qwen language catalog is based on [Alibaba's Qwen-MT
supported-language list](https://help.aliyun.com/en/model-studio/machine-translation).

### Verification on 8 December 2026

- `flutter test --no-pub`: **230 tests passed**, exit code 0.
- `flutter analyze --no-pub`: exit code 0, **No issues found**.
- All 16 application ARB files parse and contain the same 206 user-facing
  message keys; `flutter gen-l10n` completed without untranslated-message
  warnings.
- Windows build and real-account E2E were not run for this dated source
  checkpoint. Android CI and physical-device native-loader evidence are now
  available separately; neither is platform release verification.

The voice-note tests cover temporary-file lifecycle, permission and encoder
failures, duration limit, disposal/cancel, and the TDLib voice-note request
payload. The notification tests verify deduplication by TDLib notification ID,
queuing before OS permission initialization, generic previews, and applying
TDLib removals. These are local source/build checks; they do not replace a
physical microphone test, authorized Telegram voice-note send/receive E2E,
actual notification permission/delivery testing, Windows toast
packaging/activation, or push/background receipt checks on a running device.
No production account, endpoint, or data was used.

### Verification on 10 December 2026

- `flutter analyze --no-pub`: **No issues found** after adding persisted media
  playback/download preferences and wiring video autoplay into chat media.
- `flutter test --no-pub`: **260 tests passed**, including the preference and
  widget suites after the Media section was moved below subscription status.
- Existing preference JSON remains backward compatible: missing media keys use
  the approved defaults (video autoplay enabled; Wi-Fi and cellular
  auto-download disabled; Wi-Fi limit 10 MB). Auto-download switches and limit
  are persisted policy state. `MediaAutoDownloadPolicy` and the runtime
  coordinator now classify connectivity, gate downloads to visible media, and
  schedule TDLib downloads only when the policy allows them. Video autoplay is
  gated by the same visible set; audio and voice notes remain explicit-click
  only. Reachability,
  storage/codec failures, and real-device behavior remain validation gates; no
  hidden retry loop is used.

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
