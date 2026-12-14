# Crossgram Android Firebase Test Lab Report

Updated: 14 December 2026 (Asia/Jakarta)

## Result

The validated Android artifact was executed on a physical Google Pixel 8a
(`akita`) through Firebase Test Lab in project `crossgram-ee406`.

| Item | Value |
| --- | --- |
| Branch | `Crossgram-AndroidTest-Firebase` |
| Commit | `79cd1819...` |
| GitHub Actions run | [49118199168](https://github.com/SanjiDewe/Crossgram/actions/runs/49118199168) |
| Android | API 34, `arm64-v8a` |
| Matrix | `matrix-3sx5f1wmkyvcp` |
| Outcome | `FINISHED / SUCCESS` |
| Tests | `1 passed / 1 total` |

The scenario was `Flutter FFI loads the packaged TDLib JSON C API`. It verified
installation, instrumentation startup, Flutter native loading, and TDLib
symbols on a physical ARM64 device. It did not perform Telegram authorization,
real-account messaging, or a complete product E2E flow.

## Artifact validation

The CI artifact contained a universal application APK, an instrumentation app
APK, and an instrumentation test APK. The instrumentation app contained
`lib/arm64-v8a/libflutter.so` and `lib/arm64-v8a/libtdjson.so`, with the other
configured ABI slices also present. The test manifest used
`androidx.test.runner.AndroidJUnitRunner` and targeted the Crossgram package.

The workflow keeps the universal APK separate from the x86_64 emulator smoke
test, so the smoke test cannot overwrite the ARM64-capable artifact.

## Firebase evidence

The matrix reported one passing test with no failures, skips, or errors. Device
installation and instrumentation logs showed the application and test package
starting successfully. No Crossgram crash or ANR was observed. A video was
available; the matrix did not produce a separate screenshot artifact.

Detailed logs, XML results, logcat, and video were stored outside the repository
on the validation workstation. They are not committed because they may contain
environment-specific device and test data.

## Billing and security boundary

Billing remained disabled before and after the recorded Android test. No
Telegram credentials, OTP, session, or TDLib authorization key belongs in the
artifact or test logs.

## Historical context

An earlier artifact lacked the ARM64 Flutter Engine because an emulator smoke
test overwrote the universal APK. That obsolete investigation is retained
locally in `docs/artifak/ANDROID_APK_ARM64_INVESTIGATION_REPORT.md`; it must not
be used as the current Android result.
