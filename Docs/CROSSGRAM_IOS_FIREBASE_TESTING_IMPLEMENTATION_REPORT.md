# Crossgram iOS + Firebase Test Lab Implementation Report

Tanggal: 2026-12-13 (Asia/Jakarta)  
Mode: implementasi terarah; belum commit/push  
Branch checkout: `codex/telegram-native-features`  
Target remote: `Crossgram-AndroidTest-Firebase`

## Status ringkas

| Tahap | Status | Bukti |
|---|---|---|
| Phase A — forensic Apple CI | COMPLETE | Run `49103156838` dan artifact dianalisis |
| Phase B — perbaikan Apple workflow | IMPLEMENTED LOCALLY | `.github/workflows/flutter-apple.yml` |
| Phase C — macOS FFI smoke | NOT RUN AFTER PATCH | Memerlukan GitHub Actions run baru |
| Phase D — iOS Simulator integration test | NOT RUN AFTER PATCH | Step sebelumnya ter-skip sebelum patch |
| Phase E — Firebase Test Lab iOS | BLOCKED FOR EXECUTION | Memerlukan XCTest package dan signing/build output yang belum tersedia |
| Android regression | NOT RUN AFTER PATCH | Tidak ada file Android yang diubah |

Tidak ada klaim bahwa Phase C, D, atau E berhasil. Workflow Apple harus dijalankan pada macOS setelah perubahan ini tersedia pada remote/PR.

## 1. Root cause yang diperbaiki

Forensic run `49103156838` membuktikan:

```text
Flutter build: build/macos/Build/Products/Debug/Crossgram.app
Validator:     build/macos/Build/Products/Debug/sanovabase_client.app
```

Build macOS sebenarnya berhasil, tetapi validator gagal pada `test -s "$MACOS_FRAMEWORK"` karena path `sanovabase_client.app` tidak ada. Akibatnya:

- linkage `otool` tidak dijalankan;
- macOS `dlopen(nil)` smoke test tidak dijalankan;
- macOS Dart FFI smoke test di-skip;
- iOS Simulator FFI integration test di-skip.

## 2. Perubahan implementasi lokal

File yang diubah:

- `.github/workflows/flutter-apple.yml`
- `Docs/CROSSGRAM_IOS_FIREBASE_TESTING_IMPLEMENTATION_REPORT.md`

Perubahan workflow:

1. Nama/path macOS tidak lagi di-hardcode sebagai `sanovabase_client.app`.
2. Validator menemukan tepat satu bundle `*.app` pada output Flutter macOS dan gagal dengan pesan jelas bila jumlahnya bukan satu.
3. Path bundle aktual dicatat dalam `artifacts/apple-app-paths.txt`.
4. Framework iOS device, iOS simulator, dan macOS diperiksa dengan error label yang jelas.
5. Linkage diperiksa pada executable utama dan setiap `*.debug.dylib` yang ada. Validasi lulus bila dependency TDLib ditemukan pada salah satu image yang benar-benar memuatnya, bukan memaksakan dependency harus berada di satu nama dylib tertentu.
6. Output `otool -L` disimpan per target pada `artifacts/*-linked-libraries.txt`.
7. macOS Swift loader smoke test menggunakan bundle aktual.
8. macOS Dart FFI smoke test menggunakan bundle aktual.
9. Upload artifact memakai `apps/client/build/macos/Build/Products/Debug/*.app/`, sehingga `Crossgram.app` ikut tersimpan.

Tidak diubah:

- TDLib packaging script.
- Dart FFI implementation.
- Android source, Gradle, loader, instrumentation test, dan Android workflow.
- Bundle identifier, signing identity, dependency, dan fitur aplikasi.

## 3. Bukti native TDLib

Artifact forensic run sebelumnya:

- Native artifact ID: `16670833784`
- SHA-256: `b264fe8e5e2a254dab45b815c187a75d02f658984703ead4d3b8bf9432d11725`
- Flutter artifact ID: `16672495022`
- SHA-256: `37f90c01ac6cf075b30a5092748abf97c243f41c0f3df9cd3698db59bd80463`

XCFramework terverifikasi memiliki:

- iOS device `arm64`;
- iOS simulator `arm64` dan `x86_64`;
- macOS `arm64` dan `x86_64`;
- simbol `td_create_client_id`, `td_send`, `td_receive`, `td_execute`;
- install name `@rpath/libtdjson.framework/libtdjson`;
- dependency sistem `libz`, `libc++`, dan `libSystem`.

Framework ditemukan embedded pada iOS device dan simulator app bundle. Tidak ada indikasi masalah packaging TDLib pada forensic run tersebut.

## 4. Hasil build/test aktual

Run `49103156838` sebelum patch:

- TDLib native build/package: success.
- Flutter iOS simulator build: success.
- Flutter iOS device no-code-sign build: success.
- Flutter macOS build: success, menghasilkan `Crossgram.app`.
- Apple framework validator: failure akibat path macOS salah.
- macOS FFI smoke: skipped.
- iOS Simulator FFI test: skipped.

Setelah patch lokal:

- Tidak ada GitHub Actions run baru.
- Tidak ada macOS runner lokal.
- Phase C dan D belum boleh ditandai berhasil.

## 5. Firebase Test Lab iOS feasibility

Dokumentasi resmi Firebase saat audit menunjukkan Test Lab iOS mendukung **XCTest/XCUITest** dan Game Loop pada perangkat iOS fisik. Command line memakai `gcloud firebase test ios run --test PATH_TO_TESTS.zip` untuk XCTest; package XCTest memerlukan output `.xctestrun` dan build untuk Generic iOS Device. Firebase juga menyatakan bahwa Flutter/FlutterDriver belum didukung sebagai tipe test native langsung.

Sumber resmi:

- [Firebase Test Lab iOS overview](https://firebase.google.com/docs/test-lab/ios/get-started)
- [Run XCTest on Firebase Test Lab](https://firebase.google.com/docs/test-lab/ios/run-xctest)
- [Firebase Test Lab iOS command line](https://firebase.google.com/docs/test-lab/ios/command-line)
- [Firebase iOS troubleshooting FAQ](https://firebase.google.com/docs/test-lab/troubleshooting)

Pemeriksaan read-only dengan akun Google terautentikasi:

```text
account: sanjisanjaya1211@gmail.com
project: crossgram-ee406
gcloud firebase test ios models list
```

Model yang tersedia untuk project saat pemeriksaan:

- `iphone16pro` — iPhone 16 Pro
- `iphonese3` — iPhone SE 3

Versi yang terdeteksi mencakup iOS `18.3` untuk `iphone16pro`. CLI juga mengeluarkan peringatan bahwa Firebase Test Lab akan dihentikan pada 30 September 2027 dan mengarahkan migrasi ke Google Cloud Developer Device Platform.

### Blocker Phase E

Pipeline saat ini hanya menghasilkan:

- iOS Simulator `.app`;
- iOS device `.app` dengan `--no-codesign`;
- macOS `.app`.

Firebase XCTest memerlukan package test XCTest/XCUITest (`.zip` dengan `.xctestrun` dan app/test payload sesuai skema Xcode). Tidak ada job saat ini yang membuat package tersebut. Selain itu, physical iOS test memerlukan signed/provisioned build atau konfigurasi re-signing yang sesuai. Tidak ada Apple Developer team, provisioning profile, certificate, atau signing secret yang tersedia/diotorisasi dalam scope ini.

Karena itu Phase E tidak dijalankan. Menjalankan `gcloud firebase test ios run` dengan artifact Flutter `.app` biasa akan menjadi format yang salah dan tidak boleh dilakukan.

## 6. Android regression protection

Tidak ada perubahan Android pada patch ini. Baseline yang harus dipertahankan:

- Firebase project `crossgram-ee406`.
- Matrix `matrix-3sx5f1wmkyvcp`.
- Pixel 8a, Android API 34.
- `Flutter FFI loads the packaged TDLib JSON C API`.
- Hasil sebelumnya: `1/1 passed`.

Regression test Android belum dijalankan setelah patch karena perubahan hanya berada pada workflow Apple dan dokumentasi. Verifikasi source-level menunjukkan tidak ada file Android/Gradle/Android workflow yang berubah.

## 7. Langkah berikutnya yang membutuhkan persetujuan/akses

1. Commit/push atau buka PR yang memuat perubahan workflow Apple.
2. Jalankan workflow pada macOS runner.
3. Konfirmasi macOS FFI smoke benar-benar lulus.
4. Konfirmasi iOS Simulator integration test benar-benar lulus.
5. Tambahkan job packaging XCTest terpisah hanya setelah disetujui, termasuk keputusan signing/provisioning dan test design.
6. Pastikan project Firebase dapat menjalankan XCTest pada salah satu model iOS yang tersedia.
7. Jangan mengaktifkan billing atau layanan berbayar tanpa persetujuan.

## Kesimpulan

Perbaikan Phase B sudah diterapkan lokal dan mengatasi akar masalah yang terbukti tanpa mengubah nama aplikasi Crossgram. Validasi berikutnya harus dilakukan oleh GitHub Actions macOS. Phase C/D belum terverifikasi setelah patch, dan Phase E belum dapat dijalankan karena Firebase Test Lab iOS membutuhkan XCTest package serta signing/provisioning yang belum tersedia. Android baseline tidak disentuh.

## 8. Follow-up CI run 49130143717

Run `49130143717` mengonfirmasi perbaikan nama bundle sudah benar:

```text
✓ Built build/macos/Build/Products/Debug/Crossgram.app
```

Namun validator gagal sebelum pemeriksaan framework selesai dengan:

```text
/Users/runner/work/_temp/...sh: line 5: mapfile: command not found
find: stdout: Broken pipe
Process completed with exit code 127
```

Penyebabnya adalah `macos-15-arm64` menggunakan Bash 3.2, yang tidak menyediakan builtin `mapfile`. Ini bukan kegagalan TDLib, linkage, atau FFI.

Perbaikan lanjutan pada `.github/workflows/flutter-apple.yml` mengganti `mapfile` dengan konstruksi yang kompatibel Bash 3.2: menghitung jumlah bundle memakai `find | wc -l` lalu mengambil satu path dengan `find -print -quit`. Perbaikan tersebut belum dijalankan oleh CI pada saat laporan ini diperbarui.
