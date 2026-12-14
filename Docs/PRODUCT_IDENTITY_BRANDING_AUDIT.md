# Crossgram product identity and branding audit

Date: 2026-12-13
Branch: `codex/telegram-native-features`

## Identity rules

- `Crossgram` is the product and application name shown to users.
- `Sanovabase` is the developer/organization identity and remains valid in
  legal, copyright, backend-service, technical, repository, and infrastructure
  contexts.
- Package names, namespaces, bundle/application identifiers, URI schemes,
  environment variable names, storage keys, and backend contracts are technical
  identifiers and were intentionally preserved for compatibility.

## Audit summary

| Area | Findings | Action |
| --- | --- | --- |
| Flutter app shells | `MaterialApp.title` used `Sanovabase` in the main shell, authorization shell, and bootstrap error shell | Changed display titles to `Crossgram` |
| Flutter notifications | Incoming notification title and Windows notification app name used `Sanovabase` | Changed visible names to `Crossgram`; retained the technical AppUserModelID |
| TDLib | `application_name` was `Sanovabase` | Changed to `Crossgram`; diagnostic log prefixes remain technical |
| Localization | Every locale's `appTitle` used Sanovabase (Arabic used its localized spelling) | Changed all locale app titles to `Crossgram`; service wording that explicitly refers to Sanovabase services remains organization context |
| Android | Launcher label was `sanovabase_client` | Changed label to `Crossgram`; retained application ID, namespace, and `sanovabase` callback scheme |
| iOS | Display name and microphone/camera permission text used Sanovabase | Changed user-visible text to `Crossgram`; retained bundle identifier and callback scheme |
| macOS | Product name was `sanovabase_client`; permission text used Sanovabase | Changed product name and user-visible permission text; retained bundle identifier and copyright |
| Windows | Window title and executable resource product description used the old client name | Changed window title, `FileDescription`, and `ProductName`; retained executable/internal names and technical build variables |
| Assets | Existing launch/icon assets were inspected visually; the launcher uses a neutral Flutter-style mark and the launch image is blank/neutral, with no Sanovabase product logo found | No redesign or unapproved replacement |

## Sanovabase references intentionally retained

- Backend and platform build variables such as `SANOVABASE_*`.
- Python package/module namespace `sanovabase` and backend API/infrastructure
  identifiers.
- Android/iOS/macOS package, namespace, bundle, and callback identifiers.
- Secure storage keys, request-proof constants, plan codes, and other protocol
  or migration identifiers.
- Copyright/company attribution and support contact information.
- UI copy that specifically describes Sanovabase backend/AI/account services;
  this is organization/service attribution rather than the product name.
- Recovery and local-session error copy now names `Crossgram` as the application;
  backend service connection copy continues to name Sanovabase where it describes
  the organization service being linked.
- Technical diagnostic prefixes and repository/build documentation.

## Changed files

- `apps/client/lib/src/app/sanovabase_app.dart`
- `apps/client/lib/src/app/sanovabase_runtime_host.dart`
- `apps/client/lib/src/telegram/application/telegram_incoming_message_notifier.dart`
- `apps/client/lib/src/telegram/infrastructure/flutter_message_notification_port.dart`
- `apps/client/lib/src/telegram/infrastructure/td_json_telegram_client.dart`
- `apps/client/lib/src/features/translation/presentation/preferences_screen.dart`
- `apps/client/lib/l10n/app_*.arb` and generated localization output
- `apps/client/pubspec.yaml`
- `apps/client/android/app/src/main/AndroidManifest.xml`
- `apps/client/ios/Runner/Info.plist`
- `apps/client/macos/Runner/Configs/AppInfo.xcconfig`
- `apps/client/macos/Runner/Info.plist`
- `apps/client/windows/runner/main.cpp`
- `apps/client/windows/runner/Runner.rc`
- `apps/client/test/preferences_screen_test.dart`
- `.github/workflows/flutter-windows.yml`

## Verification

- `flutter gen-l10n`: passed; existing untranslated-message warnings remain.
- `dart format`: passed for all changed Dart files.
- `flutter analyze`: passed with no issues.
- `flutter test`: passed, 270 tests.
- GitHub Actions Windows failure was traced to the `webview_flutter_windows`
  NuGet fallback using removed distribution `v7.6.0`; CI now installs and
  SHA-256 verifies available NuGet `8.0.1` before the Windows build.
- `flutter build windows --debug`: not completed; CMake correctly refused the
  available Visual Studio `v143` toolset because this project requires `v145`.
- `flutter build apk --debug`: started but was interrupted after prolonged
  Gradle activity without a terminal result; no Android build is claimed.
- Local iOS/macOS builds were not run on the Windows workstation. Hosted Apple
  CI later passed native, Flutter, simulator, and XCTest packaging validation
  in run `49237309223`; physical iOS and real macOS testing remain pending.

No Telegram message processing, TDLib integration contract, authentication
protocol, database, API contract, billing, security, or privacy implementation
was intentionally changed.
