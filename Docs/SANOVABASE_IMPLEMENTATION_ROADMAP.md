# Sanovabase Implementation Roadmap

Updated: 6 December 2026
Product source: [Canonical specification](SANOVABASE_CANONICAL_SPEC.md)

This is a forward-looking implementation plan, not a live CI dashboard. For current code and workflow evidence, use the [development implementation audit](DEVELOPMENT_IMPLEMENTATION_AUDIT_2026-12-06.md) and [CI handoff](CODEX_HANDOFF.md). Older dated progress reports are historical snapshots.

## Current implementation baseline

- The Python backend has FastAPI routes, PostgreSQL migrations, identity/device-binding foundations, quota and subscription logic, provider-neutral AI boundaries, payment state machines, maintenance workers, and Owner-only Admin Bot operations.
- The Flutter client has a composed runtime, secure storage, authentication and translation flows, local chat state, voice-to-text orchestration, and a concrete TDLib adapter over Dart FFI.
- The latest visible CI run per workflow on `main` is successful as of 6 December 2026; the results cover different commits. Only Secret Scan ran on current remote `main` (`56652b1`) because other workflows are path-scoped. Run IDs and SHAs are recorded in the [CI handoff](CODEX_HANDOFF.md).
- The Apple integration workflow has a successful run on `6ece432`; it supersedes the older timed-out/cancelled attempt. This CI result is not a physical Apple-device E2E result.
- Local Windows TDLib startup/login still requires a developer run with the Windows TDLib artifact and Telegram API ID/hash. A TDLib startup fix is currently local and has not yet received GitHub CI coverage.
- Backend deployment health, platform CI, real-device E2E, payment-provider configuration, and signing/release validation are separate readiness gates. The current evidence and distinctions are in the [development audit](DEVELOPMENT_IMPLEMENTATION_AUDIT_2026-12-06.md).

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
