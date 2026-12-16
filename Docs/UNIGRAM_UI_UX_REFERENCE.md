# Unigram UI/UX Reference for Sanovabase

## Purpose

This document records the approved product direction: **Sanovabase should
match Unigram's UI/UX across the application.** Unigram is the target experience,
not a loose inspiration. Sanovabase may provide different product capabilities,
but the visual language and interaction quality should remain consistent with
the Unigram experience wherever those capabilities apply. This review covers
the whole application, not only message translation, and separates observed
Unigram behavior from current Sanovabase implementation and remaining parity
work.

The target is experience parity across desktop and mobile: same recognizable
layout, hierarchy, visual language, feedback, and interaction flow. Layout must
adapt to each platform and screen size, while preserving the same product
experience and task behavior. Different Sanovabase capabilities may change
which actions are available, but should not introduce an unrelated visual
system. This direction does not authorize copying Unigram source code, icons,
illustrations, or other assets.

## Reference snapshot and method

- Repository: <https://github.com/TelegramMessenger/Unigram>
- Branch reviewed: `main`
- Reviewed commit: `23ed655482addaee5de1f3a41618dd75ed09410b`
- Snapshot date: 2026-12-09
- Method: shallow-cloned the repository and inspected XAML, C# view code,
  view-model code, and English resource strings. The user-provided video was
  also used to confirm the visible chat and manual translation sequence.
- Unigram's root `LICENSE` is GNU GPL version 3. This note treats Unigram as a
  UX reference. Do not transplant code or assets without a separate license
  review.

The review describes the checked commit. Unigram can change after this snapshot;
refresh the source snapshot and this document when using it for a later design
or implementation decision.

## Approved implementation contract

This section is the implementation authority for the Unigram UI/UX parity
work. It supersedes wording in this document that describes Unigram as only a
loose reference. The target is to make Sanovabase feel like Unigram in visual
hierarchy, layout, responsiveness, interaction, feedback, and motion. Product
capabilities may differ when Sanovabase or TDLib does not provide the same
operation; an unavailable operation must be hidden or explained in the same
context instead of introducing a different visual pattern.

### Platforms and responsive behavior

- Implement for every platform currently supported by the codebase: Windows,
  macOS, Linux, iOS, and Android. Windows is the first real-device E2E target;
  it is not the only supported platform.
- Keep behavior consistent across platforms while adapting mouse, touch,
  keyboard, shortcut, focus, and gesture input to each platform.
- Follow Unigram's adaptive master/detail behavior. The number of visible
  panels follows the available window width; narrow layouts switch navigation
  state rather than squeezing two unusable panes together.
- The desktop chat-list pane can be resized with the mouse. Persist and restore
  the last width, clamped to usable minimum widths for both panes.
- The same responsive hierarchy, spacing, visual states, and task continuity
  must be preserved across window sizes. The first comparison uses the device
  sizes available in the codebase; support outside those sizes is not claimed
  until tested.

### Chat list, navigation, and search

- Match Unigram's chat-list experience: search entry, archive, Saved Messages,
  folders, previews, unread badges, hover state, selected state, context menu,
  keyboard focus, and back navigation.
- Keep AI and free-trial information out of the Telegram chat-list visual
  surface. Show it in Settings with explicit trial status, remaining quota, and
  availability state.
- Search results are grouped in this order: chats, contacts, then messages.
- Use Telegram remote search when the API supports the requested search. Never
  send message content to an unrelated AI or search service.
- Use local data as fallback only when the needed data is actually indexed
  locally. If a requested filter cannot be fulfilled remotely or locally, show
  that the result is limited or unavailable; do not silently change the meaning
  of the query.
- Support filters for media, links, files, sender, date, and chat type wherever
  the current Telegram/runtime data supports them.

### Messages, actions, and composer

- Match Unigram's message hierarchy: bubble shape, spacing, sender row,
  timestamp, reactions, reply preview, delivery state, selection state, and
  context action placement.
- The message context menu follows Unigram's action order and includes every
  operation supported by the current message and runtime: select, reply, copy,
  translate, edit, forward, pin, delete, mark state, and media actions.
- Support standard reactions and custom/premium reactions only when TDLib/API
  and the current account permit them. Do not show unavailable reaction choices
  as if they worked.
- Keep the AI button visible in the composer, while keeping AI output visually
  separate from Telegram system state.
- The Enter behavior for outgoing translation is user-selectable in Settings.
  When enabled, Enter translates and sends; the original draft is replaced
  only after translation succeeds, and the Telegram payload is the translated
  text.
- The outgoing translation preview shows the translated result. It does not
  create a duplicate Telegram message. The target language is stored per chat.
- Preserve draft, selection, focus, and navigation state when an operation is
  cancelled or fails.

### Media

- The first parity scope includes photos, videos, audio, voice notes, files,
  albums, and video notes.
- Use natural Telegram/Unigram-style media presentation with the media's own
  aspect ratio and controls. Do not wrap every media item in a generic large
  application card.
- Preserve album order, grid presentation, shared caption, and per-item actions.
- Provide inline audio/video playback. Video autoplay is allowed by default
  when the media is available locally or has been loaded under the user's
  playback rules. Audio and voice notes never autoplay without an explicit
  user action.
- Autoplay is controlled in Settings and is restricted to media visible in the
  viewport when enabled.
- Auto-download is a separate Settings control. Its default is disabled on
  Wi-Fi and cellular networks. If Wi-Fi auto-download is enabled, the default
  limit is 10 MB per item. Cellular auto-download remains disabled until the
  user enables it.
- Manual download remains available regardless of the auto-download limit. A
  large manual download may require size confirmation and remains subject to
  storage and platform limits.
- Show transfer progress, cancel, retry, failure, and unavailable states in the
  same message context as the media.

### Profiles, groups, channels, and Saved Messages

- Profiles use a tabbed/sectioned experience modeled on Unigram. Show only tabs
  backed by actual TDLib/runtime data and hide unsupported or empty tabs.
- The first profile parity scope covers every available profile, group, and
  channel section, including identity, presence/status, description, username,
  member information, media, files, links, and pinned content when supported.
- Group/channel messages show sender identity, profile access, clickable
  usernames/entities, and chat metadata when the runtime provides them.
- Saved Messages is a full chat surface, not a special reduced screen. It uses
  the same message, media, reply, forward, search, translate, select, delete,
  pin, and context-menu behavior as ordinary chats while retaining its
  Telegram-specific identity.

### Translation modal and settings

- Manual translation follows this exact flow: context-click a message, choose
  Translate, open one result modal, select the target language inside that
  modal, search the language list, and re-render the result in the same modal.
- Show source text and translated result together in the modal. Leave the
  original Telegram message unchanged and do not send the manual result as a
  new Telegram message.
- Manual target-language selection applies to that request only. It does not
  modify the saved per-chat language preference.
- Keep application locale separate from AI translation language. Preserve the
  current application language scope and localize all newly exposed labels,
  menus, errors, loading states, and empty states within that scope.
- Put AI/trial status, translation preferences, autoplay, auto-download,
  network rules, media type rules, and size limits in Settings. Settings are
  global unless a rule above explicitly says it is per-chat.

### Visual validation and completion criteria

- Validate with manual screenshot comparison between TG-Translator and Unigram.
- Compare light and dark themes, the same window/device size, and equivalent UI
  state. Include normal, hover/selected, loading, empty, error, context-menu,
  modal, media-download, profile, and compact-layout states.
- Review visual hierarchy, typography, spacing, colors, corner radii, icons,
  focus, transitions, feedback, and responsive layout. Platform-specific font
  rendering and animation timing may differ; task behavior and feedback must
  remain equivalent.
- Perform the final check on real devices available for the codebase. A platform
  without a completed real-device check remains unverified, not silently
  declared complete.
- Use existing assets or assets with compatible licenses. Do not copy Unigram
  source code or assets; reproduce the experience in Sanovabase-owned Flutter
  code.

This contract is complete enough to begin implementation. Any future change to
the target experience, media defaults, search privacy, action order, or visual
parity criteria is a product decision and must update this section before code
changes are made.

## What the reference shows

### 1. Application shell and navigation

Unigram's main shell is organized around a navigation/chat-list area and a
detail area. The detail area hosts the selected conversation or another page.
The main page delegates compact versus expanded master/detail presentation to
`MasterDetailView`, rather than treating every window size as the same fixed
two-column screen. Navigation and top-level actions live in the shell; actions
belonging to a specific message or chat live in that context.

Source: [`MainPage.xaml`](https://github.com/TelegramMessenger/Unigram/blob/23ed655482addaee5de1f3a41618dd75ed09410b/Telegram/Views/MainPage.xaml)

**Sanovabase today:** `chat_list_screen.dart` uses a two-pane desktop layout at
900 logical pixels and a list-first layout below that width. The desktop list
pane is resizable, with a 260-pixel minimum list and 400-pixel minimum
conversation pane. On compact widths the list is shown and conversation opening
uses the app's navigation flow.

**Parity stage 1 implemented:** the selected list-pane width is now restored
from the platform application-support directory and saved with a debounced,
best-effort write after resizing. The preference contains no Telegram or
backend data. If persistence is unavailable, the shell safely falls back to
the default width. Avatar rendering also treats missing/empty paths as an
initials or type-icon state, preventing invalid image-error callbacks from
crashing the Flutter tree.

Source: [`chat_list_screen.dart`](../apps/client/lib/src/features/chat/presentation/chat_list_screen.dart)

**Reference lesson:** keep one coherent shell and preserve the user's place
when navigating between a list, a conversation, and a profile. Make the compact
layout a deliberate navigation state; do not merely squeeze the desktop panes.
Treat resize handles and pane boundaries as functional hit targets without
adding visible divider decoration unless the chosen design calls for it.

### 2. Chat list, search, folders, archive, and Saved Messages

Unigram's chat list is a first-class navigation surface. Its main page includes
search, chat folders, archived chats, chat rows with previews and unread state,
and contextual actions on folders and chats. The source also contains explicit
keyboard focus paths for search. These controls stay attached to the list items
they affect instead of being hidden in a remote settings screen.

Relevant source areas:

- [`MainPage.xaml`](https://github.com/TelegramMessenger/Unigram/blob/23ed655482addaee5de1f3a41618dd75ed09410b/Telegram/Views/MainPage.xaml)
- [`MainPage.xaml.cs`](https://github.com/TelegramMessenger/Unigram/blob/23ed655482addaee5de1f3a41618dd75ed09410b/Telegram/Views/MainPage.xaml.cs), especially chat-folder and chat context handlers
- [`ChatListViewModel.cs`](https://github.com/TelegramMessenger/Unigram/blob/23ed655482addaee5de1f3a41618dd75ed09410b/Telegram/ViewModels/ChatListViewModel.cs)

**Sanovabase today:** the local list has chat search, archive navigation,
Saved Messages, chat folders, unread badges, and a right-click chat context
menu. Search results now preserve their TDLib source category and are grouped
as Chats, Contacts, and Messages with localized section labels. The search
scope and result count remain bounded by the adapter's Telegram semantics.
The root chat list now requests the next TDLib page automatically when the
scroll position approaches the end, while retaining an explicit load-more
fallback for keyboard and accessibility users. Search, archive, and folder
views do not silently load unrelated pages.

**Parity stage 2 implemented:** ordinary chat rows now have an explicit
selected/hover surface with a short transition, compact Unigram-like density,
and capability metadata for pinned, muted, and unread state. The pointer
context menu remains attached to the same row and the ListTile ink feedback is
preserved through a local Material surface.

Source: [`chat_list_screen.dart`](../apps/client/lib/src/features/chat/presentation/chat_list_screen.dart)

**Reference lesson:** keep list navigation predictable and visible. Chat row
actions should be discoverable through the same row's context menu, and search
should state its scope accurately. Folder, archive, and Saved Messages should
remain easy to reach without confusing them with ordinary conversations.

### 3. Conversation header and chat content

Unigram's conversation surface groups a conversation header, scrolling message
history, optional banners/panels, and the composer into one chat view. Its view
code adjusts chat-specific controls when the available chat width becomes
compact; for example, `ChatView.OnSizeChanged` switches secondary action buttons
to compact icon-only presentation below 500 pixels. This is a local adjustment
for that control group, not a claim that all Unigram responsive behavior uses a
single 500-pixel breakpoint.

Relevant source areas:

- [`ChatView.xaml`](https://github.com/TelegramMessenger/Unigram/blob/23ed655482addaee5de1f3a41618dd75ed09410b/Telegram/Views/ChatView.xaml)
- [`ChatView.xaml.cs`](https://github.com/TelegramMessenger/Unigram/blob/23ed655482addaee5de1f3a41618dd75ed09410b/Telegram/Views/ChatView.xaml.cs)
- [`DialogViewModel.cs`](https://github.com/TelegramMessenger/Unigram/blob/23ed655482addaee5de1f3a41618dd75ed09410b/Telegram/ViewModels/DialogViewModel.cs)

**Sanovabase today:** `chat_screen.dart` has a chat header with peer name and
presence/member subtitle, reverse-scrolling history, message actions, and a
composer. Incoming group messages can show sender names and avatars when TDLib
provides the data. The client carries TDLib's server message date through the
adapter and local projection, rendering a compact localized timestamp beside
delivery state when available. Conversation days now also receive a compact
localized date divider at the boundary between TDLib message dates. A message
uses a restrained bubble/container with a maximum
width rather than stretching across the whole conversation pane.

Source: [`chat_screen.dart`](../apps/client/lib/src/features/chat/presentation/chat_screen.dart)

**Reference lesson:** give the conversation the visual priority. Keep header
status tied to Telegram presence or chat metadata rather than a hardcoded
connection phrase. Preserve message sender context in groups. Keep media and
text visually part of the message instead of making every attachment look like
a separate application card.

### 4. Message context menus and pointer/touch behavior

Unigram adds actions to the context of the item under the pointer. In the chat
view, a message context flyout includes actions such as select, copy, link,
translate, and media/file-specific actions, subject to message capabilities.
The view also uses the same general action vocabulary for touch and keyboard
interaction; a context action is not restricted to mouse-only UI.

Sources:

- [`ChatView.xaml.cs`](https://github.com/TelegramMessenger/Unigram/blob/23ed655482addaee5de1f3a41618dd75ed09410b/Telegram/Views/ChatView.xaml.cs), message context-menu construction
- [`MessageHelper.cs`](https://github.com/TelegramMessenger/Unigram/blob/23ed655482addaee5de1f3a41618dd75ed09410b/Telegram/Common/MessageHelper.cs), text/entity context actions

**Sanovabase today:** message bubbles respond to secondary-click and long
press; desktop opens a pointer-positioned menu and compact/touch use opens a
bottom sheet. Chat-list rows also have a secondary-click menu.

Source: [`chat_screen.dart`](../apps/client/lib/src/features/chat/presentation/chat_screen.dart)

**Reference lesson:** keep actions attached to the message/chat they affect;
use consistent labels and icons; filter actions by what that message or chat
can actually do; and make the menu reachable through mouse, touch, and keyboard
where the platform supports them. Avoid making a message's primary action
depend on an unrelated global toolbar.

### 5. Manual message translation

This is the sequence confirmed by both the inspected source and the supplied
video:

1. Open a message's context menu and choose **Translate**.
2. Unigram opens `TranslatePopup`, titled **Automatic Translation**.
3. The modal header shows the detected source language and target language. The
   target language is a link inside the same modal.
4. The translation appears in the modal's scrollable content area. The chat
   message itself is not replaced by a second message.
5. Selecting the target-language link opens a searchable `TranslateToPopup`.
   Selecting a language updates the target preference and Unigram reopens the
   translation modal for that language.

Sources:

- [`ChatView.xaml.cs`](https://github.com/TelegramMessenger/Unigram/blob/23ed655482addaee5de1f3a41618dd75ed09410b/Telegram/Views/ChatView.xaml.cs), adds the `Translate` message action
- [`DialogViewModel.Messages.cs`](https://github.com/TelegramMessenger/Unigram/blob/23ed655482addaee5de1f3a41618dd75ed09410b/Telegram/ViewModels/DialogViewModel.Messages.cs), detects source language and opens the translation popup
- [`TranslatePopup.xaml`](https://github.com/TelegramMessenger/Unigram/blob/23ed655482addaee5de1f3a41618dd75ed09410b/Telegram/Views/Popups/TranslatePopup.xaml), source/target header and scrollable result area
- [`TranslatePopup.xaml.cs`](https://github.com/TelegramMessenger/Unigram/blob/23ed655482addaee5de1f3a41618dd75ed09410b/Telegram/Views/Popups/TranslatePopup.xaml.cs), loads translation and handles target-language changes
- [`TranslateToPopup.xaml`](https://github.com/TelegramMessenger/Unigram/blob/23ed655482addaee5de1f3a41618dd75ed09410b/Telegram/Views/Popups/TranslateToPopup.xaml), search field and two-name language rows

**Sanovabase today:** right-click/long-press on a message exposes Translate.
The current local implementation opens a modal with a searchable target
language list, then shows original text and translation in that modal. A manual
preview uses the selected language for that request without changing the
message bubble or saved per-chat language preference. This differs from
Unigram's target-picker behavior, which persists the selected target in its
translation settings.

Sources: [`chat_screen.dart`](../apps/client/lib/src/features/chat/presentation/chat_screen.dart), [`composed_chat_screen.dart`](../apps/client/lib/src/features/chat/presentation/composed_chat_screen.dart), [`incoming_translation_controller.dart`](../apps/client/lib/src/features/translation/application/incoming_translation_controller.dart)

**Implementation contract:** preserve the exact intent confirmed for
Sanovabase: context menu → one translation modal → choose target → result in
that modal. The modal retains source text for comparison and leaves the original
chat message intact. Manual target selection applies to that request only and
does not update the saved per-chat preference.

### 6. Message presentation, media, and grouping

Unigram implements message types with specialized content views (for example,
photo, video, audio, document, poll, and web preview), while they remain within
the conversation's message flow and share message-level context actions. The
source has dedicated message content controls and distinct paths for opening or
downloading media, rather than treating every message as one generic card.

Source areas:

- [`Controls/Messages`](https://github.com/TelegramMessenger/Unigram/tree/23ed655482addaee5de1f3a41618dd75ed09410b/Telegram/Controls/Messages)
- [`Controls/Messages/Content`](https://github.com/TelegramMessenger/Unigram/tree/23ed655482addaee5de1f3a41618dd75ed09410b/Telegram/Controls/Messages/Content)
- [`ChatView.xaml`](https://github.com/TelegramMessenger/Unigram/blob/23ed655482addaee5de1f3a41618dd75ed09410b/Telegram/Views/ChatView.xaml)

**Sanovabase today:** text and media message types are rendered in the same
history list, and media downloads/open actions are present. Photo and fallback
video surfaces now use TDLib's width/height metadata with bounded natural
aspect ratios instead of forcing every item into a square card. Advanced playback,
transfer queue, albums, and capture capabilities are documented as partial or
still awaiting real-device validation in the capability map.

Source: [`SANOVABASE_TELEGRAM_CAPABILITY_GAP_MAP.md`](../docs/SANOVABASE_TELEGRAM_CAPABILITY_GAP_MAP.md)

**Reference lesson:** a media surface should follow the media's natural shape
and behavior. Use preview thumbnails when available, show transfer state where
the user acts, and keep caption, sender, timestamp, and delivery status in the
same message context. The existing gap map remains the authority on functional
media support; this UI reference does not claim that all Unigram media features
exist in Sanovabase.

### 7. Profiles and chat information

Unigram separates profile/detail surfaces by peer type and includes structured
profile sections and tabs (for example media, links, members, and other
available peer content). Group/channel details have their own screens rather
than being represented only by the conversation header.

Relevant source areas:

- [`ProfilePage.xaml`](https://github.com/TelegramMessenger/Unigram/blob/23ed655482addaee5de1f3a41618dd75ed09410b/Telegram/Views/ProfilePage.xaml)
- [`Views/Profile`](https://github.com/TelegramMessenger/Unigram/tree/23ed655482addaee5de1f3a41618dd75ed09410b/Telegram/Views/Profile)
- [`Views/Supergroups`](https://github.com/TelegramMessenger/Unigram/tree/23ed655482addaee5de1f3a41618dd75ed09410b/Telegram/Views/Supergroups)

**Sanovabase today:** `telegram_peer_profile_screen.dart` can show profile
title, peer type, username, phone, description, member count, presence, and
avatar when the TDLib profile port returns them. It is currently a simpler
single-page profile; it does not yet provide the broad media/member/link
sections visible in Unigram. The available profile data is presented as a
hero header plus a compact detail surface, while the visible profile title,
load error, username, bio, description, and peer-type labels are
resource-driven across the supported locale catalog. Profile content remains
limited to fields returned by TDLib, including a localized last-seen time/date
when TDLib provides an offline timestamp.

Source: [`telegram_peer_profile_screen.dart`](../apps/client/lib/src/features/chat/presentation/telegram_peer_profile_screen.dart)

**Reference lesson:** use one profile entry point from the chat header, make
peer type and current presence clear, and organize available details into
scannable sections. Only show sections for data and operations that TDLib and
Sanovabase actually support.

### 8. Composer and keyboard support

Unigram's chat view has a dedicated composer area and message editor rather
than placing send controls far from the chat flow. Its code and resource set
include keyboard shortcuts, search focus, message selection, and context-menu
paths in addition to pointer input. The source supports a considerably broader
Telegram messaging feature set than Sanovabase's current composer, so these are
interaction references, not a claim of parity.

Sources: [`ChatView.xaml`](https://github.com/TelegramMessenger/Unigram/blob/23ed655482addaee5de1f3a41618dd75ed09410b/Telegram/Views/ChatView.xaml), [`MainPage.xaml.cs`](https://github.com/TelegramMessenger/Unigram/blob/23ed655482addaee5de1f3a41618dd75ed09410b/Telegram/Views/MainPage.xaml.cs)

**Sanovabase today:** composer actions are colocated with the input for text,
attachments, voice, and translation. Enter/send behavior for direct translation
was already implemented separately from manual incoming translation.

Source: [`chat_screen.dart`](../apps/client/lib/src/features/chat/presentation/chat_screen.dart)

**Reference lesson:** keep frequent actions near the input, preserve the draft
when an operation is cancelled or fails, provide clear progress and retry
feedback, and make keyboard behavior intentional. Do not merge “translate this
incoming message” with “translate my draft and send it”; they are different
tasks.

### 9. Settings and visual consistency

Unigram uses shared resource dictionaries and reusable controls across its
XAML views, while individual pages expose contextual settings. Its language
settings include distinct interface-language and message-translation controls;
the strings explicitly explain that Translate appears from a text-message
right-click. This supports keeping application locale separate from AI
translation target language.

Sources:

- [`SettingsPage.xaml`](https://github.com/TelegramMessenger/Unigram/blob/23ed655482addaee5de1f3a41618dd75ed09410b/Telegram/Views/SettingsPage.xaml)
- [`SettingsLanguagePage.xaml`](https://github.com/TelegramMessenger/Unigram/blob/23ed655482addaee5de1f3a41618dd75ed09410b/Telegram/Views/Settings/SettingsLanguagePage.xaml)
- [`Strings/en/Resources.xml`](https://github.com/TelegramMessenger/Unigram/blob/23ed655482addaee5de1f3a41618dd75ed09410b/Telegram/Strings/en/Resources.xml), `TranslateMessagesInfo1`

**Sanovabase today:** app locale and translation target are separate settings;
target-language selection is searchable. Profile UI and other scattered labels
still need localization review.

Source: [`preferences_screen.dart`](../apps/client/lib/src/features/translation/presentation/preferences_screen.dart)

**Reference lesson:** share the same visual and interaction rules across chat,
profiles, lists, and settings. Translate labels, peer details, and error states
consistently; a localized shell with English-only profile actions is not a
finished localization pass.

## Sanovabase parity map

| UI area | Unigram target experience | Sanovabase state from local source | Parity work remaining |
|---|---|---|---|
| App shell and navigation | Master/detail with compact and expanded states | Responsive split starts at 900 px; compact layout uses list-first navigation | Validate compact navigation and pane continuity on Windows, Android, and iOS |
| Chat list | Search, folders, archive, previews, unread state, contextual row actions | Search, folders, archive, Saved Messages, unread indicators, right-click row actions | Define row density, spacing, hover/selected state, and small-width behaviour |
| Conversation header | Peer identity, presence, contextual actions | Peer title and TDLib-derived subtitle/actions | Align presence and group/channel metadata hierarchy |
| Message actions | Item-context menu with capability-aware operations | Secondary-click/long-press menu; platform-specific presentation | Review action order and ensure parity between pointer and touch |
| Manual translation | Context menu, target language in translation modal, result in modal | Searchable language modal and result preview are locally implemented | Match modal hierarchy and states; request-only target selection is fixed |
| Profiles | Structured peer details and content sections | Basic profile fields in one screen | Decide which sections to build next from available TDLib data |
| Media | Specialized message content within normal message flow | Basic media messages/actions; advanced transfer/playback/capture coverage remains partial | Continue against the media gap map, with layout and states reviewed per media kind |
| Composer | Actions integrated into chat input, keyboard support | Text/media/voice/translation actions colocated | Review compact composer layout and keyboard behavior on each platform |
| Localization | Shared resource-driven strings | Most app strings are localized; profile labels need review | Audit every visible label, empty state, menu, and error message |

The final column records implementation work needed to reach the approved
Unigram experience. It is a parity inventory, not a set of pixel measurements;
visual values and exact layouts should be measured against the pinned reference
screens/source before each area is implemented.

## Guardrails for reaching parity

1. Treat Unigram's visual system and task flows as the target for every
   corresponding Sanovabase surface: shell, chat list, chat, message actions,
   media, profile, composer, settings, and feedback states.
2. Recreate the experience in Flutter for Windows, Android, iOS, and other
   supported targets. Do not port Unigram's Windows-specific XAML layout; make
   responsive adaptations while retaining its visual hierarchy and interaction
   model.
3. Let actual Sanovabase capabilities determine which actions are available.
   Where an action exists, its placement, presentation, and feedback should
   follow the same Unigram experience.
4. Keep Telegram transport capabilities and AI capabilities distinct in the
   product logic, without giving them unrelated visual systems. AI previews
   must not silently duplicate, replace, or send Telegram messages.
5. Unigram is an implementation reference, not proof that every Telegram
   feature is available through TDLib or already implemented by Sanovabase.
6. Recreate the UX in Sanovabase-owned Flutter code and assets. Unigram's root
   license is GPL-3.0; copying its source or assets requires separate license
   review.

## Local Sanovabase files reviewed

- `apps/client/lib/src/features/chat/presentation/chat_list_screen.dart`
- `apps/client/lib/src/features/chat/presentation/chat_screen.dart`
- `apps/client/lib/src/features/chat/presentation/composed_chat_screen.dart`
- `apps/client/lib/src/features/chat/presentation/telegram_peer_profile_screen.dart`
- `apps/client/lib/src/features/translation/presentation/preferences_screen.dart`
- `apps/client/lib/src/features/translation/domain/translation_language_catalog.dart`
- `apps/client/lib/src/features/translation/application/incoming_translation_controller.dart`
- `docs/SANOVABASE_TELEGRAM_CAPABILITY_GAP_MAP.md`


---

## Source-level audit addendum (2026-12-16)

The following addendum is based on a fresh shallow checkout of Unigram `develop` at commit `699678c66187fa118fe3cf1f71fa62e4cb9a37ac`, not on screenshots or inferred colors. This addendum supersedes the older snapshot only for the source claims listed below.

### Source map

| Area | Unigram source | Crossgram requirement |
|---|---|---|
| Chat shell | `Telegram/Views/ChatView.xaml` | Two-column responsive shell, floating 8px header margin, 24px header card radius, chat content and bottom composer layering |
| Main navigation | `Telegram/Views/MainPage.xaml` | NavigationView/folder layout, selected/pressed/hover states, item transitions, translucent page subheaders |
| Message layout | `Telegram/Controls/Messages/MessageBubble.xaml` | Independent header/content/media/reactions/reply/footer regions and explicit visual states |
| Message geometry | `Telegram/Controls/Messages/MessageBubblePanel.cs`, `Telegram/Controls/Media/MessageBubbleBrush.cs` | Panel layout plus asymmetric incoming/outgoing corner combinations and composition-rendered tails; not a generic rounded Flutter Container |
| Bubble rendering | `Telegram/Controls/Media/MessageBubbleBrush.cs` | Theme-derived incoming/outgoing brushes and composition-rendered tail |
| Chat background | `Telegram/Controls/Chats/ChatBackgroundControl.cs`, `ChatBackgroundPresenter.cs`, `Telegram/Controls/Media/ChatBackgroundBrush.cs` | Solid/gradient/freeform/pattern/wallpaper backgrounds, dimming, tiling, effects, and animated replacement |
| Composer | `Telegram/Views/ChatView.xaml`, `Telegram/Controls/Chats/ComposerController.cs`, `ChatSendButton.cs` | Rounded field, attachment/emoji/send/record states, reply/edit/translation bars, send-button state machine |
| Composer transition | `Telegram/Controls/Chats/ComposerRewriteTransition.cs` | Composition snapshot, sweep, fade, dust layers, easing and power-saving fallback |
| Voice message | `Telegram/Controls/Messages/Content/VoiceNoteContent.xaml` | Circular play/download control, progress waveform, duration, and compact recognition/action affordance |
| Scheduled messages | `Telegram/Views/ChatView.xaml`, `Telegram/Views/ChatView.xaml.cs`, `Telegram/Controls/Chats/ComposerController.cs`, `Telegram/ViewModels/DialogScheduledViewModel.cs` | Same ChatView shell/history/composer in `DialogType.ScheduledMessages`; scheduled access is a contextual composer/header state, not a detached bottom sheet |
| Location picker | `Telegram/Views/Popups/SendLocationPopup.xaml(.cs)`, `Telegram/Services/LocationService.cs`, `Telegram/ViewModels/SendLocationViewModel.cs` | Request OS geolocation, expose measured accuracy, render a map preview, allow interactive map selection, then send the selected/current coordinate |
| History | `Telegram/Controls/Chats/ChatHistoryView.cs` | Anchored scrolling, animated/non-animated reveal, highlighting, virtualization and scroll property set |
| Theme tokens | `Telegram/Themes/CommonStyles.xaml`, `Messages.xaml`, `Telegram/Common/Theme.cs` | Theme resources instead of hardcoded light colors, including message foreground/background, subtle foreground, elevation, accent, toolbar height, max width and corner tokens |

### Concrete findings

- `ChatView.xaml` defines a separate header card with `Margin="8,8,8,0"`, `CornerRadius="24"`, and `NavigationViewTopPaneHeight`; it is not a full-width flat AppBar.
- The header uses a 36px profile image inside a 48px interaction target. The back button has a 20px corner radius and a 0.8 scale transform.
- The action/notice area is a separate rounded card with `CardCornerRadius="16"` and horizontal margin `8`; it hosts pinned messages, join requests, calls, translation, and account info.
- The history is bottom aligned and virtualized; list item transitions are explicitly controlled rather than delegated to platform defaults.
- `MessageBubble.xaml` uses a grid with independent header, media, reactions, reply/thread, and footer slots. Text uses `Margin="10,0,10,6"`, while the message panel uses `MinHeight="30"` and a `MessageMaxWidth` token.
- `MessageBubblePanel` arranges the message bubble content and its slots, while `MessageBubbleBrush` renders the masked tail shape and resolves the theme-derived fill. A universal `primaryContainer`/`surface` pair is not source parity.
- `ChatBackgroundControl` resolves light/dark background and chat theme. `ChatBackgroundPresenter` and `ChatBackgroundBrush` handle fill, gradient, freeform gradient, pattern, wallpaper image, dimming, tiling, composition effects, and fades.
- `ChatSendButton` models text composition, read-only, voice recording, translation recording, countdown/expiry, and send availability as separate states.
- `ComposerRewriteTransition` uses a composition snapshot, accent sweep, fade, dust layers, easing, and a power-saving fallback; it is more than a simple opacity animation.
- `VoiceNoteContent.xaml` uses a dedicated compact voice layout with a circular 30px-class action control, a 20px progress/waveform track, duration text, and a separate recognition/action control. A generic file row with a microphone icon and “Download media” text is not equivalent.
- Unigram exposes the scheduled-message button from the existing composer only when the chat has scheduled messages. `ChatView.xaml.cs` toggles that button from `chat.HasScheduledMessages`, and `ViewModel.ShowScheduled` switches the same chat view to `DialogType.ScheduledMessages`. `ComposerController.Send` then routes normal send to scheduling while in that mode. It does not open an unrelated modal/bottom-sheet visual system.
- Unigram's location flow is a real capability, not a latitude/longitude form: `LocationService.GetPositionAsync` requests `Windows.Devices.Geolocation.Geolocator` access and returns latitude, longitude, and `Coordinate.Accuracy`. `SendLocationPopup` starts that lookup when opened, displays the measured accuracy, renders a static map preview, and upgrades it to an interactive Mapbox picker when the map action is used. The selected pin and current device location are separate choices; both become TDLib `InputMessageLocation` content. Crossgram must not claim a fixed accuracy or send `0,0` when permission or the location service is unavailable.
- `MainPage.xaml` and the active `ChatView.xaml` list styles use WinUI `VisualStateManager` plus `AddDeleteThemeTransition`, `ContentThemeTransition`, `ReorderThemeTransition`, and `RepositionThemeTransition`; `EntranceThemeTransition` appears in some active styles but is also explicitly disabled/commented in other WinUI 3 paths, so Crossgram must make that choice state-specific rather than assume it globally.

### Implementation order for Crossgram

1. Replace `_TelegramWallpaperPainter` with a background model/renderer supporting solid, gradient, freeform gradient, tiled pattern, and image wallpaper, with theme dimming and animated replacement.
2. Replace the generic message `BoxDecoration` with a bubble renderer supporting incoming/outgoing geometry, tails, media overlay, service state, selection state, and theme-token colors.
3. Split `ChatScreen` into shell, header card, notice/action card, history virtualization, message bubble, and composer layers mapped to the Unigram components above.
4. Centralize visual tokens in Crossgram theme resources; remove hardcoded light colors from the final parity path.
5. Add transition tests for composer text/voice/send, reply/edit/translation bars, message insert/remove/reorder, selection, header state, and background replacement.
6. Verify source-derived geometry first, then runtime captures for each state. A screenshot is a runtime check, not the specification.

### Current mismatch

`apps/client/lib/src/features/chat/presentation/chat_screen.dart` still composes the history and composer entry points, but the header card, background, visual tokens, and message bubble surface have now been extracted into `telegram_chat_header_card.dart`, `telegram_chat_background.dart`, `telegram_chat_visual_tokens.dart`, and `telegram_message_bubble_surface.dart`. The background accepts injectable theme/wallpaper state and animates replacement; the default remains a Crossgram fallback until TDLib/user-selected wallpaper state is connected. The composer send/mic state now has an explicit transition, while the remaining history virtualization and advanced composer transitions must still follow this source map.

### Upstream

- https://github.com/TelegramMessenger/Unigram
- https://github.com/TelegramMessenger/Unigram/blob/develop/Telegram/Views/ChatView.xaml
- https://github.com/TelegramMessenger/Unigram/blob/develop/Telegram/Controls/Messages/MessageBubble.xaml
- https://github.com/TelegramMessenger/Unigram/blob/develop/Telegram/Controls/Chats/ChatBackgroundControl.cs
- https://github.com/TelegramMessenger/Unigram/blob/develop/Telegram/Controls/Media/ChatBackgroundBrush.cs
- https://github.com/TelegramMessenger/Unigram/blob/develop/Telegram/Controls/Chats/ComposerRewriteTransition.cs
- https://github.com/TelegramMessenger/Unigram/blob/develop/Telegram/Controls/Chats/ChatHistoryView.cs
- https://github.com/TelegramMessenger/Unigram/blob/develop/Telegram/Views/Popups/SendLocationPopup.xaml.cs
- https://github.com/TelegramMessenger/Unigram/blob/develop/Telegram/Services/LocationService.cs
