# Local Security Audit Report

**Assessment date:** 2026-12-06 (workspace snapshot)
**Repository state:** `main`, commit `6ece43273230d99006a617432922f506f0033dcb`; working tree clean before report creation.
**Scope:** source, configuration, dependency locks, migrations, tests and GitHub Actions workflows. No Docker, production targets, live Telegram accounts or third-party endpoints were exercised. No source/configuration fixes were made.

## Executive summary

**Readiness: SUITABLE FOR FURTHER CONTROLLED SECURITY TESTING WITH LIMITATIONS; NOT PRODUCTION-READY.** The repository has meaningful defenses: device-bound Ed25519 proof-of-possession, replay markers, short-lived challenges, ORM parameterized queries, owner checks for Admin Bot actions, payment state verification interfaces, locked Python and Flutter dependencies, Android backup disabled, and metadata-only logging guidance. Local backend tests passed and the Python lock audit reported no known advisories in its current advisory data.

No confirmed SQL injection, XSS, authentication bypass, IDOR, or committed credential was established in this source-only pass. That is not a clean bill of health: ingress/deployment configuration, real provider behavior, mobile platform secure storage, release packages, and physical-device behavior remain unverified. Findings below distinguish **CONFIRMED** design/deployment gaps from **POTENTIAL / UNVERIFIED** issues that need staging or platform testing.

## Environment and checks performed

- `uv run pytest -q`: **212 passed, 7 skipped**. The skipped cases are PostgreSQL concurrency tests because `SANOVABASE_RUN_POSTGRES_TESTS=1` was not enabled for this run.
- `uv audit`: **43 packages checked, no known vulnerabilities or adverse project statuses** according to the advisory data available at audit time. This does not check Flutter/Dart packages.
- `.env` is excluded by `.gitignore` and is not tracked by Git. Its values were not read or reported.
- Read code in API routes, identity, payment/admin services, database models/migrations, AI adapters, Flutter auth/storage/TDLib code, platform manifests, CI, and dependency locks. No Docker was installed or run, no database was migrated, no external credentials were used, and no source code was changed.
- No dynamic HTTP security scan, fuzzing, production/staging test, OS-level mobile storage inspection, or physical-device test was performed.

## Findings

### Medium — CONFIRMED: public login-attempt capacity can be exhausted by one source

- **Location:** `src/sanovabase/core/config.py:27`; `src/sanovabase/api/auth_routes.py:117-139`; deployment ingress configuration is absent from the repository.
- **Evidence:** the anonymous OIDC attempt endpoint uses one configured global limit (default 60 per minute). This is shared capacity rather than per-source throttling. README explicitly says a public deployment also needs trusted per-source ingress limits.
- **Safe reproduction:** in an isolated local database, issue attempts up to the configured global limit from one client and observe the next request receive 429; do not run this against a public environment.
- **Impact:** one caller can temporarily deny legitimate users new login attempts; distributed callers can also consume the global budget.
- **Recommendation:** enforce per-source rate limits at trusted ingress, retain a global database growth cap, and monitor throttling. Trust forwarded client IP headers only from configured proxy hops.

### Medium — CONFIRMED: voice payload cap still permits substantial per-request memory use

- **Location:** `src/sanovabase/api/voice_body_limit.py:14-52`; `src/sanovabase/api/voice_translation_routes.py:48-62, 103-110`.
- **Evidence:** middleware enforces a 25 MiB endpoint cap and buffers chunks before handing them to FastAPI; the route accepts the audio as `bytes`, then probes and forwards it. This prevents unbounded bodies at the ASGI boundary but does not impose ingress rejection or limit concurrent valid uploads.
- **Safe reproduction:** local middleware tests already exercise over-limit rejection; review a configured staging ingress to verify a body larger than 25 MiB is rejected before reaching the ASGI process. No high-volume test was run.
- **Impact:** multiple concurrent valid uploads can create memory pressure or availability loss; oversized traffic still reaches the application when ingress limits are absent.
- **Recommendation:** configure matching ingress body limits, request/read timeouts and concurrency controls; measure peak memory with a bounded staging load test. Consider streaming/spooled handling if product requirements need larger inputs.

### Medium — CONFIRMED: message and audio content are sent to an external AI provider

- **Location:** `src/sanovabase/ai/providers/alibaba_translation.py:51-70`; `src/sanovabase/ai/providers/alibaba_speech.py:78-115`; `src/sanovabase/api/translation_routes.py:110-121`; `src/sanovabase/api/voice_translation_routes.py:103-123`.
- **Evidence:** text is placed in the provider request; voice bytes are base64 encoded and included in the speech provider request. Repository design says content is transient and not stored by this service, but external provider retention, regional processing and account-level settings cannot be established from code.
- **Safe reproduction:** use a synthetic, non-sensitive phrase/audio in a mocked provider test and inspect the outgoing request shape. Do not submit real private messages during security testing.
- **Impact:** Telegram message/audio content leaves the device and backend boundary and is disclosed to the configured provider; retention or secondary processing may exceed user expectations if provider policy/configuration is not controlled.
- **Recommendation:** document this data flow to users, verify contractual/provider retention and regional settings, minimize payload/context, and perform an authorized staging retention check.

### Medium — POTENTIAL / UNVERIFIED: platform-specific secure storage and transport properties

- **Location:** `apps/client/lib/src/core/security/secure_secret_store.dart:22-30`; `apps/client/android/app/src/main/AndroidManifest.xml:1-30`; `apps/client/ios/Runner/Info.plist`; `apps/client/macos/Runner/Release.entitlements`; Flutter HTTP transport adapters under `apps/client/lib/src/core/` and feature infrastructure.
- **Evidence:** app secrets use `flutter_secure_storage`; Android manifest disables backup. macOS storage explicitly sets `usesDataProtectionKeychain: false`. Repository inspection alone does not establish the plugin's effective encryption/accessibility policy on every supported OS. API base URL validation and certificate behavior at release runtime require platform/package inspection; no live transport was tested.
- **Safe reproduction:** inspect signed release artifacts and effective entitlements on each supported OS; on dedicated test devices, verify secret persistence, access-control behavior and deletion across lock/reboot/unlink. Use a staging endpoint with a test certificate to verify TLS rejection behavior.
- **Impact:** if platform defaults or packaging weaken storage/transport, device keys and session tokens may be exposed to local compromise or network interception. No such exploit was confirmed in this audit.
- **Recommendation:** set and document explicit storage accessibility/security options per platform; confirm TLS-only endpoints and certificate validation in release builds; review iOS/macOS Keychain sharing/entitlements and Android backup/debug settings; test on physical devices.

### Low — CONFIRMED: the health route is a liveness signal, not a readiness/security control

- **Location:** `src/sanovabase/api/app.py:52-73`.
- **Evidence:** `/health` returns `{"status":"ok"}` without checking database, migration state, or configured external dependencies.
- **Safe reproduction:** create the app without an auth runtime and request `/health`; it reports healthy while protected features are unavailable (existing app factory supports this local setup).
- **Impact:** an orchestrator may route traffic to an instance that cannot serve requests or may hide dependency failures; this is an operational availability gap, not an authentication bypass.
- **Recommendation:** keep liveness separate from readiness; implement a minimal readiness check for required local dependencies without exposing configuration or secrets.

### Informational — CONFIRMED: CI secret scanning does not cover dependency advisories

- **Location:** `.github/workflows/security.yml:1-39`; `.github/workflows/backend.yml:1-110`; `apps/client/pubspec.lock`; `uv.lock`.
- **Evidence:** security workflow runs Gitleaks over history/worktree. Backend workflow locks Python dependencies and tests them, but the reviewed workflow does not run an ongoing dependency vulnerability gate. Flutter packages are locked, but no Dart advisory scan was evidenced. Local `uv audit` was clean for Python at this snapshot.
- **Safe reproduction:** inspect workflow steps; run approved advisory checks against lockfiles in CI without modifying dependencies.
- **Impact:** future vulnerable transitive packages may merge without a security gate.
- **Recommendation:** add maintained Python and Dart/Flutter dependency advisory checks, define severity/fix policy, and scan built release artifacts where appropriate.

### Informational — POTENTIAL / UNVERIFIED: older secret exposure cannot be ruled out from current `.env` status

- **Location:** `.env` excluded in `.gitignore`; current Git tracking check says untracked/untracked-by-index.
- **Evidence:** current `.env` is not tracked and its values were intentionally not viewed. A secret scanner workflow exists, but this audit did not independently inspect every historical blob or obtain an authenticated Gitleaks report for the repository history.
- **Safe reproduction:** run the existing secret scan against the complete authorized Git history and review findings locally without printing values.
- **Impact:** if credentials were committed in historical revisions, removing the current file does not revoke those credentials.
- **Recommendation:** retain full-history secret scanning and rotate any confirmed exposed credential; do not place secret values in the report or CI output.

## Areas reviewed with no confirmed vulnerability in this pass

- **Authentication/session:** Telegram OIDC state, exact redirect allowlist, PKCE binding, Ed25519 device challenge, device-bound DPoP proof, access-token expiry, refresh rotation/replay handling, logout and device revocation were reviewed in `auth_routes.py`, `oidc_login.py`, `telegram_oidc_client.py`, `device_proof.py`, `request_proof.py`, and `token_service.py`. No bypass was established. Live issuer/JWKS rotation and device key storage remain unverified.
- **Authorization and cross-user access:** translation cancellation/status bind requests to the authenticated user; subscription and payment history derive user identity from the verified session; payment invoice access is checked against that identity. Admin Bot checks the configured Owner Telegram ID and private chat before command execution. No IDOR was reproduced. Continue maintaining ownership predicates in every new query.
- **SQL injection/XSS:** reviewed application DB access is SQLAlchemy ORM/Core with bound values; API endpoints return JSON rather than rendering user HTML. No raw user-controlled SQL or HTML output sink was identified in the inspected application paths. This is static evidence, not fuzzing.
- **Payments:** chain evidence is compared against invoice expectations, finality and transaction uniqueness; manual activation requires a short-lived, single-use, hashed confirmation token and audit record. Real provider, wallet, RPC, reorg/finality and privileged operational controls were not exercised.
- **Admin Bot:** webhook secret uses constant-time comparison and sender/chat authorization is checked before commands. Manual actions use confirmation tokens and audit; reply retries do not re-execute original actions. The known crash ambiguity around action completion versus receipt persistence remains an operational recovery limitation; legacy ambiguous receipts are not retried automatically.
- **Database:** models and migrations use ownership foreign keys, uniqueness/check constraints and transaction locking for concurrency-sensitive invariants. PostgreSQL-only concurrency tests were skipped in this local run; prior CI exists but does not replace a migration/restore review on the target database.
- **Secrets/logging:** settings mark credentials repr-hidden, logging guidance forbids user content/credentials, and `.env` is ignored/untracked. Repository/history scan result was not independently retrieved in this pass.
- **CI/platform configuration:** Actions permissions are read-only for contents in inspected workflows, dependencies/actions are pinned or lockfile controlled, and Android backup is disabled. Apple CI on the current commit was still an external workflow gate during this audit; physical device validation remains absent.

## Tests and checks still required

- Run PostgreSQL integration/concurrency tests against an isolated disposable test database; this audit skipped seven PostgreSQL tests and did not modify or migrate the configured database.
- Run Flutter `pub outdated`/Dart advisory checks and platform-specific static analysis using the repository-pinned SDKs; this pass did not execute Flutter tests or analyze the Dart dependency graph.
- Run the Gitleaks full-history workflow and inspect its status/findings without exposing matched values.
- Exercise OIDC, Telegram webhook, AI-provider retention, payment finality/reorg, TLS, ingress limits, request throttling, log redaction, backup/restore and migration rollback only in authorized staging with test accounts/credentials.
- Inspect release APK/IPA/macOS/Windows artifacts for effective storage entitlements, cleartext policy, signing, bundled symbols and native library provenance; then run physical-device E2E.

## Limitations

This is a source/configuration and local-test audit, not a penetration test of a deployed service. No Docker environment was available or installed, and no production/staging endpoints, real Telegram identities, payment networks, or third-party credentials were contacted. Dependency advisory results are time-sensitive and reflect the data available during this run. The repository's current workflows and audit documents may not capture settings configured directly in GitHub or the deployment platform.
