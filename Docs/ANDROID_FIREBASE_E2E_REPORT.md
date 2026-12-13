# Crossgram Android Firebase Test Lab Report

Pembaruan: 13 Desember 2026 (Asia/Jakarta)

## Status aktual

Artifact CI yang sebelumnya menjadi blocker sekarang sudah valid dan telah
berhasil diuji pada perangkat fisik Android ARM64. Satu instrumentation matrix
berhasil dibuat dan lulus.

- Project: `crossgram-ee406`
- Branch: `Crossgram-AndroidTest-Firebase`
- Commit: `79cd1819d3a75d7ebdf76c5c14feb02e049ecb18`
- Workflow run: [49118199168](https://github.com/SanjiDewe/Crossgram/actions/runs/49118199168)
- Artifact: `sanovabase-official-tdlib-android` / ID `16678108344`
- Device: Google Pixel 8a (`akita`), physical
- Android: API 34, ABI `arm64-v8a`
- Matrix: `matrix-3sx5f1wmkyvcp`
- Execution: `matrix-3sx5f1wmkyvcp_execution-1cj7pv67pojpj`
- Outcome: `FINISHED / SUCCESS`
- Test cases: `1 passed / 1 total`

## APK dan validasi

APK digunakan langsung dari artifact CI yang sama; tidak ada build lokal untuk
menggantikan artifact.

| Peran | File | SHA-256 |
|---|---|---|
| Instrumentation app | `crossgram-instrumentation-app.apk` | `184770ae2c5a7073544a9e28ec80671f159a7324274e5c7e232677625091ad1c` |
| Instrumentation test | `crossgram-instrumentation-test.apk` | `9d64e693257b36ebcf0309375ee21890bb3a971a630b4eca5d7c569ead0d3976` |
| Universal app reference | `crossgram-app-universal.apk` | `7d01ea89feda6e4e7283e8fc9ff1b07182f543bf13c6f5392bd64d8d1eaccc6f` |

Instrumentation app tervalidasi memiliki:

- `lib/arm64-v8a/libflutter.so`
- `lib/arm64-v8a/libtdjson.so`
- `armeabi-v7a` dan `x86_64` untuk artifact universal/instrumentation app

Instrumentation manifest tervalidasi:

- Test package: `com.sanovabase.sanovabase_client.test`
- Target package: `com.sanovabase.sanovabase_client`
- Runner: `androidx.test.runner.AndroidJUnitRunner`

## Konfigurasi project

- `testing.googleapis.com`: enabled
- Billing sebelum pengujian: disabled
- Billing sesudah pengujian: disabled
- Tidak ada billing account yang dihubungkan atau diaktifkan oleh proses ini
- Akun gcloud aktif: `sanjisanjaya1211@gmail.com`

## Skenario dan hasil

Test yang dijalankan adalah:

`Flutter FFI loads the packaged TDLib JSON C API`

Bukti hasil:

```text
tests=1 failures=0 skipped=0 errors=0
OK (1 test)
```

Matrix menunjukkan device axis `akita-34-en-portrait`, test selesai dalam
sekitar 46 detik, dan instrumentation result mencatat waktu 45.257 detik.
Logcat menunjukkan package aplikasi dan test terpasang serta proses
instrumentation berjalan. Tidak ditemukan crash atau ANR pada aplikasi
Crossgram. Video tersedia; screenshot terpisah tidak dihasilkan oleh matrix.

## Artefak hasil eksternal

Hasil disimpan di luar repository:

`F:\Temp\Crossgram-Firebase-Run49118199168\ftl-results-matrix-3sx5f1wmkyvcp\akita-34-en-portrait\`

Artefak:

- `instrumentation.results`
- `test_result_1.xml`
- `logcat`
- `video.mp4`

Laporan detail dengan checksum seluruh artefak berada di
`F:\Temp\Crossgram-Firebase-Run49118199168\FIREBASE_TEST_LAB_EXECUTION_REPORT.md`.

## Batasan

Hasil ini membuktikan pemasangan dan eksekusi instrumentation native-loader
TDLib pada satu perangkat fisik ARM64. Hasil ini **bukan** bukti Telegram
login, real-account message E2E, seluruh fitur aplikasi, release signing, atau
distribusi production.

## Catatan historis

Audit awal pada artifact lama run `49103156812` menyatakan FTL belum dijalankan
karena Flutter Engine ARM64 hilang dan instrumentation APK belum tersedia.
Pernyataan tersebut tetap benar untuk artifact lama itu, tetapi sudah
disupersede oleh artifact dan matrix yang tercantum pada laporan ini.
