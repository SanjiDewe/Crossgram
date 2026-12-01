# TDLib Android CI Build Lock

Updated: 1 December 2026

The Android TDLib artifact is built only from Telegram's official
`tdlib/td` repository on an Ubuntu GitHub-hosted runner. No third-party TDLib
binary is accepted by the workflow.

## Pinned inputs

- TDLib repository: `https://github.com/tdlib/td.git`
- TDLib commit: `d18edaa2992e9caf2968d44b5fb8bec52ebd1e66`
- TDLib interface: current JSON C API (`td_create_client_id`, `td_send`,
  `td_receive`, `td_execute`)
- Flutter: `3.50.1`
- Android NDK: `28.2.13676358`
- Android CMake: `3.22.1`
- Minimum Android API used for TDLib: `23`
- Android ABIs: `arm64-v8a`, `armeabi-v7a`, `x86_64`
- OpenSSL: `openssl-3.5.10`
- Android STL: `c++_static`
- Runner: `ubuntu-24.04`

## Required CI validation

1. Checkout must resolve to the exact TDLib commit above.
2. Build OpenSSL and TDLib through upstream `example/android` scripts without
   modifying upstream environment checks.
3. Every ABI must contain a non-empty `libtdjson.so`.
4. Every library must export the four current JSON C API symbols.
5. Flutter contract tests for request correlation must pass.
6. The Flutter APK must build with the libraries under Android `jniLibs`.
7. The final APK must contain `lib/<abi>/libtdjson.so` for every pinned ABI.

The generated libraries, OpenSSL build, source checkout, and APK build outputs
remain CI artifacts. They are not committed to the Sanovabase repository.
