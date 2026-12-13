# Telegram-native Features: TDLib Contract Audit

Audit date: 2026-12-13  
Repository branch: `codex/telegram-native-features`  
TDLib source: `d18edaa2992e9caf2968d44b5fb8bec52ebd1e66`  
Schema: `.tools/tdlib-src/td/generate/scheme/td_api.tl`

This is a contract and readiness audit. It does not enable a feature, change
`use_secret_chats`, add a payment provider, or introduce a story/media upload
implementation.

## Evidence and platform coverage

The pinned TDLib schema contains the constructors and methods below. The same
TDLib commit is selected by the Windows, Android, and Apple workflows:

- `.github/workflows/flutter-windows.yml:39,53-58`
- `.github/workflows/tdlib-android.yml:40,61-67`
- `.github/workflows/flutter-apple.yml:37,49-54`
- local source checkout: `.tools/tdlib-src`, verified at the commit above

Therefore the contracts are available to the source build for Windows x64,
Android ABIs, iOS, and macOS. This proves schema/source availability, not that
the Flutter client currently maps or renders these features on every platform.
No additional media engine or native binary is required for the three areas in
this audit; their Telegram transport is TDLib JSON. Stories still require
platform media capture/upload support, while payments and secret chats require
security and policy controls in the client.

## 1. Stories

### TDLib contract found

Relevant schema entries:

- `getStory`, `getChatActiveStories`, `loadActiveStories`
- `getChatPostedToChatPageStories`, `getChatArchivedStories`
- `openStory`, `closeStory`, `setStoryReaction`
- `getStoryAvailableReactions`
- `postStory`, `editStory`, `deleteStory`, `setStoryPrivacySettings`
- `updateStory`, `updateStoryDeleted`, `updateStoryPostSucceeded`,
  `updateStoryPostFailed`
- models `story`, `stories`, `storyInfo`, `chatActiveStories`,
  `StoryPrivacySettings`, and `InputStoryContent`

The exact definitions are in `.tools/tdlib-src/td/generate/scheme/td_api.tl`
around lines 7640-7782, 12190-12234, and 15445-15600.

### Current client state

- No story domain model or application port exists.
- `TdJsonTelegramClient` has no story request mapping.
- The update mapper has no `updateStory*` projection.
- Chat history intentionally has no story projection, which is correct for the
  planned architecture.
- No viewer, media preload, progress, privacy editor, or capture/upload flow
  exists.

### Safe implementation boundary

The safe first milestone is view-only: load active stories, call `openStory`
on entry, `closeStory` on exit, and show TDLib-owned media with explicit
download/error states. Posting must remain disabled until the owner chooses
privacy defaults, supported media types, expiration, protected-content policy,
and background upload behavior.

## 2. Telegram-native payments and Stars

### TDLib contract found

Relevant schema entries:

- message constructors: `messageInvoice`, `messagePaymentSuccessful`,
  `messagePaymentSuccessfulBot`, `messagePaymentRefunded`
- checkout: `getPaymentForm`, `validateOrderInfo`, `sendPaymentForm`,
  `getPaymentReceipt`
- invoice inputs: `inputInvoiceMessage`, `inputInvoiceName`,
  `inputInvoiceTelegram`, `inputMessageInvoice`
- form types: `paymentFormTypeRegular`, `paymentFormTypeStars`,
  `paymentFormTypeStarSubscription`
- Stars: `getStarPaymentOptions`, `getStarTransactions`,
  `getStarSubscriptions`, `editStarSubscription`, `reuseStarSubscription`
- updates/content needed for final state: payment-success and refund message
  content, plus the relevant TDLib chat/message updates

The exact definitions are in `.tools/tdlib-src/td/generate/scheme/td_api.tl`
around lines 5497-5645, 6170-6390, 17150-17180, and 18306-18348.

### Current client state

- Existing payment code is Sanovabase backend billing only:
  `apps/client/lib/src/features/payment/`.
- No Telegram invoice model, payment port, checkout state machine, or
  `messageInvoice` mapping exists.
- No Stars balance/transaction/subscription mapping exists.
- No provider WebView/card-token flow exists, and none should be invented.
- The existing `sendMessage` defaults include `paid_message_star_count: 0`,
  but that is not Telegram-native invoice checkout and must not be treated as
  payment support.

### Safe implementation boundary

The first safe scope should be receiving and paying an invoice already present
in a Telegram chat, with TDLib as the sole payment coordinator. The client must
display the payment form, terms, total, currency/Stars type, optional shipping
requirements, and authoritative result. Card data must never enter Dart state,
logs, backend APIs, analytics, or crash reports. For Stars, TDLib explicitly
requires `credentials: null` in `sendPaymentForm`; the form type determines the
Star amount.

## 3. Secret chats

### TDLib contract found

Relevant schema entries:

- `secretChatStatePending`, `secretChatStateReady`,
  `secretChatStateClosed`
- `secretChat` with `key_hash`, `layer`, `is_outbound`, and state
- `createNewSecretChat`, `createSecretChat`, `closeSecretChat`
- `updateSecretChat`
- `inputMessageReplyToMessage` and `sendMessage` remain the transport surface;
  TDLib decides which message content is valid for a secret chat

The exact definitions are in `.tools/tdlib-src/td/generate/scheme/td_api.tl`
around lines 3576-3599, 12047-12049, 13798, 15009-15022, and 17131-17132.

### Current client state

- `TdJsonTelegramClient._setTdlibParameters()` explicitly sends
  `'use_secret_chats': false` at line 2488.
- No secret-chat domain model, state projection, key-fingerprint UI, or
  create/accept/close port exists.
- The current translation controllers operate on ordinary message projections;
  enabling secret chats without an isolation gate could expose plaintext to the
  translation path or backend.
- The existing local TDLib database encryption key protects local storage, but
  it is not by itself proof that secret-chat lifecycle, device recovery, key
  comparison, or logging isolation is safe.

### Safe implementation boundary

Secret chats must remain disabled until the owner approves an explicit security
design. Enabling one boolean is insufficient. The implementation needs a
separate secret-chat classification, a hard block on AI translation/backend
logging, key-fingerprint comparison UI, lifecycle handling for pending/ready/
closed states, TTL/self-destruct policy, session deletion tests, and two-device
real Telegram testing.

## Decisions required before implementation

Please provide one choice for each item. I will not infer these choices.

### A. Stories

1. Initial scope:
   - `A1` view-only first (active stories, open/close/read, reactions), or
   - `A2` view plus posting in the first milestone.
2. If posting is approved, default privacy:
   - `A3` contacts, `A4` everyone, or `A5` close friends only.
3. First upload targets:
   - `A6` existing photo/video files only, or
   - `A7` camera capture plus files.

### B. Telegram-native payments and Stars

4. Initial payment scope:
   - `B1` pay invoices received from Telegram bots, including Stars;
   - `B2` also create/send bot invoices (requires bot identity and provider
     credentials); or
   - `B3` Stars balance/transactions/subscriptions UI as a separate milestone.
5. Provider policy:
   - `B4` Stars-only first, with no card/provider WebView; or
   - `B5` regular provider invoices too, using only TDLib/provider-hosted flow.
6. Confirm that Telegram payment data must remain entirely outside the
   Sanovabase backend and AI/translation pipeline: `YES` or `NO`.

### C. Secret chats

7. Enable secret chats in this application: `YES` or `NO`.
8. If `YES`, confirm all of these security requirements:
   - no translation, AI, analytics, crash-log, notification-preview, or backend
     forwarding of secret-chat plaintext;
   - key fingerprint must be shown and user-confirmed before treating the chat
     as trusted;
   - secret-chat data is deleted by the existing account-unlink flow and is
     never copied into cloud-chat caches;
   - E2E requires two real Telegram accounts/devices before release.
   Reply `C1 YES` only if all four are approved.
9. Secret-chat media and self-destruct policy:
   - `C2` text only initially, or
   - `C3` text plus TDLib-supported media with explicit TTL handling.

Until these answers are received, the implementation status remains:

- Stories: contract available, client integration not started.
- Telegram-native payments/Stars: contract available, client integration not
  started; existing billing is unrelated.
- Secret chats: contract available but explicitly disabled and blocked by
  security approval.

## Owner decisions recorded

The owner approved the following scope on 2026-12-13:

- Stories: view and posting (`A2`), default privacy everyone (`A4`), camera and
  file upload (`A7`).
- Payments: Stars balance/transactions/subscriptions (`B3`), regular provider
  invoice flow (`B5`), and bot-side invoice creation/sending (`B2`); Telegram
  payment data must remain outside Sanovabase (`B-YES`).
- Secret chats: enabled in principle (`C-YES`), with all four plaintext/key
  isolation requirements confirmed; owner will perform the two-account E2E.
  Secret media is included with explicit TTL/self-destruct handling (`C3`).

Implementation is proceeding behind capability and security gates. The current
code checkpoints now include:

- Stories TDLib request/update models, open/close/read, emoji reaction, and
  local-photo posting with privacy, expiry, and protected-content fields.
- Telegram invoice sending, payment-form mapping, and Stars purchase-option
  mapping. Provider checkout UI and card/provider credential handoff are still
  deliberately not implemented.
- Secret-chat identity propagation, create/accept/close, and chat TTL request
  contracts. `use_secret_chats` remains disabled by default until fingerprint,
  media self-destruct, UI isolation, and full lifecycle tests are complete.
