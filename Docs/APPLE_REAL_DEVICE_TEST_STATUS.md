# Apple Real-Device Test Status

Updated: 14 December 2026 (Asia/Jakarta)

## Status: PENDING

Real-device testing for iOS and macOS has not been completed. This is an
explicit validation gap, not a failure of the current Apple build pipeline.

## Evidence already available

- Apple native TDLib and Flutter build workflow passed in [run
  49237309223](https://github.com/SanjiDewe/Crossgram/actions/runs/49237309223)
  at commit `5d14ea6`.
- The workflow validated the iOS simulator, iOS device build, macOS app build,
  TDLib framework linkage, runtime loader checks, and macOS Dart FFI smoke test.
- The workflow produced artifact `sanovabase-flutter-apple-49237309223` with
  the XCTest package `crossgram-ios-xctest.zip`.
- The package contains `Runner.app` and
  `Runner_iphoneos18.5-arm64.xctestrun`.

## Why physical testing remains pending

The CI package is intentionally unsigned. The CI log explicitly records that
`Runner.app` is not signed and that Firebase signing is still required. Build
success therefore proves packaging and linkage, not installation or execution
on a physical iPhone/iPad.

No macOS physical-device or real-account E2E was run. macOS is a desktop target,
so its pending gate is a signed macOS application launch plus authorized TDLib
runtime validation on a real Mac.

## Required prerequisites

1. Apple Developer signing identity and provisioning profiles for the app and
   XCTest target.
2. CI secrets or an approved signing mechanism that does not expose private
   keys in logs or artifacts.
3. A signed XCTest package that preserves the ARM64 device slice and the
   embedded TDLib framework.
4. An approved Firebase Test Lab iOS project/device configuration. Do not enable
   billing without explicit approval.
5. A real Mac for macOS validation, with the signed app and a non-secret test
   configuration.

## Test sequence after signing is available

### iOS physical device

1. Download the exact signed XCTest artifact for one successful CI run.
2. Verify the bundle identifier, signing authority, provisioning profile,
   `arm64` executable, embedded `libtdjson.framework`, and XCTest descriptor.
3. Run a minimal Firebase Test Lab XCTest that installs and launches the app,
   loads TDLib, and checks the native symbols.
4. Capture result XML, device logs, screenshot, and video.
5. Only then expand to authorized Telegram login and message E2E.

### macOS real device

1. Build or obtain a signed macOS app artifact from the same source commit.
2. Verify entitlements, embedded TDLib framework, architecture, and runtime
   loader behavior on a real Mac.
3. Launch with non-secret test configuration and run the TDLib startup smoke
   test.
4. Record the OS version, hardware, app commit, artifact checksum, logs, and
   observed failures.

## Non-blocking work policy

Pending Apple real-device tests must not block work that can be validated on
Windows, Android, CI, or pure Flutter tests. Continue feature implementation,
quality checks, documentation, and Android validation independently. Treat
Apple signing/device execution as a separate release-validation track. A
feature may be marked source-complete only when its platform-specific risks are
listed honestly; it may not be marked Apple-runtime-verified until this status
changes from `PENDING`.
