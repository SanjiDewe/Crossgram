# ADR 0005: Client secure storage boundary

- Status: Accepted, native validation pending
- Date: 2026-11-29

## Context

The Device Key private key, TDLib database encryption key, and internal tokens
must remain local and must not be stored in plain preferences. Logout and unlink
also have intentionally different deletion behavior.

`flutter_secure_storage` 11.2.0 currently declares Android, iOS, macOS, and
Windows support. Its documented defaults use RSA OAEP plus AES-GCM on Android,
Keychain on Apple platforms, and platform-specific Windows protection.

Source: <https://pub.dev/packages/flutter_secure_storage>

## Decision

- Use `flutter_secure_storage` 11.2.0 behind a Sanovabase-owned
  `SecureStoragePort`; domain/application code does not import the plugin.
- Store Device Key private material, TDLib database encryption key, internal
  access token, and refresh token under explicit non-content keys.
- Reject empty secret values.
- Ordinary logout deletes and verifies only internal access/refresh tokens.
- Destructive unlink deletes and verifies all four secret classes. A failed read-
  back verification is reported as partial failure, never as success.
- Disable Android application backup to avoid restoring encrypted preferences
  without the corresponding Android Keystore key.
- Sanovabase does not need cross-app Keychain Sharing on macOS. Use the plugin's
  documented legacy Keychain option (`usesDataProtectionKeychain: false`) to avoid
  requiring a sharing entitlement/provisioning profile solely for storage.
- iOS Keychain capability/entitlement and native read/write/delete integration
  must be configured and validated on Xcode before an Apple-ready claim.

## Consequences

- Unit tests can verify deletion semantics through an in-memory port but cannot
  prove Android Keystore, Apple Keychain, or Windows platform behavior.
- Android support now has a minimum API level of 23 through the selected plugin.
- Windows native build additionally requires C++ ATL components according to the
  plugin documentation.
- Plugin upgrades require migration review because version 11 removed deprecated
  pre-v10 storage algorithms.
