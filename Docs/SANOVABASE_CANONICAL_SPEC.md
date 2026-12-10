# Sanovabase Telegram AI Communication — Spesifikasi Kanonis

**Status:** sumber keputusan kanonis untuk implementasi
**Baseline konsolidasi:** 29 November 2026
**Pembaruan keputusan terakhir:** 9 Desember 2026
**Sumber:** `SANOVABASE_PRODUCT_DECISIONS.md` dan `SANOVABASE_DECISION_AUDIT_2026-11-29.md`

Dokumen ini mengonsolidasikan keputusan Owner yang tersebar dan menggantikan
teks lama yang sudah superseded sebagai instruksi implementasi. Dokumen sumber
tetap dipertahankan sebagai rekam jejak. Bila dokumen ini belum memuat suatu
keputusan produk, jangan menganggapnya disetujui.

Untuk keputusan parity UI/UX Unigram yang mencakup visual, responsive layout,
interaksi, media, search, profile, Saved Messages, settings, dan acceptance
criteria, gunakan kontrak implementasi yang disetujui di
[`UNIGRAM_UI_UX_REFERENCE.md`](UNIGRAM_UI_UX_REFERENCE.md). Dokumen tersebut
merupakan lampiran kanonis untuk area UI/UX; perubahan pada target parity harus
memperbarui kontrak itu terlebih dahulu.

## 1. Status keputusan

- **OWNER APPROVED**: wajib dipertahankan; perubahan memerlukan keputusan Owner.
- **OWNER PROPOSED**: berasal dari Owner, tetapi belum boleh diperlakukan sebagai
  keputusan final bila statusnya belum disetujui eksplisit.
- **ENGINEERING DELEGATED**: implementer boleh menentukan detail teknis selama
  tidak mengubah kebijakan produk.
- **PRODUCTION GATE**: belum menghalangi pembangunan fondasi, tetapi harus selesai
  sebelum fitur terkait diaktifkan pada produksi.
- **DEFERRED**: di luar Phase 1 dan tidak boleh ikut diimplementasikan.

## 2. Scope produk — OWNER APPROVED

- Produk adalah **Sanovabase Telegram AI Communication**.
- Baseline komunikasi Phase 1 mendukung Telegram private chat (termasuk lawan
  bicara yang bukan kontak), basic groups, supergroups, dan channels yang dapat
  diakses akun Telegram pengguna.
- Baseline komunikasi mencakup daftar chat, membuka dan membaca percakapan,
  mengirim teks, mengelola pesan sesuai kemampuan akun Telegram, serta melihat
  dan mengirim foto, video, file, dan voice/audio yang didukung TDLib.
- Jenis chat dan izin Telegram menjadi sumber kebenaran. Aplikasi tidak membuat
  kebijakan akses baru atau melewati pembatasan Telegram; UI mengikuti kemampuan
  yang dilaporkan TDLib dan Telegram tetap menentukan hasil operasi.
- Fitur komunikasi dasar tetap tersedia tanpa AI, saat kuota habis, subscription
  tidak aktif, atau layanan AI mengalami gangguan.
- Produk adalah klien komunikasi Telegram dengan kemampuan AI terintegrasi,
  bukan chatbot, clone ChatGPT, multi-agent, atau automation percakapan kompleks.
- Kehadiran AI translation adalah pembeda produk. AI menjadi fungsi tambahan pada
  pengalaman chat dan bukan prasyarat untuk menggunakan komunikasi dasar.
- Aplikasi berorientasi foreground. Penerjemahan tidak harus berjalan saat
  aplikasi berada di background atau tertutup.
- Tidak ada daemon penerjemahan persisten atau background push translation.

## 3. Platform dan boundary arsitektur — OWNER APPROVED

- Client menggunakan **Flutter**.
- Target wajib: Android, iOS, Windows, dan macOS.
- Backend menggunakan **Python 3.14**.
- Telegram menggunakan **TDLib** melalui native bridge.
- TDLib berjalan pada perangkat pengguna.
- Database TDLib, auth session, dan auth key Telegram tetap lokal pada perangkat.
- Backend tidak pernah meminta atau menyimpan TDLib auth key, Telegram session
  string, OTP, password Telegram, atau database TDLib.
- `database_encryption_key` dibuat lokal, berbeda dari kredensial Telegram, dan
  disimpan di secure storage OS. Key yang sama digunakan kembali untuk database
  akun terkait selama sesi lokal dipertahankan.
- Kehilangan key dapat membuat database lokal tidak dapat dibuka dan dapat
  memerlukan autentikasi Telegram ulang.

Boundary modular:

1. **Sanovabase Core**: konfigurasi, identitas internal, lifecycle, kontrak umum,
   dan infrastruktur bersama; tidak bergantung pada Telegram atau provider AI.
2. **Shared AI Engine**: kontrak translation/STT dan adapter provider; tidak
   bergantung pada Telegram.
3. **Telegram Integration Layer**: kontrak Telegram dan adapter TDLib lokal.
4. **Telegram AI Communication**: product use case yang mengorkestrasi komponen.

## 4. Provider AI — OWNER APPROVED

- Provider awal adalah **Alibaba Cloud Model Studio**, region **Singapore**.
- Nama model, endpoint, provider STT, dan model STT berasal dari konfigurasi
  backend; tidak di-hardcode ke product layer atau Flutter.
- API key dan secret provider hanya berada pada backend environment/secret
  configuration dan tidak pernah dikirim ke Flutter.
- AI Engine harus provider-agnostic sehingga perubahan provider/model tidak
  mengharuskan perubahan product flow.
- Dukung sebanyak mungkin bahasa yang benar-benar didukung model terpilih di
  region Singapore; jangan mengklaim bahasa yang belum diverifikasi.

Production gates:

- Pilih dan uji model translation serta STT yang tersedia di Singapore.
- Verifikasi harga, bahasa aktual, endpoint, retention provider, serta
  kompatibilitas API/SDK dengan Python 3.14.

## 5. Bahasa dan isolasi per chat — OWNER APPROVED

- Ada bahasa target global/default.
- Setiap chat dapat memiliki override bahasa target sendiri.
- Perubahan Chat A tidak boleh mengubah Chat B.
- `Send Directly` tetap global pada Phase 1; default **OFF**.
- `Auto Translate Incoming`, target language, deteksi/perubahan bahasa, draft,
  context, request, cancellation, retry, dan state spesifik chat dikunci dengan
  identitas chat Telegram.
- Deteksi bahasa sumber harus kontekstual. Kata pendek umum, nama orang, brand,
  produk, istilah teknologi, dan kata serapan tidak boleh sendirian mengubah
  bahasa terdeteksi.
- Code-switching dibedakan dari penyebutan istilah asing.
- Perubahan bahasa yang kuat dan konsisten harus diberitahukan dan dikonfirmasi
  sebelum penggunaan konfigurasi bahasa baru yang pertama.
- Deteksi bahasa incoming tidak mengubah target outgoing secara diam-diam.
- Konteks beberapa pesan relevan boleh dipakai sementara dalam request aktif,
  tetapi hanya dari chat yang sama dan tidak disimpan sebagai memory permanen.

## 6. Outgoing text translation — OWNER APPROVED

- User menulis teks sumber dan memilih/menggunakan bahasa target.
- Default: terjemahan ditampilkan sebagai preview yang dapat diedit sebelum Send.
- Jika `Send Directly` global diaktifkan eksplisit, terjemahan final dapat dikirim
  langsung.
- AI tidak memilih penerima secara mandiri.
- Retranslate memperbarui draft yang sama.
- Kegagalan atau hasil kosong memblokir pengiriman.
- Teks sumber tidak pernah dikirim otomatis sebagai fallback.
- Teks hasil edit user menjadi payload final.
- **Displayed Translation == Final Outgoing Payload** harus dibuktikan dengan
  integration test pada payload TDLib aktual.

## 7. Incoming translation — OWNER APPROVED

- `Auto Translate Incoming` adalah konfigurasi per-chat.
- Untuk groups, supergroups, dan channels, auto translation tetap OFF sampai
  pengguna mengaktifkannya secara eksplisit pada chat tersebut. Penerjemahan
  manual tersedia untuk pesan yang dipilih.
- Konten pesan anggota lain hanya boleh dikirim ke layanan AI sebagai bagian dari
  tindakan translation yang diminta pengguna atau pengaturan per-chat yang
  diaktifkannya. Content lifecycle, no-retention, dan disclosure provider pada
  bagian Privacy tetap berlaku.
- Saat ON, pesan baru yang diterima ketika fitur aktif dan aplikasi berada dalam
  lifecycle yang didukung diterjemahkan otomatis.
- Saat OFF, tidak ada penerjemahan otomatis.
- Tidak ada history backfill.
- Manual `/translate` dengan reply ke pesan tertentu tetap tersedia.
- Hasil Auto Translate Incoming menjadi representasi lokal di blok pesan yang
  sama; tidak dikirim sebagai pesan Telegram baru.
- Translate manual dari menu konteks pesan membuka satu modal: pengguna memilih
  bahasa target yang dapat dicari, lalu hasil ditampilkan bersama teks asli di
  modal tersebut. Hasil manual tidak mengubah isi bubble atau preferensi bahasa
  chat, dan tidak dikirim sebagai pesan Telegram.

## 8. Voice Translation — OWNER APPROVED

- Phase 1 hanya mendukung STT lalu translation; tidak ada TTS atau audio-to-audio.
- MIC mengikuti pola press-and-hold; release menghentikan rekaman.
- Release tidak mengirim voice/audio ke Telegram.
- Audio diproses untuk STT lalu translation.
- UI menampilkan satu blok Voice Translation berisi transkripsi asli dan hasil
  terjemahan.
- Transkripsi hanya untuk pemeriksaan dan tidak menjadi payload Telegram.
- User dapat mengedit/retranslate hasil terjemahan pada draft yang sama.
- Hanya teks terjemahan final yang dikirim.
- Kegagalan STT/translation atau hasil kosong memblokir pengiriman.
- Satu aksi Voice Translation yang berhasil menghasilkan paling banyak satu pesan
  Telegram: teks terjemahan final. Audio asli dan transkripsi tidak dikirim.
- Voice Translation adalah fitur AI dan tetap hanya mengirim teks terjemahan final.
  Hal ini terpisah dari pesan voice/audio Telegram biasa, yang merupakan media
  komunikasi dan dapat dikirim atau diterima mengikuti permission Telegram.

## 9. Telegram-native experience — OWNER APPROVED

- UX harus terasa seperti menggunakan Telegram, bukan dashboard AI terpisah,
  tetapi tetap jelas bahwa aplikasi ini bukan aplikasi resmi Telegram.
- Pertahankan pola daftar chat, percakapan, bubble, composer, navigasi, dan
  interaksi familiar sejauh didukung TDLib/platform.
- Daftar dan header chat membedakan private chat, basic group, supergroup, dan
  channel. Pesan grup menampilkan identitas pengirim yang disediakan TDLib.
- Composer, Reply, Forward, Edit, Delete, dan pengiriman media tersedia sesuai
  capability/permission aktual untuk chat dan pesan. Aksi yang tidak diizinkan
  Telegram tidak ditawarkan sebagai aksi yang dapat dijalankan; keputusan akhir
  tetap berasal dari Telegram.
- Komunikasi dasar mendukung teks serta melihat/mengirim foto, video, file, dan
  voice/audio yang didukung TDLib. Jenis media yang belum didukung harus mendapat
  tampilan fallback yang jelas dan tidak boleh hilang tanpa penjelasan.
- Dukungan komunikasi untuk suatu jenis chat tidak otomatis berarti semua fitur
  AI didukung pada jenis tersebut. AI hanya bertindak sesuai setting dan aksi
  eksplisit pengguna.
- Original dan translation berada dalam satu message block; original di atas.
- Pending/error translation tampil di area translation tanpa merusak original.
- Satu Telegram message tetap satu identitas, bubble, status, dan representasi.
- Reply, Forward, Edit, Delete, Copy, dan Select Message dipertahankan sejauh
  didukung TDLib.
- Status sent/delivered/read bersumber dari TDLib, bukan status rekaan aplikasi.
- Update berulang, reconnect, sync, dan retry harus idempoten agar tidak membuat
  pesan, bubble, status, atau notification duplikat.
- Satu incoming message menghasilkan paling banyak satu notification yang dibuat
  Sanovabase. Sanovabase tidak menjamin perilaku aplikasi Telegram lain.
- Tema mengikuti preferensi Telegram bila dapat dibaca secara andal; bila tidak,
  gunakan system theme. Jangan mengklaim membaca setting Telegram jika tidak.
- Incoming media tidak dianalisis oleh AI pada Phase 1. Tidak ada OCR, image/video
  understanding, atau document understanding.

## 10. Identity, OIDC, dan device binding — OWNER APPROVED

- Tidak ada akun Sanovabase email/password terpisah.
- Identitas utama adalah akun Telegram yang diverifikasi.
- Satu instalasi menghubungkan satu akun Telegram.
- Satu akun Telegram hanya memiliki satu koneksi aplikasi Sanovabase aktif.
- Login pada perangkat baru menggantikan dan mencabut koneksi aplikasi lama.
- Hak subscription melekat pada akun Telegram terverifikasi, bukan perangkat.
- Backend tidak mempercayai Telegram User ID mentah dari client.
- Gunakan Telegram Login OIDC Authorization Code Flow dengan PKCE S256.
- Backend memvalidasi signature ID token menggunakan JWKS, issuer, audience,
  expiry, `state`, dan `nonce`.
- Client membandingkan identitas OIDC dengan akun TDLib lokal melalui `getMe`;
  mismatch menghentikan alur.
- Aplikasi membuat Device Key per instalasi. Private key berada di secure storage;
  public key didaftarkan ke backend dan diverifikasi dengan challenge-response.
- Backend menerbitkan internal access token berumur pendek dan refresh token yang
  dirotasi, terikat ke identitas Telegram terverifikasi serta Device Key.
- Onboarding client menyajikan autentikasi TDLib lokal dan Telegram Login OIDC
  sebagai satu alur berurutan: setelah sesi TDLib siap, OIDC langsung dimulai
  untuk menghubungkan identitas yang sama ke layanan Sanovabase. Jika OIDC
  dibatalkan atau gagal, komunikasi Telegram lokal tetap dapat digunakan dan
  koneksi backend dapat dicoba lagi dari aplikasi.
- Harus ada revocation, replay protection, dan proof-of-possession atau mekanisme
  setara.
- OIDC membuktikan kontrol akun, tetapi client termodifikasi masih dapat berbohong
  tentang `getMe`; jangan mengklaim perlindungan absolut.

Logout biasa mempertahankan database TDLib, auth session lokal, dan encryption
key. Unlink/Revoke berbeda dan bersifat destruktif.

## 11. Unlink/Revoke — OWNER APPROVED

- Unlink memerlukan peringatan dan konfirmasi eksplisit.
- Pembatalan tidak menghapus apa pun.
- Lokal: hapus database TDLib, auth session, encryption key, cache, dan data lokal
  akun; verifikasi hasil sebelum menyatakan sukses.
- Backend: hapus/revoke internal access/refresh token, device registration,
  device binding, dan relasi sesi aplikasi. Backend tidak memiliki TDLib session
  untuk dihapus.
- Operasi idempoten, melaporkan kegagalan parsial dengan jujur, dan mencegah
  identitas lama digunakan kembali.
- Audit minimal boleh menyimpan waktu, status, hasil lokal/backend, dan error
  non-sensitif; tidak boleh menyimpan secret atau konten.
- Riwayat invoice/payment tetap disimpan untuk administrasi dan audit.

## 12. Subscription dan katalog paket

### 12.1 OWNER APPROVED

- Model: fixed subscription + usage limits, dibayar di muka.
- Tidak ada per-request billing, credit internal, auto top-up, auto-renewal, atau
  biaya tambahan saat kuota habis.
- Durasi: 7 hari = 168 jam; 14 hari = 336 jam; 30 hari = 720 jam sejak aktivasi
  backend, bukan kalender atau jam client.
- Kuota berlaku total selama paket aktif tanpa reset harian.
- Sisa kuota berakhir bersama paket.
- Text dan STT memiliki ledger terpisah.
- Text quota: 80.000 / 160.000 / 320.000 karakter untuk 7 / 14 / 30 hari.
- STT quota: 60 / 120 / 240 menit untuk 7 / 14 / 30 hari.
- Maksimum request text: 4.000 karakter.
- Maksimum request STT: 3 menit.
- Backend menjadi sumber kebenaran subscription, expiry, quota, dan usage.
- User dapat melihat paket aktif, expiry, usage, remaining quota, dan paket antre.
- Paket baru yang dibeli ketika paket aktif masuk antrean; maksimum tiga paket
  menunggu di luar satu paket aktif.
- Penambahan antrean atomik; sistem tidak boleh menambah antrean subscription
  aktif di atas tiga slot.
- Jika pembayaran sudah sah dan final `COMPLETE` ketika tiga slot terisi, invoice
  tetap `COMPLETE` dan hak paket masuk `paid_waiting_capacity`, bukan gagal atau
  menjadi subscription antre keempat. Hak tersebut dipromosikan otomatis saat
  slot tersedia; urutan promosi FIFO berdasarkan waktu pembayaran, lalu ID stabil
  sebagai tie-breaker teknis.
- User dan Owner harus dapat melihat hak `paid_waiting_capacity`. State ini tidak
  memiliki `starts_at`/`ends_at` semu; waktu paket baru dihitung saat dipromosikan.
- Paket aktif tidak dapat upgrade/downgrade di tengah periode. Paket berikutnya
  boleh berbeda.
- Saat subscription kedaluwarsa, request AI baru ditolak; Telegram normal dan
  akses metadata akun/invoice tetap tersedia.
- Request yang diterima sah sebelum expiry atau sebelum quota habis boleh selesai.

### 12.2 OWNER PROPOSED

- Harga paket: USD 8 / 15 / 25 untuk 7 / 14 / 30 hari.
- Angka harga tidak boleh diubah oleh implementer dan tidak boleh diperlakukan
  sebagai harga produksi final sebelum kelayakan biaya dan status approval final
  dikonfirmasi pada tahap katalog/payment activation.

### 12.3 Free Trial — OWNER APPROVED; IMPLEMENTED LOCALLY

The Owner confirmed a seven-day Free Trial with aggregate caps equal to 50% of
the paid seven-day plan and strict daily/per-request limits. The backend must
remain the source of truth. See the [Free Trial policy](FREE_TRIAL_POLICY.md)
  for enrollment, expiry, permanent prior-use tracking, abuse controls, and the
  current verification status.

- Trial duration: seven days.
- Aggregate text quota: 40,000 source characters.
- Aggregate STT quota: 1,800 audio seconds.
- Daily ceilings: 15 text requests and 5 voice requests.
- Per-request ceilings: 1,500 text characters and 60 audio seconds.
- The daily ceilings and aggregate quotas apply simultaneously. Text and STT
  quotas remain separate.
- Daily request counters reset at 00:00 UTC. A newly accepted request counts
  once; admission failures do not count, and an idempotent retry does not count
  again. A provider failure without billable work releases aggregate usage but
  the accepted attempt still counts against that day's request ceiling.
- Voice translation uses both existing ledgers: processed audio seconds debit
  STT quota and transcript source characters debit text quota.
- Exhaustion is feature-specific: STT exhaustion blocks voice while text
  remains usable; text exhaustion blocks text and voice translation because
  voice translation also requires text quota. Expiry ends all trial access.
- AI requests require a backend-authorized active trial or paid entitlement;
  Telegram communication remains available when AI entitlement is inactive.
- Eligibility is tied to the verified Telegram account, not a device or
  installation. A prior trial-use marker is retained after expiry so reinstall
  or device changes do not grant a second trial.
- Trial state and use are keyed to the verified Telegram numeric user ID; no
  device/IP fingerprint or stronger identity check is required for eligibility.
- Paid entitlement takes priority while active. Trial quota is preserved, then
  automatically serves as fallback if still valid and usable after paid access
  ends.
- Requests served by paid entitlement do not consume Free Trial daily counters
  or aggregate quotas.
- The seven-day trial clock starts on the first accepted AI request, including
  when that request is served by a paid package. Paid use does not pause or
  extend the trial clock; fallback is available after paid access ends only if
  the trial is still within its seven-day period and has usable quota.

The existing paid-subscription behavior above remains unchanged. Free Trial is a
separate entitlement and must not be represented as a paid purchase or payment.

## 13. Actual usage, reservation, retry, dan cancellation — OWNER APPROVED

- Text usage berdasarkan jumlah karakter sumber aktual yang diproses.
- STT usage berdasarkan durasi audio aktual per detik, tanpa pembulatan ke menit.
- Client tidak menentukan usage.
- Gunakan reservation/settlement atomik agar request paralel tidak melewati quota.
- Provider failure tanpa billable processing tidak memotong quota.
- Jika provider melaporkan billable usage meski respons gagal, rekonsiliasi bukti
  provider sebelum settlement.
- Disconnect client setelah provider benar-benar memproses/billing tetap dihitung
  berdasarkan actual usage; status unknown harus direkonsiliasi, bukan ditebak.
- Pemakaian yang benar-benar terjadi sebelum cancellation tetap dihitung; bagian
  yang berhasil dihentikan tidak dihitung.
- Retry otomatis terbatas hanya boleh terjadi dalam lifecycle request aktif,
  sebelum cancellation/terminal failure, menggunakan data sementara di memori.
- Setelah terminal failure atau cancellation, konten dibuang. Retry manual membuat
  request baru.
- Cancellation menghentikan retry, menandai request cancelled, mencoba membatalkan
  provider bila didukung, dan menolak late result agar tidak tampil/dikirim.
- Telegram send dengan hasil tidak pasti wajib direkonsiliasi/idempoten; jangan
  blind resend.
- Fairness: limit per user dan global, queue pendek berbatas, backpressure, serta
  kegagalan satu user tidak boleh memblokir user lain.

## 14. Privacy dan No Content Retention — OWNER APPROVED

- Backend menerima hanya konten yang diperlukan untuk request aktif.
- Message, audio, transcription, prompt/context, dan translation result tidak
  disimpan permanen di backend Sanovabase.
- Konten sementara dibuang setelah success, terminal failure, timeout, atau
  cancellation.
- Konten tidak boleh masuk access log, error log, tracing, analytics, crash report,
  queue persisten, backup, atau cache persisten.
- TLS wajib antara Flutter-backend dan backend-provider.
- Metadata minimum yang boleh disimpan: identity/device session internal,
  subscription/quota ledger, invoice/payment, audit unlink, audit admin, dan
  metadata operasional non-konten.
- Logging tidak boleh memuat token, keys, OTP, wallet secrets, atau konten user.

Production gates:

- Verifikasi retention Alibaba dan disclosure/consent pengguna.
- Buktikan purge terhadap memory/temp files/cache/log/tracing/crash report/backup.
- Tetapkan retention metadata dan backup purge policy.

## 15. Crypto payment — OWNER APPROVED

- Aset: USDT, USDC, ETH, BTC, BNB.
- Network: BNB Smart Chain, Ethereum, Solana, Tron, Bitcoin, Polygon.
- Wallet owner disediakan Owner; aplikasi tidak membuat wallet.
- Alamat penerimaan dikelola per network. Satu alamat network dapat menerima
  beberapa aset/token kompatibel, tetapi backend tetap memvalidasi network,
  asset, token contract, address, amount, tx hash, dan finality secara tepat.
- UI hanya menampilkan kombinasi network/asset yang aktif dan terverifikasi.
- Invoice berlaku 30 menit; backend adalah sumber waktu dan UI menampilkan teks
  masa berlaku serta countdown.
- Invoice `EXPIRED` tidak menghanguskan pembayaran valid yang terlambat dideteksi;
  rekonsiliasi tetap dilakukan.
- Kurs diambil backend dari source configurable dan disimpan sebagai snapshot
  saat invoice dibuat. Invoice lama tidak berubah mengikuti kurs baru.
- Price source utama boleh memiliki fallback tervalidasi. Jika tidak ada harga
  valid, jangan menerbitkan invoice baru; invoice lama tetap dipantau.
- UI menampilkan nominal final yang harus ditransfer, termasuk perhitungan fee
  yang relevan. Detail rekonsiliasi tidak perlu memenuhi layar user.
- Underpayment atau overpayment berapa pun masuk manual review Owner; tidak ada
  automatic tolerance atau auto-activation.
- Paket otomatis aktif hanya setelah verifikasi server-side tepercaya menghasilkan
  status final persis `COMPLETE` dan semua atribut transaksi cocok.
- Pembayaran final yang kapasitas subscription-nya belum tersedia tetap berstatus
  `COMPLETE`; entitlement-nya disimpan sebagai `paid_waiting_capacity` dan
  dipromosikan otomatis tanpa melampaui tiga slot antrean subscription.
- Client, screenshot, callback tanpa autentikasi, atau simbol token saja bukan
  bukti pembayaran.
- Tx hash unik, tidak boleh membayar dua invoice. Aktivasi dan perubahan status
  atomik serta idempoten terhadap webhook/poll retry.
- Setiap network memakai aturan finality aktualnya; tidak ada satu angka konfirmasi
  universal.
- Manual activation hanya oleh Owner melalui Admin Bot, dengan konfirmasi dan
  audit; status verifikasi chain tetap terpisah dari keputusan manual.

Production gates:

- Provider/RPC/indexer dan fallback per network.
- Contract/asset identifier, wallet address, dan kombinasi aktif per network.
- Price source, market pair, staleness, spread/markup, dan fallback.
- Fee calculation per network/wallet/exchange.
- Reorg/uncertain transaction handling dan inactive address handling.

## 16. Refund — OWNER APPROVED sebagian

- Refund tidak otomatis dan selalu diperiksa Owner.
- Pengajuan harus memiliki alasan dan bukti; pengajuan tidak berarti disetujui.
- Pengajuan setelah paket/benefit seluruhnya habis atau periode berakhir tidak
  memenuhi syarat.
- Kanal resmi: tombol Telegram menuju `https://t.me/Sanjidewe` dan tombol email
  menuju `mailto:founder@sanovabase.com`. Username tidak ditampilkan sebagai teks
  biasa sesuai keputusan UI.
- Sistem mencatat status administratif non-konten.

Production gate: bukti minimum, deadline pengajuan, metode refund, network fee,
dan dampak refund pada paket aktif/antrean harus ditetapkan sebelum terms lengkap
dipublikasikan.

## 17. Admin Bot — OWNER APPROVED

- Satu-satunya admin interface adalah Telegram Bot; tidak ada Admin Web Panel.
- Phase awal hanya satu Owner; tidak ada operator/admin tambahan.
- Bootstrap Owner menggunakan Telegram numeric user ID yang dikonfigurasi backend;
  tidak ada first-user auto-admin.
- Bot hanya menerima command admin dari private chat.
- Authorization berdasarkan numeric user ID dari update Telegram tepercaya, bukan
  username atau input bebas.
- Bot token dan webhook secret hanya di backend secret configuration.
- Setiap action diverifikasi backend; high-risk action memerlukan konfirmasi.
- Financial/destructive action idempoten dan memiliki audit sebelum/after yang
  aman serta hasil aktual.
- Bot tidak boleh mengakses konten chat/translation user atau meminta seed phrase,
  private key, password, OTP, TDLib session, atau provider secret.
- Scope operasional: ringkasan, user metadata, subscription/quota, invoice/payment,
  wallet configuration, manual review/activation, support case non-konten,
  provider health, limits, audit, dan notification Owner.
- Mekanisme recovery terenkripsi melalui repository bersifat pasca-live dan tidak
  menjadi blocker pengembangan atau launch. Password recovery tidak disimpan.

## 18. Deferred dari Phase 1

- TTS dan audio-to-audio.
- Background translation saat aplikasi tertutup/background.
- Persistent conversation memory.
- Chatbot/ChatGPT clone, multi-agent, complex automation.
- Manajemen forum topics yang kompleks, polls/quizzes, calls, stories, dan fitur
  Telegram lanjutan lain di luar baseline komunikasi dan media yang disetujui.
- Telegram Bot API sebagai jalur produk client; Admin Bot tetap approved.
- Cross-product permission system.
- OCR, image/video/document understanding.
- Redis, Kafka, atau infrastruktur tambahan tanpa kebutuhan terukur.

## 19. Engineering delegated decisions

Implementer boleh menetapkan dan wajib menguji:

- Struktur package, internal API, state management, schema/index/database migration.
- TDLib native bridge detail, event threading, lifecycle, dan packaging per OS.
- Unicode character-count definition dan audio duration source.
- Atomic quota reservation/settlement dan reconciliation state machine.
- Idempotency keys, send reconciliation, deduplication, queue/backpressure.
- Retry class/backoff dan timeout awal yang aman untuk development, dengan nilai
  produksi divalidasi melalui test/provider limits.
- Redacted structured logging, metrics non-konten, error taxonomy.
- Internal provider adapters, test doubles, contract tests, dan CI.
- Caption teks yang tersedia sebagai field text boleh diperlakukan sebagai teks
  tanpa mengirim media ke AI; dukungan harus diuji dan didokumentasikan.
- Definisi pesan baru saat kembali foreground harus mencegah backfill dan loss.

## 20. Owner decisions yang masih benar-benar diperlukan pada fase terkait

Tidak ada keputusan Owner yang menghalangi repository foundation. Keputusan berikut
baru menjadi blocker saat fitur terkait akan diaktifkan/publikasikan:

1. Status final harga produksi bila proposal USD 8/15/25 belum disahkan eksplisit.
2. Provider/model translation dan STT final setelah bukti biaya/kemampuan disajikan.
3. Kombinasi asset/network yang aktif dan wallet address Owner aktual.
4. Kebijakan refund lengkap sebelum dipublikasikan.
5. Privacy disclosure/consent final setelah retention provider diverifikasi.
6. Perubahan scope, policy, pricing, quota, atau UX material di luar dokumen ini.

Detail SDK, schema, queue, retry, token format, dan tooling adalah keputusan teknis,
bukan pertanyaan Owner, selama tidak mengubah kebijakan di atas.

## 21. Acceptance invariants

- Satu Telegram message tampil satu kali; tidak ada duplicate bubble/status/notif.
- Chat A tidak pernah memengaruhi state, context, draft, atau request Chat B.
- Displayed final translation identik dengan payload TDLib.
- Voice Translation tidak pernah mengirim audio/transcription source.
- Backend tidak memiliki Telegram/TDLib session.
- Content request tidak tersimpan setelah lifecycle terminal.
- Quota settlement atomik dan berdasarkan actual usage yang dapat dibuktikan.
- Satu account hanya memiliki satu active Sanovabase device connection.
- Payment tidak mengaktifkan paket tanpa valid `COMPLETE` atau manual Owner action.
- Semua secret hanya berada pada boundary yang disetujui dan tidak masuk log/Git.

## 22. Change control

Perubahan terhadap bagian OWNER APPROVED harus dicatat dengan tanggal, sumber
keputusan Owner, keputusan yang digantikan, dan dampak implementasi. Jangan
menambahkan appendix keputusan baru setelah penanda akhir; perbarui bagian kanonis
yang tepat dan change log.

## 23. Change log

- **6 December 2026 — Owner-approved product scope update:** Owner memperluas
  baseline komunikasi Phase 1 dari private-chat-only menjadi private chat, basic
  group, supergroup, dan channel. Owner juga menyetujui melihat/mengirim foto,
  video, file, dan voice/audio yang didukung TDLib. Telegram tetap menjadi sumber
  kebenaran untuk jenis chat, kebijakan, dan permission akun. Perubahan ini
  menggantikan batas scope sebelumnya pada Bagian 2 dan item Groups/supergroups/
  channels pada Bagian 18; dokumen `SANOVABASE_PRODUCT_DECISIONS.md` tetap
  dipertahankan sebagai rekam historis dan tidak diubah.

---

**Akhir spesifikasi kanonis.**
