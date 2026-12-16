# Crossgram / Unigram parity audit

Baseline: branch `repair-ui/ux-crossgram`, 16 December 2026.

Unigram is the visual and interaction reference for Telegram-native features:
[TelegramMessenger/Unigram](https://github.com/TelegramMessenger/Unigram).
Crossgram-only features remain separate and are not used to redefine Telegram
surfaces.

## Telegram-native features found in Crossgram

| Area | Current Crossgram status | Priority |
|---|---|---|
| Main/archive chat list, folders, search and chat selection | Implemented in source; list rows, search pills, hover and selected surfaces use theme colors and rounded desktop spacing. | P1 visual/runtime verification |
| Private, basic-group, supergroup and channel chats | Type-specific send capabilities, typing behavior, sender identity and header metadata are mapped. | P1 runtime verification |
| Text, reply, edit, delete, forward, copy and selection | Implemented through TDLib ports and message actions; selection toolbar now supports confirmed bulk delete and multi-message forward with destination capability checks. | P1 runtime verification |
| Drafts | Implemented through `getChat`/`setChatDraftMessage`; topic drafts use `messageTopicForum`. | P1 runtime verification |
| Scheduled and alternate text sends | Composer long-press opens the Unigram-style send flyout with silent send, date scheduling via `messageSchedulingStateSendAtDate`, and private-chat-only `messageSchedulingStateSendWhenOnline`; topic-aware sends retain a 367-day guard. Chat header exposes scheduled-message list backed by `getChatScheduledMessages`, with confirmed cancellation via `deleteMessages`. | P1 runtime verification |
| Photos, videos, albums, files, audio, voice notes and stickers | Receive/send paths, progress, cancellation, previews and sticker/custom-emoji fallback exist. | P1 platform verification |
| Contacts, locations and live locations | TDLib mapping, composer cards, Windows geolocation permission/accuracy, interactive map preview and topic-aware send paths exist. | P1 runtime verification |
| Polls and checklists | TDLib mapping, poll voting and composer entry exist; checklist content has a readable fallback. | P1 visual/runtime verification |
| Reactions, inline keyboards and Telegram Web Apps | Ports, rendering and action paths exist. | P1 runtime verification |
| Invoices and paid media | TDLib mapping and payment/provider surfaces exist; provider URLs are HTTPS-validated. | P1 payment/runtime verification |
| Modern gifts, giveaways, payments and suggested posts | Native TDLib content types remain visible as Telegram-owned message content instead of unsupported placeholders. | P1 visual/runtime verification |
| Telegram service events | Forum-topic toggles, checklist task events, boosts, paid-message changes, protected-content changes and member/system events render as centered service bubbles. | P1 visual/runtime verification |
| Forum topics | Topic list/history, main-pane topic mode, topic-aware replies, drafts and sends exist. | P1 visual/runtime verification |
| Calls, notifications and presence | Source paths exist with platform/account dependencies. | P1 platform/E2E verification |
| Telegram settings and devices | Telegram settings now load active TDLib sessions, identify the current session, and terminate other sessions with confirmation. | P1 runtime verification |

## Crossgram-specific features

These are intentionally kept separate from Telegram-native layout decisions:

- AI translation and direct-send preferences.
- Voice translation workflow and backend subscription/payment surfaces.
- Device enrollment, backend sessions and account unlinking.
- Crossgram support/settings surfaces.

## Visual rules now enforced

- Desktop chat header follows the Unigram card pattern: 8 px outer margin,
  48 px toolbar, and 24 px corner radius.
- Search and composer fields use the Unigram-style 24 px pill radius and the
  theme surface colors rather than hardcoded green/white surfaces.
- Chat-list selection/hover backgrounds remain visible through the Material
  child; selected rows use a 12 px rounded surface.
- Message service bubbles are centered, capped at 480 px, and use compact
  12 px rounded spacing consistent with Unigram's service-message surface.
- Private, group and channel behavior remains conditional; channel chats do
  not receive private-chat typing/composer behavior.
- Outgoing group messages omit incoming-only sender names, role badges, and
  avatars; those identity regions are rendered only for incoming group
  messages.
- Undownloaded photo/video media uses a blurred thumbnail, centered circular
  download action, and media-sized geometry; downloaded media keeps its normal
  renderer.

## Remaining evidence gates

The source and focused TDLib/widget tests are not a pixel-level runtime proof.
The Windows executable now builds and launches with the verified TDLib, calls
native DLL, and VC runtime directories. The remaining evidence gate is to
capture and compare equal-size Unigram/Crossgram screenshots for light/dark
themes and private, group, channel and forum-topic states. A credentialed
Windows run reached the Telegram chat list, but exposed a runtime exception in
the normal (non-topic) conversation path: a conditional list projection was
being sorted after resolving to an immutable `const []`. That defect is fixed
by `forum_topic_message_projection.dart`; its regression tests, targeted
analyzer run, and Windows Debug build now pass. A fresh credentialed run is
still required to prove the corrected conversation surface and complete the
pixel comparison. Flutter's `screenshot` command itself still reports that
Windows screenshots are unsupported.
