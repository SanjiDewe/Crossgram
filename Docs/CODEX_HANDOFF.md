# Codex Handoff Checkpoint

Tanggal: 2026-12-03 (Asia/Jakarta)

Checkpoint ini mencatat implementation development lokal terbaru. Tidak ada
push; checkpoint hanya boleh diamankan dengan commit lokal.

## 1. Pekerjaan selesai dan bukti

- Backend, migration PostgreSQL, provider-neutral AI boundary, payment state
  machine, entitlement `paid_waiting_capacity`, maintenance/promotion, dan Admin
  Bot core tersedia.
- Concrete `TdJsonTelegramClient` menangani TDLib authorization, event receiver,
  private-chat loading, identity, sender, dan safe-send reconciliation.
- Entrypoint default mengomposisikan runtime nyata dari konfigurasi `dart-define`:
  secure TDLib encryption key, application-support directories, TDLib client,
  authorization UI, browser/deep-link, recorder, backend transport, dan app UI.
- Chat UI menghubungkan plain send, outgoing preview/edit/direct send, incoming
  manual/auto translation, cancellation, Voice Translation text-only send,
  per-chat settings, backend OIDC login, subscription, payment history, dan
  pembuatan invoice dari pilihan backend yang terverifikasi.
- Backend menyediakan katalog plan/route payment terautentikasi dan fail-closed;
  Flutter menampilkan expected amount, fee, jumlah transfer final, alamat,
  token/asset identifier, dan countdown 30 menit dari invoice authoritative.
- Tombol support/refund membuka kanal Telegram dan email yang disetujui Owner.
- Admin Bot menambah `/help`, `/users`, `/user`, `/invoice`, dan `/audit` untuk
  metadata operasional berbatas. Command tidak menampilkan konten user atau
  secret provider dan tetap Owner-only/private-chat.
- Admin Bot kini memiliki workflow support case metadata-only: `/cases`, `/case`,
  `/case_new`, `/case_status`, `/case_note`, `/case_action`, dan
  `/case_outcome`, dengan status, catatan, tindakan, serta hasil tersimpan dan
  diaudit tanpa menyimpan isi chat/audio/transkripsi.
- TDLib message lifecycle kini mempertahankan identitas final dari
  `updateMessageSendSucceeded`, status sending/sent/failed/read dari update
  Telegram, edit/delete update, dan proyeksi history synchronized.
- Concrete TDLib adapter kini menyediakan reply, edit, delete, forward, dan
  bounded text-history loading; UI menyediakan message actions serta status
  pesan yang bersumber dari TDLib.
- Preferences global/per-chat dipersistensikan melalui secure storage dengan
  validasi envelope dan write read-back verification.
- Runtime tetap mempublikasikan akun/chat TDLib ketika backend metadata gagal,
  aman saat connection `ready` mendahului account hydration, dan menemukan
  private chat baru dari live message.
- Provider tidak di-hardcode ke Alibaba pada core/client composition. Adapter
  Alibaba tetap dipilih melalui konfigurasi backend.
- Flutter SDK `.tools` tetap lokal dan ignored. Tidak ada push.

## 2. File berubah

Kelompok perubahan checkpoint 2026-12-03 ini:

- `src/sanovabase/payment/contracts.py`, `src/sanovabase/api/auth_runtime.py`, dan
  `src/sanovabase/api/payment_routes.py` — provider-neutral route catalog dan
  endpoint payment options.
- `src/sanovabase/api/admin_bot_routes.py` — metadata user/invoice/audit Owner.
- `apps/client/lib/src/features/payment/` — backend options API dan purchase UI.
- `apps/client/lib/src/app/`, `features/chat/`, dan
  `features/translation/presentation/` — wiring purchase serta support.
- `tests/test_payment_api.py`, `tests/test_admin_bot_api.py`, dan test Flutter
  terkait payment/support/composition.
- `src/sanovabase/db/models.py` dan
  `migrations/versions/20261203_0009_support_cases.py` — persistence support
  case metadata.
- `tests/test_admin_bot_api.py` — test workflow support case dan audit.
- Audit development, roadmap, dan handoff ini.

## 3. Pekerjaan sedang berlangsung / status terakhir

Implementation internal yang dapat diselesaikan tanpa menebak konfigurasi
production sudah terhubung. Katalog route payment tetap kosong/fail-closed sampai
provider production diberikan; native TDLib tetap menunggu artefak resmi. Workflow
support case metadata-only sudah terhubung dan diverifikasi dengan test backend
terarah.

## 4. Blocker aktual

- Library official TDLib belum tersedia pada package Flutter sebagai
  `tdjson.dll`, `libtdjson.so`, atau artefak Darwin/iOS. Akibatnya runtime native
  nyata belum dapat dimuat dan diuji end-to-end dari executable.
- Adapter payment production belum boleh diaktifkan tanpa keputusan/config Owner:
  pasangan network/asset aktif, wallet penerima, token contract, price source,
  RPC/indexer/provider, fee, dan finality. Core tetap provider-neutral.
- OIDC dan Admin Bot memerlukan registration, token/secret, webhook HTTPS, dan
  validasi live production. Generic adapter dan contract tests sudah ada.
- PostgreSQL 17 terpasang, tetapi service `postgresql-x64-17` berstatus `Stopped`
  dan tidak ada listener port 5432. Dua integration test database tidak dapat
  masuk setup sampai service dijalankan. Codex tidak mengubah service sistem.
- Traceback pertama sebelum sanitasi sempat menampilkan credential database dari
  environment lokal. Jangan salin nilainya ke repo/log; rotasi credential lokal
  tersebut sebelum dipakai kembali.
- Ketiadaan perangkat Android/iOS/macOS dan belum adanya device E2E bukan blocker
  implementasi development; itu gate integrasi/release terpisah.

## 5. Test yang sudah dijalankan

- `flutter analyze --no-pub` — PASS, `No issues found` setelah perubahan terbaru.
- Full Flutter suite terbaru — 154 PASS, termasuk purchase flow, support,
  hydration failure, payment metadata, new-chat discovery, persistence, dan
  cancellation.
- Targeted Flutter TDLib/runtime/UI verification setelah message/history batch —
  32 PASS; `flutter analyze --no-pub` PASS.
- Backend `pytest -q` — 197 PASS, 2 SKIPPED.
- Ketika `SANOVABASE_RUN_POSTGRES_TESTS=1` diaktifkan, 2 ERROR pada setup karena
  PostgreSQL lokal tidak dapat dihubungi. Harness kini fail dalam sekitar 5 detik
  dengan error tersanitasi dan tidak mencetak parameter koneksi.
- Ruff pada file backend yang diubah — PASS. Mypy — PASS, 46 source files.
- `uv run pytest -q tests/test_admin_bot_api.py` — 17 PASS, termasuk workflow
  support case metadata-only dan audit perubahan.

## 6. Test belum dijalankan / belum terbukti

- Native TDLib load/login/live update/send/reconciliation dengan library resmi.
- Dua PostgreSQL concurrency integration tests setelah service lokal aktif.
- Live Telegram OIDC, chain/payment provider, dan Admin Bot webhook/delivery.
- Device/package E2E Android, Windows, iOS, dan macOS.

## 7. Langkah berikutnya paling penting

Sediakan keputusan/config payment production (network/asset, wallet, contract,
price/fee source, RPC/indexer, finality) sebelum concrete provider diaktifkan.
Secara terpisah, sediakan artefak TDLib resmi untuk native symbol/package test.

## 8. Perintah melanjutkan

```powershell
Set-Location 'F:\Telegram Core'
git status --short --branch
git log -3 --oneline
git show --stat --oneline HEAD
uv run pytest -q
Push-Location 'apps/client'; & '..\..\.tools\flutter\bin\flutter.bat' analyze --no-pub; Pop-Location
```

Jangan push tanpa instruksi Owner.
