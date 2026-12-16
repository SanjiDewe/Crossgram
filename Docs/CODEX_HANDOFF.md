# CI and Development Handoff

Updated: 14 December 2026 (Asia/Jakarta)

## Repository checkpoint

The Android Firebase baseline is documented in [the Android report](ANDROID_FIREBASE_E2E_REPORT.md).
The current Apple workflow packages native TDLib/Flutter builds and an XCTest
bundle for later physical-device execution.

A successful CI run always applies only to the exact commit shown by that run.
Do not use a green result from an older commit as evidence for an untested
checkout.

## Current CI evidence

- Android physical-device baseline: [run 49118199168](https://github.com/SanjiDewe/Crossgram/actions/runs/49118199168), successful on Pixel 8a API 34.
- Apple native, Flutter, and XCTest packaging: [run 49237309223](https://github.com/SanjiDewe/Crossgram/actions/runs/49237309223), successful at commit `5d14ea6`.

The Apple artifact is unsigned. No physical iOS or real Mac test is claimed.
Signing, device authorization, and any project billing decision remain external
prerequisites. See [Apple real-device status](APPLE_REAL_DEVICE_TEST_STATUS.md)
for the non-blocking execution plan.

## Evidence boundaries

CI validates only the jobs and artifacts produced by the specific run. Android
evidence currently covers native-loader instrumentation, not Telegram account
authorization or full message E2E. Apple build success does not prove a signed
physical-device test. Windows native Calls builds require the v145 toolchain.

Do not put Telegram API hashes, OTPs, session data, TDLib keys, or backend
secrets in logs, screenshots, artifacts, or documentation.

## Before dispatching or diagnosing CI

```powershell
Set-Location 'F:\Telegram Core'
git status --short --branch
git log -5 --oneline
```

Inspect the workflow path filters, commit SHA, jobs, logs, and artifacts before
concluding that a job did or did not run. Documentation-only changes may not
trigger platform workflows.

## Active references

- [Project status](PROJECT_STATUS.md)
- [Android Firebase report](ANDROID_FIREBASE_E2E_REPORT.md)
- [Apple real-device test status](APPLE_REAL_DEVICE_TEST_STATUS.md)
- [Capability gap map](SANOVABASE_TELEGRAM_CAPABILITY_GAP_MAP.md)
- [Implementation roadmap](SANOVABASE_IMPLEMENTATION_ROADMAP.md)
- [Windows Calls readiness](TELEGRAM_CALLS_WINDOWS_X64_READINESS.md)
