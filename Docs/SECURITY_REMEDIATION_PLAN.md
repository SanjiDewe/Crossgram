# Security Remediation Plan

**Based on:** the historical [`SECURITY_AUDIT_REPORT.md`](SECURITY_AUDIT_REPORT.md), snapshot `main` at `6ece43273230d99006a617432922f506f0033dcb`.
**Status reviewed:** 9 December 2026 against source at local `e562427` and known CI evidence. The audit remains a snapshot; statuses below distinguish code added since the audit from deployment/platform validation still outstanding. This plan is not a security certification.

## Current status summary — 9 December 2026

- Per-source login throttling and a trusted-proxy allowlist now exist in the
  application. The limiter is in-process; distributed-worker behavior and the
  deployed ingress configuration still require verification.
- The voice endpoint has a 25 MiB application-side body cap before FastAPI
  parses the request; request admission/connection controls at the deployed
  ingress and concurrent memory behavior remain unverified.
- GitHub Secret Scan passed on `e562427` ([run 48103939232](https://github.com/SanjiDewe/TG-Translator/actions/runs/48103939232)). This is CI evidence for that commit; the owner should consult the run if a full-history assurance is required.
- The backend/PostgreSQL workflow passed on `771c75f` ([run 47724121404](https://github.com/SanjiDewe/TG-Translator/actions/runs/47724121404)); local destructive database checks were not run in this checkpoint.
- Provider data retention, production credentials, payment policy, live ingress
  configuration, and production account/data checks remain approval-gated.

## Priority 0 — close exposure and availability controls before public deployment

### 1. Verify per-source login abuse controls at the deployed ingress

- **Source status:** application middleware now enforces a per-source in-process budget alongside the global login-attempt ceiling. Forwarded addresses are considered only when the immediate peer matches the configured trusted-proxy ranges. See `src/sanovabase/api/source_rate_limit.py` and `src/sanovabase/api/app.py`.
- **Remaining gap:** the in-memory limiter is not shared across workers or replicas, and Hostless/ingress behavior has not been inspected. Verify the actual proxy chain and configure edge throttling before public launch; do not infer trust from arbitrary `X-Forwarded-For` values.
- **Regression tests:** unit/integration tests for global cap, independent per-source budgets, spoofed forwarding header rejection, proxy-hop configuration, and concurrency across multiple app workers.
- **Validation:** isolated PostgreSQL plus the actual staging ingress. Confirm requests are throttled before reaching ASGI.

### 2. Verify voice upload resource limits at ingress and under concurrency

- **Source status:** a 25 MiB cap is applied by `VoiceBodyLimitMiddleware` before FastAPI parses the upload, in addition to the route-level bound. The app also admits at most two concurrent voice uploads per process and returns 429 when its one-second admission wait expires.
- **Remaining gap:** the actual Hostless/ingress request-size limit, timeout, concurrency cap, and measured worker memory are not verified.
- **Technical direction:** set matching ingress request-body limit, read timeout, connection/body rate controls and upload concurrency caps. Measure worker memory at expected concurrency. Evaluate streaming or bounded spooling if larger concurrency is required. Keep temporary audio out of persistent storage and ensure cleanup on success, cancellation, timeout and exception paths.
- **Regression tests:** declared and chunked over-limit bodies, missing/invalid Content-Length, disconnect mid-body, exact limit, cancellation/provider error cleanup, and bounded concurrency/memory test in isolated staging.
- **Validation:** do not load-test production; use synthetic audio and a resource-limited local/staging environment.

## Priority 1 — verify privacy boundaries and credential handling

### 3. Confirm provider data retention and minimize disclosed content

- **Reason:** source messages, transcript text and encoded audio are sent to the configured AI provider. Code cannot prove provider retention or account policy.
- **Technical direction:** document data transfer/consent, verify contractual retention, model training, region and logging configuration for the actual provider account. Minimize payload and avoid sending chat context unless required. Keep application logs and error traces metadata-only.
- **Regression tests:** mocked HTTP contract tests assert only the intended text/audio fields are sent; log capture tests assert no source text, transcript, audio, API key or authorization header appears on provider success/failure. Use synthetic content only.
- **Validation:** owner-approved provider console/contract review and a staging retention exercise are required; stop if credentials or production data would be needed.

### 4. Maintain secret scanning and verify its history coverage

- **Current evidence:** Secret Scan is enabled in GitHub Actions and passed on `e562427` (run 48103939232). `.env` ignore rules alone cannot prove that a credential was never committed in earlier history.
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

### 7. Preserve isolated PostgreSQL invariant coverage

- **Current evidence:** the backend CI workflow provisions PostgreSQL and passed on `771c75f` (run 47724121404); backend source is unchanged in the current local work. The 6 December audit's seven locally skipped concurrency tests describe that earlier run, not current CI coverage. Do not point test setup at the developer's configured database unless the target is confirmed disposable.
- **Technical direction:** use a newly created disposable local database/schema and explicit test-only connection string, then apply migrations and run PostgreSQL concurrency tests. Avoid destructive cleanup against a pre-existing database.
- **Regression tests:** concurrent login issuance, refresh replay, quota reservation, payment idempotency, Admin Bot reply retry claim and migration upgrade/backfill.
- **Validation:** verify database identity and empty disposable schema before test setup; if isolation cannot be established, stop and request approval.

### 8. Improve readiness and operational observability

- **Reason:** `/health` reports process liveness even when required dependencies are unavailable.
- **Technical direction:** separate liveness from readiness and check only required local dependencies; return no secrets or sensitive identifiers. Add alerts for login throttling, upload rejection, AI admission saturation, payment reconciliation and Admin Bot stuck receipts.
- **Regression tests:** app factory without runtime remains live but not ready; readiness succeeds with required dependencies and fails safely without leaking configuration.

## Suggested execution order

1. Verify per-source throttling, upload caps and concurrency controls at the actual staging ingress.
2. Inspect client release storage/TLS behavior on each target platform and add Dart dependency advisory scanning.
3. Add a readiness endpoint distinct from `/health`, then add operational alerts for abuse, upload rejection, AI admission, payment reconciliation and stuck Admin Bot receipts.
4. Review AI provider retention and data-transfer disclosures only with the Owner's approval and the actual provider configuration.
5. Use GitHub Secret Scan evidence for its documented history scope; rotate any confirmed exposure without printing the secret.
6. Repeat security review against a specific resulting commit and an authorized staging environment.

## Approval boundaries

Do not run checks against production, a real Telegram account, a live payment
network, or an unverified database. Code work within the already approved
communication baseline and existing security controls may proceed locally.
Stop and ask the Owner before changing payment networks/assets/pricing/refunds,
production provider credentials or settings, data-retention or privacy
commitments, production infrastructure, or any destructive action against a
database or account. Provider-console and production-data checks require the
Owner's explicit involvement.
