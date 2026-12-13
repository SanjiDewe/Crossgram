# Crossgram APK ARM64 Investigation Report

Tanggal: 13 Desember 2026 (Asia/Jakarta)

## Kesimpulan

APK pada `F:\Temp\Crossgram-Firebase-Artifacts` **tidak aman untuk dijalankan pada Android ARM64**. APK final memang memuat `libtdjson.so` arm64, tetapi Flutter Engine ARM64 (`libflutter.so`) hilang.

Root cause bukan konfigurasi ABI source/Gradle yang secara eksplisit membatasi ARM64. Root cause adalah urutan workflow artifact: build APK universal dilakukan lebih dulu, lalu `flutter test -d emulator-5554` menargetkan emulator x86_64 dan menimpa `build/app/outputs/flutter-apk/app-debug.apk`. Langkah upload kemudian mengambil APK yang sudah menjadi x86_64-only untuk Flutter Engine.

## Artefak yang diperiksa

- Root: `F:\Temp\Crossgram-Firebase-Artifacts`
- APK: `apps/client/build/app/outputs/flutter-apk/app-debug.apk`
- APK SHA-256: `602C02AD95F286E2E7B19AFE64F89D85E7C6B7DA2FA9A8F457F416E7689909B7`
- APK size: 175,657,352 bytes
- Package: `com.sanovabase.sanovabase_client`
- Label: `Crossgram`
- Compile SDK: 37; target SDK: 36; min SDK: 24
- `aapt dump badging` melaporkan native-code ABI: `arm64-v8a`, `armeabi-v7a`, `x86_64`

## Bukti teknis ABI

### APK yang tercatat sebelum smoke test

`.ci/apk-contents.txt` dibuat pada langkah `Verify TDLib libraries are inside APK`, sebelum emulator smoke test. Isinya menunjukkan Flutter Engine lengkap:

```text
lib/arm64-v8a/libflutter.so
lib/arm64-v8a/libtdjson.so
lib/armeabi-v7a/libflutter.so
lib/armeabi-v7a/libtdjson.so
lib/x86_64/libflutter.so
lib/x86_64/libtdjson.so
```

### APK final yang di-upload

Isi aktual `app-debug.apk` yang ada di artefak:

```text
lib/arm64-v8a/libtdjson.so
lib/armeabi-v7a/libtdjson.so
lib/x86_64/libflutter.so
lib/x86_64/libtdjson.so
```

Entry size yang teramati:

| ABI | Flutter Engine | TDLib |
|---|---:|---:|
| arm64-v8a | hilang | 33,440,496 bytes |
| armeabi-v7a | hilang | 24,634,848 bytes |
| x86_64 | 38,893,888 bytes | 35,061,320 bytes |

TDLib tervalidasi sebagai ELF yang benar untuk ketiga ABI melalui evidence CI:

- arm64-v8a: ELF64 / AArch64
- armeabi-v7a: ELF32 / ARM
- x86_64: ELF64 / Advanced Micro Devices X86-64

Keberadaan TDLib arm64 **tidak membuktikan aplikasi dapat berjalan**, karena Flutter Activity membutuhkan Flutter Engine ARM64 terlebih dahulu.

## Rekonstruksi urutan workflow

Workflow `.github/workflows/tdlib-android.yml` pada commit `400bbfd` melakukan:

1. Menyalin `libtdjson.so` untuk `arm64-v8a`, `armeabi-v7a`, dan `x86_64` ke `jniLibs`.
2. Menjalankan `flutter build apk --debug --no-pub`.
3. Memverifikasi keberadaan TDLib dari APK dan menulis `.ci/apk-contents.txt`.
4. Membuat emulator `android-36;google_apis;x86_64`.
5. Menjalankan `flutter test --no-pub -d emulator-5554 integration_test/tdlib_native_loader_test.dart`.
6. Meng-upload path yang sama: `apps/client/build/app/outputs/flutter-apk/app-debug.apk`.

Flutter tool memilih target platform dari ABI perangkat Android. Source Flutter SDK lokal menunjukkan pemetaan x64 device ke `android-x64`, lalu Gradle menerima `-Ptarget-platform` sesuai target tersebut. Karena smoke test memakai emulator x86_64, test tersebut dapat menghasilkan ulang APK dengan Flutter Engine x86_64 saja. Bukti sebelum/sesudah di atas menunjukkan APK yang di-upload adalah hasil sesudah langkah tersebut.

## Verifikasi kemampuan ARM64

Secara statis, APK final tidak dapat dianggap runnable pada Pixel 8a/ARM64:

- `libtdjson.so` ARM64 ada.
- `libflutter.so` ARM64 tidak ada.
- Flutter Engine adalah runtime native utama untuk `FlutterActivity`.
- APK final hanya memiliki Flutter Engine x86_64.

Tidak ada Firebase Test Lab atau perangkat ARM64 yang dijalankan selama investigasi ini. Blocker sudah dapat dibuktikan dari isi APK sehingga pengujian tidak dilanjutkan.

## Kesesuaian commit dan branch

- `origin/Crossgram-AndroidTest-Firebase`: `400bbfd896f83e028cd532ec9cfd1463a76a92e2`
- `origin/codex/telegram-native-features`: `400bbfd896f83e028cd532ec9cfd1463a76a92e2`
- Checkout lokal saat audit: `400bbfd896f83e028cd532ec9cfd1463a76a92e2`
- Run CI terkait: [49103156812](https://github.com/SanjiDewe/Crossgram/actions/runs/49103156812)

Commit SHA cocok dengan kedua branch saat audit. Run GitHub adalah run pull request dari `codex/telegram-native-features`; artefaknya cocok secara SHA dengan branch target, tetapi metadata artifact tidak menyimpan manifest branch di dalam APK.

## Instrumentation test APK

Artefak hanya berisi satu APK aplikasi:

`apps/client/build/app/outputs/flutter-apk/app-debug.apk`

Tidak ditemukan:

- `app-debug-androidTest.apk`
- direktori `build/app/outputs/apk/androidTest/debug/`
- source `apps/client/android/app/src/androidTest/`

Workflow saat ini menjalankan `flutter test -d emulator-5554`, yaitu smoke test melalui Flutter tool pada emulator, bukan menghasilkan dan meng-upload pasangan APK instrumentation yang diperlukan untuk `gcloud firebase test android run --type instrumentation`.

Dokumentasi Flutter menyarankan build app APK, `app:assembleAndroidTest`, lalu `app:assembleDebug -Ptarget=integration_test/<test>.dart` untuk Firebase Test Lab instrumentation.

## Rekomendasi perbaikan — belum diterapkan

1. Simpan APK universal hasil langkah build awal ke nama/path terpisah sebelum emulator smoke test, lalu upload salinan tersebut.
2. Jangan biarkan `flutter test -d emulator-5554` menimpa artifact APK yang akan dipakai untuk ARM64/FTL.
3. Tambahkan verifikasi final setelah seluruh langkah test: wajib ada `libflutter.so` untuk `arm64-v8a`, `armeabi-v7a`, dan `x86_64` bila artifact universal memang diinginkan.
4. Untuk FTL instrumentation, buat dan upload test APK terpisah menggunakan konfigurasi `androidTest` resmi Flutter `integration_test`.
5. Tambahkan pemeriksaan runtime/installation pada ABI ARM64 sebelum artifact dinyatakan siap untuk Pixel 8a.

Tidak ada source code, Gradle, dependency, manifest, workflow, commit, atau push yang diubah dalam investigasi ini.
