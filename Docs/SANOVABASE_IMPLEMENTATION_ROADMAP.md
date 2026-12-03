# Sanovabase — Implementation Roadmap dan Dependency Map

**Tanggal:** 29 November 2026
**Dasar:** `SANOVABASE_CANONICAL_SPEC.md`

## 1. Kondisi repository aktual

- Git telah diinisialisasi pada branch `main`; checkpoint implementation disimpan
  sebagai commit lokal dan tidak dipush tanpa instruksi Owner.
- Python 3.14 backend memiliki lockfile, CI, FastAPI shell, metadata schema,
  Alembic migration, OIDC/device/token services, quota ledger, dan AI provider
  contracts dengan automated tests.
- Flutter shell dan Dart domain/application ports tersedia untuk secure storage,
  per-chat preferences, outgoing/incoming translation, idempotent message
  projection, authenticated backend translation transport, dan TDLib boundary.
  Device-key request signer, exchange/challenge enrollment client, dan PKCE login
  coordinator sudah tersedia. Refresh rotation dan logout client juga sudah
  tersedia. Unlink/Revoke backend-first mencabut device/token family, lalu Flutter
  menghapus TDLib state dan seluruh secret setelah konfirmasi eksplisit serta
  melaporkan kegagalan parsial. Browser/deep-link, concrete TDLib adapter,
  authorization UI, recorder, dan runtime bootstrap sudah dikomposisikan.
- Flutter SDK tetap lokal di `.tools/` dan diabaikan Git.
- Android SDK dan Windows Developer Mode sudah tersedia; APK debug berhasil
  dibangun. Visual Studio C++/ATL sudah terverifikasi. Apple build tetap memerlukan
  macOS/Xcode/hosted Mac serta perangkat nyata.
- Alibaba translation dan STT sudah diuji live melalui adapter aktual. Telegram
  OIDC dan payment network belum diklaim tervalidasi.

## 2. Target struktur

```text
apps/
  client/                    Flutter app
  admin_bot/                 Python Telegram Admin Bot entrypoint
services/
  api/                       Python 3.14 FastAPI application
packages/
  flutter/
    sanovabase_core/
    sanovabase_ai_client/
    sanovabase_telegram/
    sanovabase_tdlib_bridge/
  python/
    sanovabase_core/
    sanovabase_ai/
    sanovabase_identity/
    sanovabase_subscription/
    sanovabase_payment/
    sanovabase_admin/
Docs/
tests/
  contract/
  integration/
  security/
```

Package hanya dibuat ketika fase yang menggunakannya dimulai; struktur di atas
adalah dependency boundary, bukan perintah membuat package kosong berlebihan.

## 3. Dependency direction

```text
Flutter product UI
  -> Dart domain contracts
  -> TDLib bridge interface
  -> native platform adapter -> local TDLib
  -> backend API client

Backend API
  -> core/config/security
  -> identity/device binding
  -> subscription/quota ledger
  -> AI application service -> provider port -> Alibaba adapter
  -> payment application service -> chain/price adapters

Admin Bot
  -> backend application services
  -> never reads user content
```

Invariants:

- Core tidak mengimpor Telegram atau Alibaba implementation.
- Product layer tidak mengimpor SDK Alibaba.
- Backend tidak mengimpor atau menyimpan TDLib session.
- Payment adapters tidak boleh mengaktifkan paket langsung tanpa application
  service yang menegakkan idempotency dan audit.

## 4. Fase implementasi dan gates

### Phase 0 — selesai setelah verifikasi dokumen

- Konsolidasi keputusan menjadi spesifikasi kanonis.
- Pisahkan owner-approved, owner-proposed, engineering-delegated, production gate,
  dan deferred scope.
- Rekonsiliasi konflik audit tanpa mengarang keputusan baru.
- Buat roadmap dan dependency map.

Gate: pemeriksaan bahwa keputusan superseded tidak dibawa ke spesifikasi kanonis.

### Phase 1 — repository dan architecture foundation

- Inisialisasi Git dan ignore rules aman.
- Verifikasi toolchain Flutter/Dart, Python 3.14, native build tools Windows/Android.
- Buat manifest backend dan Flutter shell minimal.
- Dokumentasikan architecture decision records untuk monorepo, database, TDLib
  bridge, token/device binding, dan no-content-retention boundary.
- Buat CI awal untuk lint, unit test, secret scan, dan build target yang tersedia.
- Apple workflow disiapkan tetapi tidak diklaim tervalidasi tanpa macOS/device.

Gate: clean build/test skeleton dan tidak ada secret.

### Phase 2 — core foundation

- Backend configuration dan redacted logging.
- Database/migration untuk metadata non-konten.
- Identity/OIDC/device-key contract dan token lifecycle.
- Atomic single-active-device replacement.
- Flutter secure storage abstraction.
- TDLib bridge spike Android dan Windows; buat interface yang juga dapat dipenuhi
  iOS/macOS tanpa mengubah product layer.
- Provider abstraction dan Alibaba contract test harness.

Gate: auth/device tests, secure-storage tests, no backend TDLib secret, provider
contract test, TDLib send/receive spike pada perangkat tersedia.

Status saat ini: seluruh item non-native di atas memiliki foundation dan unit/
contract tests. TDLib interface dan ADR selesai; spike Android dapat dimulai tetapi
runtime memerlukan perangkat/emulator, sedangkan Windows menunggu Visual Studio
C++. Dart FFI sudah memakai current process-wide TDLib JSON C API dan request
correlation router sudah diuji; build native resmi Android menunggu environment
Unix dengan `gperf`, `make`, dan `php`. Adapter Alibaba translation dan STT
terisolasi di lapisan provider dan sudah
diuji live. Load, biaya, retention provider, dan usage evidence produksi tetap
production gates.

PostgreSQL development kini berada di migration head `20261203_0009`. Validasi
concurrency sebelumnya membuktikan partial unique index single active device dan
row locking quota reservation pada schema test terisolasi. Setelah migration
`0009`, rerun pada PostgreSQL lokal belum dapat dibuktikan karena service lokal
tidak berjalan; test berhenti di setup tanpa mengubah schema produksi.

### Phase 3 — core product

- Telegram-native chat list/chat UI dan idempotent update reducer.
- Per-chat settings/state isolation.
- Outgoing preview/edit/send-directly.
- Incoming auto/manual translation tanpa backfill.
- Voice record -> STT -> translation -> text-only send.
- Context isolation, cancel/retry, request reconciliation.
- Quota reservation/actual settlement dan subscription enforcement.

Gate: payload equality, no voice send, no fallback source text, cross-chat
isolation, dedupe, actual usage, cancel/late-result tests.

Status saat ini: outgoing preview/edit/send-directly dan incoming auto/manual
application state telah diimplementasikan dengan test. Incoming flow membedakan
update live dari history/reconnect, mencegah backfill/replay, dan menyimpan hasil
pada projection pesan lokal yang sama. Client translation adapter telah mengikat
kontrak request/cancel backend, DPoP authorization boundary, HTTPS-only production
origin, dan safe error metadata. Device-key signer Ed25519 menghasilkan proof JWT
yang kompatibel byte-for-byte dengan Python/PyJWT backend. Device enrollment
client membuat key, menandatangani challenge backend, dan menyimpan key/token
secara fail-closed. PKCE coordinator membuat verifier/challenge, memvalidasi state,
redirect, expiry, denial, dan callback replay. Browser/deep-link adapter,
authorization UI, secure TDLib key bootstrap, runtime composition, dan integrasi
chat UI kini tersedia. Library TDLib resmi tetap harus dipaketkan per platform
agar executable dapat memuat symbol native. Kontrak `live` vs `synchronized`
dipenuhi adapter. Kontrak send kini membedakan hasil
`sent`, `confirmedNotSent`, dan `unknown`; text/voice tidak melakukan blind resend
dan merekonsiliasi chat + idempotency key lebih dulu. Adapter TDLib native wajib
mengimplementasikan lookup tersebut sebelum integration gate dinyatakan lulus.

Identity exchange kini mengembalikan Telegram numeric user ID yang berasal dari
OIDC terverifikasi. Client wajib mencocokkannya dengan `TDLib getMe` sebelum
device challenge diselesaikan; ID mentah dari Flutter tidak menjadi bukti backend.

Voice Translation application state kini mencakup press/release recording,
processing, preview transcript + translation, edit, send-text-only, cancellation,
late-result suppression, dan isolasi per-chat. HTTP boundary menerima audio
transient dan hanya mempercayai format/durasi dari backend-owned audio probe.
Native recorder adapter memakai PCM16 stream in-memory dan menghasilkan WAV tanpa
content file; plugin Android sudah berhasil dikompilasi, tetapi microphone nyata
belum diuji tanpa perangkat. Concrete WAV/PCM audio probe sudah di-inject pada
runtime dan menurunkan format, sample rate, serta durasi dari byte audio backend.
Adapter STT `qwen-audio-3.1-asr-flash` sudah lolos mock contract dan uji live; core
tetap provider-neutral. Backend orchestration sudah mereservasi dan
menyelesaikan `stt_seconds` serta `text_characters` secara terpisah berdasarkan
bukti pemakaian aktual. Text dan voice memakai shared process-local admission
controller dengan limit global/per-user, queue berbatas, timeout, dan fairness;
angka produksi serta koordinasi deployment multi-process tetap harus divalidasi
melalui load test/provider limits.

Flutter presentation kini state-driven: default app mem-bootstrap adapter nyata
dan fail-closed bila konfigurasi/library native tidak tersedia. Local projection
menampilkan chat list, connection state, subscription badge, dan message bubbles.
Original+translation berada pada satu bubble/message identity; offline mode
menonaktifkan MIC, translation, dan send controls. Presentation menghubungkan
send biasa, translate-before-send, manual incoming translation, cancellation,
Voice Translation, per-chat preferences, backend login, subscription, dan
payment history ke composition root default.

### Phase 4 — business dan operations

- Paket/queue/subscription lifecycle.
- Invoice state machine dan price/chain adapter ports.
- Network activation hanya setelah provider/address/contract production gates.
- Owner-only Admin Bot, audit, manual payment review/activation, serta support
  case metadata workflow untuk status, catatan, tindakan, dan hasil.

Gate: webhook auth, idempotent COMPLETE, tx hash uniqueness, queue max, manual
confirmation, audit redaction.

Status saat ini: katalog entitlement approved tersedia tanpa mengunci harga yang
masih proposed. Service menerima hanya referensi pembelian yang sudah diverifikasi,
idempoten terhadap referensi tersebut, mengaktifkan paket pertama atau menambahkan
maksimum tiga paket antre, lalu mempromosikan antrean secara atomik setelah expiry.
Endpoint metadata DPoP menampilkan paket aktif, expiry, quota, remaining, dan
antrean. Pembayaran `COMPLETE` saat kapasitas penuh kini menghasilkan entitlement
`paid_waiting_capacity` di luar tiga slot dan dipromosikan otomatis secara FIFO;
endpoint dan Flutter client menampilkan state tersebut serta memvalidasi arithmetic
quota dan urutan antrean secara fail-closed. Backend subscription maintenance
loop menjalankan expiry, aktivasi queue, dan
promosi paid-capacity dalam transaksi per-user serta batch berbatas, sehingga
promosi tidak bergantung pada pembukaan layar subscription. Owned payment-history endpoint serta
Flutter invoice screen menampilkan snapshot, transaction reference, entitlement
state, dan countdown berbasis server. Invoice issuance menerima hanya verified
quote dari provider backend, fail-closed ketika provider tidak dikonfigurasi,
menolak queue penuh sebelum pembayaran, dan idempoten terhadap request key.
Endpoint route catalog DPoP dan Flutter purchase flow hanya menampilkan plan
approved serta kombinasi network/asset dari provider terverifikasi; invoice UI
menampilkan expected amount, fee, jumlah transfer final, alamat, asset identifier,
dan countdown tanpa meng-hardcode provider.
Metadata invoice/transaction/verification dan strict evidence
evaluator tersedia: hanya `COMPLETE` final dengan exact identity/amount mengaktifkan
subscription secara atomik; late payment tetap direkonsiliasi, tx hash unik, dan
under/overpayment masuk manual review. Expiry worker menandai pending invoice tanpa
menghentikan pemantauan. Owner-only admin core memerlukan numeric Owner ID,
private chat, one-time confirmation, dan audit untuk manual activation; completion
mode chain/manual tetap terpisah. Reconciliation core untuk transaction hash yang
sudah dikenal dan Owner-only operational trigger sudah tersedia; core hanya
menerima final evidence dari provider tepercaya dan fail-closed saat provider tidak
ada. Admin Bot read-only mencakup daftar/detail user, subscription/quota, invoice
dan verification metadata, antrean paid-capacity, serta audit berbatas; support
client membuka kanal Telegram/email yang disetujui. Concrete
route/wallet/price/fee provider, chain verification adapter, serta
transaction discovery/webhook belum diimplementasikan karena konfigurasi produksi
belum tersedia. Telegram Bot webhook dan
outbound transport telah memiliki mock contract tests, tetapi token, webhook HTTPS,
Telegram delivery, dan command flow live belum dikonfigurasi atau diklaim tervalidasi.
Webhook receipt menyimpan hanya update ID, actor, command name, status, dan waktu;
retry update tidak mengulang balasan, confirmation, atau aksi finansial.

### Phase 5 — integration dan security

- End-to-end Telegram auth/device replacement.
- Concurrent user/chat isolation dan load tests.
- No-content-retention and secret leakage tests.
- Payment reconciliation/finality tests pada sandbox/test environment yang sah.
- Failure injection untuk provider, network, timeout, cancellation, reconnect.

### Phase 6 — release readiness

- Android/Windows real-device/package validation.
- Hosted Mac/CI, TestFlight, iPhone nyata, dan macOS nyata untuk Apple validation.
- Production configuration review dan documented blockers.
- Tidak ada production-ready claim sampai seluruh platform dan external provider
  gates memiliki bukti aktual.

## 5. Early-risk spikes

Urutan risiko yang harus diuji lebih awal:

1. Reproducible TDLib native binary/bridge pada Android dan Windows, lalu Apple.
2. Telegram OIDC availability dan callback behavior pada empat platform.
3. Secure storage dan destructive unlink lifecycle.
4. Provider usage evidence untuk actual quota settlement/cancellation.
5. No-content-retention pada logging, tracing, temp files, dan failure paths.
6. Idempotent TDLib update/send reconciliation.
7. Atomic single-device replacement saat perangkat lama offline.

## 6. External dependencies yang belum boleh dianggap selesai

- Telegram API credentials dan OIDC registration/configuration.
- Alibaba Model Studio credentials/model availability Singapore.
- Apple signing account, hosted Mac, TestFlight, dan perangkat Apple nyata.
- Blockchain/RPC/indexer, price source, wallet addresses, token contracts.
- Telegram Admin Bot token dan Owner numeric user ID.

Semua external dependency harus berada di environment/secret manager dan memiliki
test mode atau adapter boundary. Tidak ada secret contoh yang tampak nyata.

## 7. Reporting template per fase

Setiap fase melaporkan:

1. Tujuan.
2. Pekerjaan selesai.
3. File berubah.
4. Test yang dijalankan.
5. Hasil aktual.
6. Masalah dan blocker.
7. Keputusan teknis.
8. Owner decision yang benar-benar diperlukan.
9. Pekerjaan berikutnya.
