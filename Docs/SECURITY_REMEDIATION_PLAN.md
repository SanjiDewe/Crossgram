# Security Remediation Plan

**Based on:** `SECURITY_AUDIT_REPORT.md`, repository snapshot `main` at `6ece43273230d99006a617432922f506f0033dcb`.
**Purpose:** prioritize validation and remediation. This plan does not claim the system is secure, and no application code was changed to produce it.

## Priority 0 — close exposure and availability controls before public deployment

### 1. Add per-source login abuse controls

- **Reason:** current configured login attempt ceiling is global. One caller can consume the shared issuance allowance.
- **Technical direction:** enforce rate limits at a trusted ingress using verified source IP and sensible account/device-independent abuse signals; keep the existing global database cap as a second ceiling. Do not trust arbitrary `X-Forwarded-For` values.
- **Regression tests:** unit/integration tests for global cap, independent per-source budgets, spoofed forwarding header rejection, proxy-hop configuration, and concurrency across multiple app workers.
- **Validation:** isolated PostgreSQL plus the actual staging ingress. Confirm requests are throttled before reaching ASGI.

### 2. Bound voice upload resource use at ingress and application

- **Reason:** 25 MiB is buffered in middleware and parsed into `bytes`; concurrency can multiply memory use. The application cap cannot prevent the ingress/server from receiving the bytes.
- **Technical direction:** set matching ingress request-body limit, read timeout, connection/body rate controls and upload concurrency caps. Measure worker memory at expected concurrency. Evaluate streaming or bounded spooling if larger concurrency is required. Keep temporary audio out of persistent storage and ensure cleanup on success, cancellation, timeout and exception paths.
- **Regression tests:** declared and chunked over-limit bodies, missing/invalid Content-Length, disconnect mid-body, exact limit, cancellation/provider error cleanup, and bounded concurrency/memory test in isolated staging.
- **Validation:** do not load-test production; use synthetic audio and a resource-limited local/staging environment.

## Priority 1 — verify privacy boundaries and credential handling

### 3. Confirm provider data retention and minimize disclosed content

- **Reason:** source messages, transcript text and encoded audio are sent to the configured AI provider. Code cannot prove provider retention or account policy.
- **Technical direction:** document data transfer/consent, verify contractual retention, model training, region and logging configuration for the actual provider account. Minimize payload and avoid sending chat context unless required. Keep application logs and error traces metadata-only.
- **Regression tests:** mocked HTTP contract tests assert only the intended text/audio fields are sent; log capture tests assert no source text, transcript, audio, API key or authorization header appears on provider success/failure. Use synthetic content only.
- **Validation:** owner-approved provider console/contract review and a staging retention exercise are required; stop if credentials or production data would be needed.

### 4. Verify secret exposure across all Git history

- **Reason:** current `.env` is ignored and untracked, but that alone cannot prove a credential was never committed in an older commit.
- **Technical direction:** run the existing complete-history Gitleaks scan with output redaction. Treat any match as a credential incident: identify the type/location without publishing the value, then rotate/revoke before further use.
- **Regression tests:** secret scan in CI on full history and worktree; add harmless synthetic canary patterns to a private test fixture only if the scanner supports it safely.
- **Validation:** use scanner reports that redact secret values. Never paste raw matched lines into chat, issue, or log.

### 5. Verify secure storage and TLS on every client platform

- **Reason:** the app uses `flutter_secure_storage`, but effective OS policy and release entitlements were not inspected. macOS explicitly sets `usesDataProtectionKeychain: false`. The API URL validator requires HTTPS for production, but packaged/release behavior still needs proof.
- **Technical direction:** define platform-specific storage accessibility and backup/migration behavior; review Keychain access groups/entitlements, Android Keystore and backup policy, Windows credential protection, and macOS Keychain policy. Require HTTPS for release configurations and ensure no custom certificate bypass exists. Do not add certificate pinning without a rotation/incident plan.
- **Regression tests:** configuration tests reject HTTP in production and non-loopback HTTP in development; platform tests inspect effective entitlements/manifest/package configuration; physical-device tests cover locked-device access, reboot, reinstall, logout and unlink deletion. TLS staging test must reject invalid/expired certificates.
- **Validation:** release artifact and physical-device inspection on Android, iOS, macOS and Windows; no production credentials required.

## Priority 2 — strengthen verification and ongoing controls

### 6. Add Dart/Flutter dependency advisory scanning

- **Reason:** prior `uv audit` only covers Python packages; Flutter lockfile has a separate dependency graph.
- **Technical direction:** add a maintained Dart/Flutter package advisory scan and define severity, exception expiry and update policy. Keep lockfile reproducibility.
- **Regression tests:** CI should fail on a known vulnerable fixture/version in an isolated scanner test or policy check; confirm current lockfile scan is recorded as a CI artifact/summary.

### 7. Run PostgreSQL-only invariants and migrations locally in an isolated database

- **Reason:** seven concurrency tests were skipped in the earlier local run. Do not point test setup at the developer's configured database unless the target is confirmed disposable.
- **Technical direction:** use a newly created disposable local database/schema and explicit test-only connection string, then apply migrations and run PostgreSQL concurrency tests. Avoid destructive cleanup against a pre-existing database.
- **Regression tests:** concurrent login issuance, refresh replay, quota reservation, payment idempotency, Admin Bot reply retry claim and migration upgrade/backfill.
- **Validation:** verify database identity and empty disposable schema before test setup; if isolation cannot be established, stop and request approval.

### 8. Improve readiness and operational observability

- **Reason:** `/health` reports process liveness even when required dependencies are unavailable.
- **Technical direction:** separate liveness from readiness and check only required local dependencies; return no secrets or sensitive identifiers. Add alerts for login throttling, upload rejection, AI admission saturation, payment reconciliation and Admin Bot stuck receipts.
- **Regression tests:** app factory without runtime remains live but not ready; readiness succeeds with required dependencies and fails safely without leaking configuration.

## Suggested execution order

1. Configure staging ingress limits and rate controls; verify before any public launch.
2. Review AI provider retention and make data-transfer disclosures accurate.
3. Verify full-history secret scan with redacted output and rotate any confirmed exposure.
4. Inspect client release storage/TLS behavior on each target platform.
5. Add Dart dependency scanning and run isolated PostgreSQL integration tests.
6. Add readiness checks and operational alerts; then repeat security review against the resulting commit and authorized staging environment.

## Approval boundaries

The work above is a plan only. Do not run tests against production, a real Telegram account, a live payment network, or an unverified database. Any test requiring changes to source/configuration, installation of dependencies, access to provider consoles, or use of production credentials/data requires owner approval first.
