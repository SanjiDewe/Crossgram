# Crossgram APK ARM64 Investigation Report

Tanggal pembaruan: 13 Desember 2026 (Asia/Jakarta)

## Status saat ini

Investigasi awal di bawah ini adalah snapshot historis dari artifact lama pada
commit `400bbfd`. Akar masalahnya sudah diperbaiki di workflow dan dibuktikan
oleh artifact CI run `49118199168` pada commit `79cd181`.

Artifact terbaru memiliki `libflutter.so` dan `libtdjson.so` untuk
`arm64-v8a`, `armeabi-v7a`, dan `x86_64`. APK ARM64 tersebut kemudian berhasil
menjalankan instrumentation test pada Pixel 8a physical/API 34 melalui
Firebase Test Lab. Lihat [laporan Firebase terbaru](ANDROID_FIREBASE_E2E_REPORT.md)
dan laporan eksekusi eksternal di
`F:\Temp\Crossgram-Firebase-Run49118199168\FIREBASE_TEST_LAB_EXECUTION_REPORT.md`.

## Temuan historis — artifact lama

Pada `F:\Temp\Crossgram-Firebase-Artifacts`, APK final lama memuat
`libtdjson.so` ARM64 tetapi tidak memuat Flutter Engine ARM64
(`libflutter.so`). APK tersebut memang tidak aman untuk dijalankan pada
perangkat ARM64.

Root cause bukan konfigurasi ABI source/Gradle yang membatasi ARM64. Urutan
workflow lama adalah:

1. Build APK universal.
2. Jalankan `flutter test -d emulator-5554` pada emulator x86_64.
3. Flutter tool menimpa `build/app/outputs/flutter-apk/app-debug.apk` dengan
   output x86_64.
4. Workflow meng-upload path yang sudah tertimpa.

Akibatnya Flutter Engine ARM64 dan ARMv7 hilang dari APK upload, walaupun
TDLib untuk ketiga ABI tetap ada.

## Perbaikan yang sekarang berlaku

Workflow `.github/workflows/tdlib-android.yml` sekarang:

- menyimpan APK universal ke `.ci/artifacts/crossgram-app-universal.apk`
  sebelum emulator smoke test;
- membiarkan smoke test emulator tetap berjalan tanpa menentukan artifact
  universal sebagai output upload;
- membangun `app:assembleAndroidTest` dan app APK dengan target
  `integration_test/tdlib_native_loader_test.dart`;
- memvalidasi `libflutter.so` dan `libtdjson.so` untuk seluruh ABI target pada
  APK universal dan instrumentation app;
- memvalidasi runner `AndroidJUnitRunner`, target package, classes.dex,
  checksum, dan metadata commit/branch/run;
- meng-upload APK universal, instrumentation app, instrumentation test, log,
  dan evidence native dalam artifact yang sama.

## Bukti terbaru

- Branch: `Crossgram-AndroidTest-Firebase`
- Commit: `79cd1819d3a75d7ebdf76c5c14feb02e049ecb18`
- CI run: [49118199168](https://github.com/SanjiDewe/Crossgram/actions/runs/49118199168)
- Artifact ID: `16678108344`
- Universal APK SHA-256: `7d01ea89feda6e4e7283e8fc9ff1b07182f543bf13c6f5392bd64d8d1eaccc6f`
- Instrumentation app SHA-256: `184770ae2c5a7073544a9e28ec80671f159a7324274e5c7e232677625091ad1c`
- Instrumentation test SHA-256: `9d64e693257b36ebcf0309375ee21890bb3a971a630b4eca5d7c569ead0d3976`

Validasi terbaru membuktikan entry berikut tersedia pada ARM64:

```text
lib/arm64-v8a/libflutter.so
lib/arm64-v8a/libtdjson.so
```

## Batasan interpretasi

CI dan FTL hanya membuktikan skenario native-loader/instrumentation yang
tersedia. Hasil tersebut tidak membuktikan Telegram login, real-account
message E2E, semua fitur UI, atau release signing/distribution.
