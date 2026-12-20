# Crossgram Multi-Account Implementation Plan

## Current baseline

Crossgram currently composes one `TdJsonTelegramClient` per process. Its TDLib
database, files directory, encryption key, backend session, notifications, and
call coordinator are consequently global. The existing unlink flow is also
destructive and must remain distinct from switching accounts.

The current implementation adds a durable account registry, account-isolated
TDLib paths/secrets, runtime switching for registered accounts, and an Add
Account flow that starts a fresh pending TDLib session. The legacy single-account
paths remain unchanged until an account has been authenticated successfully.

## Target design

Each Telegram account has:

- a stable key derived from its TDLib `user_id` (`telegram-<user_id>`);
- isolated TDLib `database` and `files` directories;
- an isolated TDLib encryption key in secure storage;
- account-scoped Crossgram backend credentials and preferences where those
  features are enabled;
- independent notification, call, media, and in-memory chat controllers.

The registry stores metadata and the active account key only. It never stores
API hashes, phone numbers, Telegram sessions, TDLib keys, or backend tokens.

## Delivery phases

1. **Foundation (implemented):** registry, stable account keys, isolated path
   resolver, JSON validation, namespaced secure storage, and tests.
2. **Runtime lifecycle (implemented):** bootstrap accepts `accountKey`, creates
   one composition graph per account, closes subscriptions and native TDLib
   before switching, and starts the selected account from its own directories.
3. **Add Account flow (implemented):** authenticate a new account in a temporary
   `pending-*` isolated runtime, call TDLib `getMe`, register its metadata, then
   make it selectable. The existing account remains intact if authentication is
   cancelled.
4. **Account switcher UI (implemented):** active account row, account list,
   current-account checkmark, and Add Account action.
5. **Account cleanup and migration (next):** promote a pending directory to the
   canonical user-id key after verified authentication, detect the legacy
   single-account directory, and separately support “remove account from this
   device” versus Telegram logout versus Crossgram unlink.
6. **Scoped Crossgram services (next):** namespace translation preferences and
   other account-visible settings. TDLib and backend authentication secrets are
   already scoped; in-memory coordinators are recreated on every switch.
7. **Switcher refinements (next):** unread badges, loading/error states, and
   navigation reset coverage for every platform.

## Safety gates

- Never reuse one account's TDLib directory or encryption key for another.
- Close the old runtime before exposing the new runtime to widgets.
- Ignore stale async results using a session generation token.
- Do not log phone numbers, API credentials, session material, or backend
  tokens.
- Require explicit confirmation for account removal and preserve data until the
  user chooses destructive deletion.
- Add unit tests for path isolation, registry recovery, switch lifecycle,
  cancellation, stale events, and backend-session isolation as migration and
  cleanup are completed.

## Acceptance criteria

- Two accounts can be authenticated on one installation using isolated pending
  sessions; canonical-directory promotion remains a follow-up safety task.
- Switching shows only the selected account's chats, media, unread counts,
  notifications, calls, and backend state.
- Restart restores the last selected account.
- Existing single-account installations remain on their legacy directory until
  non-destructive migration is explicitly verified.
- Android physical-device E2E continues to use the existing arm64 APK and does
  not depend on multi-account test credentials.
