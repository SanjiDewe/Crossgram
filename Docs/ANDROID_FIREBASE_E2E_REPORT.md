# Crossgram Android Firebase Test Lab E2E Report

Tanggal audit: 13 Desember 2026 (Asia/Jakarta)

## Ringkasan eksekutif

Pengujian Firebase Test Lab pada perangkat fisik Pixel 8a (`akita`, Android 14/API 34) **belum dijalankan**. Audit menemukan blocker pada artefak input: checkout repository tidak menyertakan native TDLib Android (`libtdjson.so`) dan APK lokal yang memuat native library tersebut belum tersedia.

Tidak ada billing yang diaktifkan. Tidak ada source code, dependency, Gradle, manifest, atau workflow yang diubah.

## Konfigurasi yang diaudit

- Repository: `https://github.com/SanjiDewe/Crossgram.git`
- Branch target: `Crossgram-AndroidTest-Firebase`
- Commit branch saat audit: `400bbfd896f83e028cd532ec9cfd1463a76a92e2`
- Firebase/GCP project: `crossgram-ee406`
- Akun gcloud aktif: `sanjisanjaya1211@gmail.com`
- Target FTL: Pixel 8a / `akita` / physical / API 34
- Google Cloud CLI: 595.0.0
- FTL API: enabled (`testing.googleapis.com`)
- Billing: disabled (`billingEnabled: false`, tidak diubah)

## Kesiapan build dan test

Instrumentation/integration test yang tersedia:

`apps/client/integration_test/tdlib_native_loader_test.dart`

Test tersebut memanggil `FfiTdJsonNativePort()` dan memverifikasi `createClientId() > 0`; ini memang menguji pemuatan `libtdjson.so` pada runtime.

Temuan build:

- `apps/client/pubspec.yaml` memiliki dependency `integration_test`.
- `applicationId`: `com.sanovabase.sanovabase_client`.
- Manifest memakai label aplikasi `Crossgram`.
- `apps/client/android/app/src/main/jniLibs` tidak ada di checkout/tracked source.
- Workflow `.github/workflows/tdlib-android.yml` membangun TDLib dan menyalin library ke `jniLibs` hanya di runner CI, lalu membangun APK.
- `flutter pub get --enforce-lockfile`: berhasil.
- `flutter build apk --debug --no-pub`: dimulai pada drive F:, memasang Android SDK Platform 34, tetapi tidak menghasilkan APK selama audit dan dihentikan. Tidak ada error build final yang dapat dievaluasi.
- APK lokal: tidak tersedia (`app-debug.apk` tidak terbentuk).

Artefak resmi CI yang relevan terdeteksi:

- Workflow run: `49103156812`
- Artifact: `sanovabase-official-tdlib-android`
- Ukuran: 91.5 MB
- Digest yang ditampilkan GitHub: `sha256:0ab37693ba0e2142cfd16dc09fd691c814766dd53f83a6baa33a470c22b8e0a1`
- Unduhan anonim melalui endpoint artifact mengembalikan HTTP 404; sesi GitHub terautentikasi diperlukan untuk mengambilnya.

### Audit autentikasi lanjutan

Pada percobaan lanjutan, tidak ditemukan jalur autentikasi GitHub yang dapat digunakan dengan aman:

- `gh` CLI tidak terpasang.
- Tidak ada `GH_TOKEN` atau `GITHUB_TOKEN` pada environment.
- Tidak ada browser/session GitHub aktif yang dapat dipakai untuk download artifact.
- Saya tidak membaca atau mengekspor credential helper Git untuk menghindari kebocoran token.

Akibatnya artifact tidak diambil, dan tidak ada upaya menjalankan FTL dengan APK yang tidak terverifikasi.

## Status pengujian FTL

| Skenario | Status | Bukti |
|---|---|---|
| Ketersediaan Pixel 8a physical/API 34 | LULUS AUDIT | `gcloud firebase test android models list` menampilkan `akita`, `Pixel 8a`, `PHYSICAL` |
| Autentikasi project | LULUS AUDIT | akun gcloud aktif dan project `crossgram-ee406` |
| Instalasi APK di FTL | BELUM DIJALANKAN | APK valid belum tersedia |
| Startup aplikasi | BELUM DIJALANKAN | APK valid belum tersedia |
| Pemuatan native TDLib | BELUM DIJALANKAN | `libtdjson.so` belum tersedia pada APK lokal |
| Instrumentation test `tdlib_native_loader_test.dart` | BELUM DIJALANKAN | test APK/artefak belum tersedia |
| Log, screenshot, video FTL | TIDAK ADA | tidak ada test run yang dikirim |

## Blocker dan risiko

1. APK yang dibutuhkan harus berasal dari build yang memasukkan `libtdjson.so` untuk `arm64-v8a` (Pixel 8a). APK debug biasa dari checkout ini tidak cukup untuk membuktikan native TDLib.
2. Artefak CI resmi sudah terlihat, tetapi belum dapat diambil tanpa akses download GitHub yang terautentikasi.
3. Project tidak memiliki billing account aktif. Firebase mendokumentasikan kuota gratis Spark untuk Test Lab, tetapi validasi aktual tetap harus dilakukan dengan artefak APK yang benar; billing tidak diaktifkan dalam audit ini.
4. Karena belum ada APK/test APK yang valid, mengirim run FTL sekarang akan menghasilkan pengujian yang tidak menjawab tujuan native TDLib.
5. Permintaan lanjutan berhenti pada blocker autentikasi GitHub sesuai batasan: artifact privat/run-scoped tidak dapat diunduh tanpa session atau token GitHub yang sah.

## Solusi yang diperlukan sebelum pengujian dilanjutkan

Mohon pilih salah satu:

1. Berikan akses download GitHub yang sudah terautentikasi, sehingga artefak `sanovabase-official-tdlib-android` dapat diambil dan diverifikasi; atau
2. Izinkan build TDLib Android lokal di drive F: untuk menghasilkan `libtdjson.so` dan APK; atau
3. Sediakan APK ber-TDLib dan, bila diperlukan oleh format instrumentation Flutter, test APK yang sesuai.

Setelah artefak tersedia, perintah FTL yang direncanakan akan menargetkan `akita`/API 34 physical, menyimpan result bucket/log, dan mengevaluasi instalasi, startup, serta `tdlib_native_loader_test.dart`. Tidak ada perubahan kode yang direkomendasikan atau dilakukan pada audit ini.

## Referensi

- [Firebase Test Lab usage, quotas, and pricing](https://firebase.google.com/docs/test-lab/usage-quotas-pricing)
- [Firebase Test Lab Android getting started](https://firebase.google.com/docs/test-lab/android/get-started)
- [Workflow run resmi TDLib Android](https://github.com/SanjiDewe/Crossgram/actions/runs/49103156812)
