# SANOVABASE — FINAL AUDIT PRODUCT DECISIONS

> **Historical audit, written in Indonesian.** Its findings and consolidation
> recommendation apply to the source documents as they existed on 29 November
> 2026. The canonical specification now supersedes its action list. See
> [`SANOVABASE_CANONICAL_SPEC.md`](SANOVABASE_CANONICAL_SPEC.md) for current
> product decisions. This record is preserved for traceability.

**Tanggal audit:** 29 November 2026
**Sumber yang diaudit:** `SANOVABASE_PRODUCT_DECISIONS.md`
**Versi sumber saat audit:** 1.211 baris; 90.613 byte
**Ruang lingkup:** konsistensi keputusan produk, status approved/open, kelengkapan handoff implementasi, dan keterbacaan dokumen sebagai single source of truth.
**Bukan ruang lingkup:** audit source code, validasi langsung API Telegram/TDLib/Alibaba, pengujian provider blockchain, atau audit keamanan implementasi.

---

## 1. Kesimpulan eksekutif

**Keputusan produk Sanovabase sudah cukup matang untuk mulai masuk tahap implementasi bertahap. Namun, dokumen saat ini belum aman dijadikan satu-satunya instruksi Codex tanpa konsolidasi.**

Masalah utamanya bukan kekurangan keputusan baru. Masalahnya adalah keputusan terbaru ditambahkan di bagian paling bawah, sedangkan pernyataan lama yang sudah digantikan masih tertinggal di bagian utama. Akibatnya, satu file memuat aturan yang saling bertentangan.

**Rekomendasi audit:**
1. Jangan meminta Owner mengulang keputusan yang sudah disetujui.
2. Bersihkan dokumen menjadi satu versi kanonis: pindahkan keputusan terbaru ke bagian yang tepat dan hapus/ubah pernyataan lama yang sudah superseded.
3. Pisahkan dengan tegas: keputusan produk Owner, keputusan teknis yang boleh ditetapkan engineer, dan hal yang benar-benar membutuhkan persetujuan Owner.
4. Setelah konsolidasi, Codex dapat mulai implementasi bertahap. Detail provider, kredensial, nilai limit hasil load test, dan kesiapan produksi dapat diselesaikan pada tahap terkait; tidak semuanya harus menjadi blocker untuk membuat fondasi aplikasi.

---

## 2. Temuan kritis — harus dibersihkan sebelum handoff Codex

### A-01 — Aturan kuota masih saling bertentangan

**Lokasi sumber:**
- Bagian 13.1, baris 445–450.
- Bagian 13.4–13.5, baris 494–519.
- Keputusan terbaru, baris 533–565 dan 1050–1065.

**Masalah:**
- Bagian 13.1 masih menyebut AI berhenti sampai “reset berikutnya” dan UI menampilkan “waktu reset berikutnya”.
- Bagian 13.5 masih menyatakan angka kuota, definisi paket, dan jadwal reset belum diputuskan.
- Bagian lain sudah menetapkan kuota total per masa paket, tanpa reset harian; sisa kuota berakhir saat paket kedaluwarsa.
- Nilai kuota, batas per request, dan masa aktif sudah tercatat pada bagian yang lebih baru.
- Aturan terbaru juga menyatakan request yang telah diterima sebelum kuota habis harus diselesaikan, kemudian hanya layanan AI yang kuotanya habis yang dihentikan. Aplikasi dan fungsi Telegram biasa tetap berjalan.

**Keputusan yang sudah ada dan harus menjadi sumber kanonis:**
- Text Translation: 80.000 / 160.000 / 320.000 karakter untuk paket 7 / 14 / 30 hari.
- STT: 60 / 120 / 240 menit untuk paket 7 / 14 / 30 hari.
- Masa aktif: 168 / 336 / 720 jam sejak aktivasi backend.
- Batas per request: 4.000 karakter untuk teks; 3 menit untuk STT.
- Kuota adalah total selama masa paket, bukan reset harian.
- Request yang telah diterima sebelum kuota habis diselesaikan; request AI baru untuk kuota yang habis ditolak.
- Text dan STT terpisah. Telegram normal tetap bisa digunakan.

**Perbaikan dokumen:** hapus frasa “reset berikutnya”, ganti “waktu reset” menjadi “waktu kedaluwarsa/perpanjangan paket”, dan pindahkan butir kuota/durasi/batas request dari daftar “belum diputuskan” menjadi keputusan approved.

### A-02 — Bagian voice masih menyatakan transkripsi mentah belum diputuskan

**Lokasi sumber:** Bagian 8.1–8.2 dan keputusan voice terbaru pada baris 1039–1048.

**Masalah:**
- Bagian 8.1 menyatakan belum ada keputusan bahwa transkripsi mentah wajib ditampilkan.
- Bagian 8.2 memasukkan “tampilan transkripsi mentah sudah diputuskan” di bawah heading “BELUM DIPUTUSKAN”.
- Keputusan terbaru sudah tegas: satu blok menampilkan transkripsi asli dan hasil terjemahan; hanya teks terjemahan final yang dikirim ke Telegram.
- Interaksi MIC juga sudah disetujui: tekan-tahan untuk merekam, lepas untuk berhenti; audio tidak otomatis dikirim sebagai voice Telegram.

**Perbaikan dokumen:** satukan semua keputusan voice dalam satu bagian; hapus kalimat lama yang menyatakan tampilan transkripsi mentah belum diputuskan. Letakkan provider/model STT, format audio, dan batas teknis yang belum dipilih pada daftar open.

### A-03 — Aturan pembayaran crypto mengandung beberapa versi kebijakan

**Lokasi sumber:**
- Bagian 14.1, baris 624–632.
- Bagian verifikasi pembayaran, baris 634–666.
- Bagian fleksibilitas coin/network, baris 668–681.
- Bagian 14.2–14.3, baris 683–715.
- Keputusan terbaru, baris 1188–1211.

**Masalah:**
- Daftar lama masih menyebut `BSC20` dan meminta konfirmasi apakah maksudnya BEP-20. Daftar terbaru Owner sudah menetapkan network: **BNB, ETH, SOL, TRX, BTC, POLYGON**.
- Bagian lama menyiratkan konfigurasi/alamat terpisah untuk setiap kombinasi token/network dan melarang asumsi satu alamat berlaku untuk beberapa token. Keputusan terbaru: alamat dikelola per network; satu alamat pada network dapat menerima beberapa aset/token yang kompatibel.
- Bagian lama meminta UI menampilkan rincian invoice, fee, jumlah diterima, dan selisih. Keputusan terbaru: UI cukup menampilkan **nominal final yang harus ditransfer, sudah memperhitungkan fee**. Jika nominal yang diterima tetap kurang/lebih, masuk pemeriksaan manual Owner, termasuk selisih kecil seperti USD 0,001.
- Bagian lama menyatakan masa berlaku invoice belum diputuskan. Keputusan terbaru: 30 menit, dan UI harus menampilkan informasi 30 menit/countdown.
- Daftar aset yang telah diberikan Owner: **USDT, USDC, ETH, BTC, BNB**.

**Perbaikan dokumen:**
- Jadikan enam network terbaru sebagai daftar kanonis; jangan meminta Owner mengulang atau mengonfirmasi daftar.
- Nyatakan bahwa alamat penerimaan dikonfigurasi per network dan dapat menerima beberapa token yang kompatibel. Backend tetap mengidentifikasi network, aset, dan kontrak token secara tepat.
- UI menampilkan jumlah transfer final termasuk fee; detail rekonsiliasi dan selisih disimpan/ditangani backend dan Admin Bot. Selisih apa pun masuk manual review Owner, bukan auto-activation.
- Invoice berlaku 30 menit dan countdown tampil di UI. Status EXPIRED tidak menghapus kewajiban merekonsiliasi pembayaran on-chain yang valid dan terlambat.
- Pertahankan kebutuhan konfigurasi token contract, alamat aktual, sumber kurs, dan RPC/indexer sebagai detail teknis yang belum selesai.

**Catatan teknis untuk engineer (bukan pertanyaan baru kepada Owner):** fee transfer tidak selalu diperlakukan sama oleh setiap wallet/exchange/network. Implementasi harus menentukan per network apakah fee dibayar terpisah atau dipotong dari jumlah yang dikirim, lalu menghitung jumlah transfer final dengan benar. Jangan mengasumsikan satu rumus fee berlaku untuk semua network.

### A-04 — Unlink backend bertentangan dengan larangan menyimpan sesi Telegram

**Lokasi sumber:** Bagian 11.1, baris 349–351; Bagian 12.3, baris 394–403; Bagian autentikasi OIDC, baris 965–976.

**Masalah:**
- Aturan identitas menyatakan kredensial sesi TDLib/Telegram tetap lokal dan backend tidak boleh meminta/menyimpannya.
- Bagian unlink backend justru meminta penghapusan “data sesi Telegram yang tersimpan di database backend”.
- Rancangan OIDC yang lebih baru sudah disetujui dan menggunakan token internal Sanovabase serta device binding, bukan penyimpanan session key TDLib di backend.

**Perbaikan dokumen:** ubah objek penghapusan backend menjadi internal Sanovabase access/refresh token, device registration/binding, dan relasi sesi aplikasi. Jangan menyatakan backend menyimpan Telegram/TDLib session. Penghapusan TDLib database, auth session, dan encryption key dilakukan lokal pada perangkat.

### A-05 — Retry dan No Content Retention belum dibedakan berdasarkan lifecycle request

**Lokasi sumber:** keputusan retry baris 1076–1084; No Content Retention Bagian 15.3, baris 751–759.

**Masalah:**
- Keputusan terbaru mengizinkan retry otomatis terbatas selama request masih aktif dan belum dibatalkan; pengguna juga dapat menekan Retry secara manual setelah kegagalan.
- Bagian No Content Retention menyatakan konten request gagal/batal dibuang dan tidak boleh disimpan untuk automatic retry; pengguna harus membuat request baru.
- Dua aturan ini dapat dibaca saling bertentangan jika status retry tidak dibedakan.

**Perbaikan dokumen yang disarankan:**
- Retry otomatis adalah percobaan ulang internal dalam lifecycle request yang sama, selama request masih aktif, belum dibatalkan, dan konten hanya berada di memori sementara.
- Setelah request dinyatakan terminal gagal atau dibatalkan, konten sementara dibuang dan tidak boleh dipulihkan untuk retry otomatis.
- Retry manual dari pengguna membuat request baru dengan input baru.
- Jika pengiriman Telegram mengalami timeout dengan status tidak pasti, lakukan rekonsiliasi/idempotency untuk mencegah pesan ganda; jangan mengirim ulang secara buta.

### A-06 — Status OIDC sudah approved, tetapi daftar open masih menyebut metode autentikasi belum diputuskan

**Lokasi sumber:** Bagian 11.2, baris 353–362; keputusan OIDC, baris 961–976; daftar terbuka Bagian 17, baris 888–890.

**Masalah:**
- Telegram Login OIDC Authorization Code + PKCE, validasi ID token/JWKS, kecocokan dengan TDLib `getMe`, device key, challenge-response, dan internal token sudah disetujui sebagai arah arsitektur.
- Bagian 11.2 masih menyebut metode pembuktian Telegram User ID dan device key/challenge-response sebagai belum diputuskan secara umum.

**Perbaikan dokumen:** tandai arsitektur/arahnya approved. Sisakan detail implementasi yang memang terbuka: SDK per platform, format dan lifetime token, refresh rotation, proof-of-possession, attestation, threat model, serta pengujian keamanan.

### A-07 — Daftar keputusan terbuka Bagian 17 sudah kedaluwarsa

**Lokasi sumber:** Bagian 17, baris 877–914.

**Butir yang sudah diputuskan tetapi masih tercantum sebagai open atau sebagian open:**
- Tampilan transkripsi mentah Voice STT.
- Durasi paket 7/14/30 hari.
- Rumus dasar actual usage: teks berdasarkan karakter sumber aktual; STT berdasarkan durasi aktual per detik.
- Kuota paket teks dan STT.
- Batas per request teks 4.000 karakter dan STT 3 menit.
- Invoice expiry 30 menit.
- Daftar network pembayaran enam item.
- UI fee-inclusive final amount dan manual review under/overpayment.
- Konteks percakapan sementara dan isolasi per chat.
- Telegram-native UI, theme behavior, no duplicate notifications/status/message interactions.
- Kebijakan kuota habis saat request sedang berjalan.

**Perbaikan dokumen:** bangun ulang Bagian 17 dari keputusan terbaru, bukan menambahkan butir baru ke daftar lama.

---

## 3. Temuan penting — keputusan ada, tetapi perlu penjelasan teknis

### B-01 — Actual usage perlu satu definisi pengukuran teknis

Aturan produk sudah disetujui:
- Teks dihitung dari karakter sumber yang benar-benar diproses.
- STT dihitung dari durasi audio aktual, presisi per detik.
- Pemakaian yang benar-benar diproses sebelum Cancel tetap dihitung.
- Kegagalan provider tanpa pemakaian billable tidak mengurangi kuota.
- Jika koneksi pengguna terputus setelah provider memproses dan menagih, pemakaian tetap dihitung.
- Jika status belum diketahui, backend merekonsiliasi terlebih dahulu.

Yang masih perlu ditentukan engineer: definisi karakter Unicode yang digunakan, normalisasi sebelum hitung, sumber metrik durasi audio, pembulatan internal, serta settlement/reservation kuota saat beberapa request berjalan bersamaan. Angka pemakaian harus konsisten dan dapat diaudit.

### B-02 — Penyelesaian request yang sudah diterima saat kuota/subscription habis

Aturan produk sudah ada: request yang diterima secara sah sebelum kuota atau subscription berakhir boleh diselesaikan. Request baru setelah batas tercapai ditolak.

Engineer perlu merancang atomic reservation/settlement agar request paralel tidak melewati kuota secara tidak sengaja, tanpa memotong request yang sudah diterima di tengah proses. Kasus retry setelah masa subscription berakhir perlu mengikuti batas request yang sudah diterima dan kebijakan retry yang disetujui.

### B-03 — Isolasi per-chat harus berlaku di semua state

Keputusan terbaru sudah jelas: semua konfigurasi/state spesifik chat independen, meskipun akun Telegram sama. `Send Directly` tetap global karena sudah ditetapkan global.

Engineer perlu menerapkan chat identity pada key konfigurasi, context selection, draft, request, queue, cache, cancellation/retry, dan UI state. Acceptance test harus membuktikan Chat A tidak memengaruhi Chat B.

### B-04 — Satu koneksi aplikasi aktif perlu dibedakan dari sesi Telegram lokal

Aturan produk: satu akun Telegram hanya memiliki satu koneksi Sanovabase aktif pada satu waktu. Perangkat baru menggantikan perangkat lama.

Engineer perlu menentukan atomic device-session replacement, token revocation, dan perilaku perangkat lama saat offline. Ini tidak berarti backend boleh menyimpan TDLib auth/session key.

### B-05 — Notifikasi dan duplikasi perlu batas tanggung jawab yang realistis

Aturan produk: tidak ada notifikasi/bubble/status/pesan duplikat akibat Sanovabase; satu pesan Telegram tetap satu identitas pada satu perangkat.

Engineer perlu membedakan duplikasi internal di aplikasi Sanovabase dari notifikasi yang mungkin juga dihasilkan aplikasi Telegram lain yang terpasang pada perangkat. Sanovabase dapat menjamin perilaku notifikasi miliknya sendiri; tidak boleh mengklaim mengendalikan notifikasi aplikasi pihak ketiga tanpa integrasi OS yang memang tersedia.

### B-06 — Caption teks pada media belum eksplisit

Keputusan terbaru mengecualikan pemrosesan media masuk (OCR, image/video understanding, document understanding). Namun belum ada keputusan eksplisit apakah caption teks biasa yang melekat pada foto/video diperlakukan sebagai teks biasa atau ikut dikecualikan.

**Saran audit:** jangan menambahkan analisis media. Untuk implementasi awal, pertahankan teks biasa yang memang tersedia sebagai text content; jika caption memiliki perilaku TDLib berbeda, dokumentasikan dan uji sebelum menganggapnya didukung. Jangan mengirim file/media ke model.

### B-07 — `Auto Translate Incoming` dan mode foreground

Auto Translate Incoming berlaku untuk pesan baru saat aktif, tanpa backfill; aplikasi tidak menerjemahkan ketika background/tertutup.

Engineer perlu memastikan definisi “pesan baru” saat aplikasi kembali foreground setelah offline: gunakan waktu/event penerimaan dan status aktivasi agar tidak terjadi backfill yang tidak diinginkan atau kehilangan pesan yang datang saat aplikasi aktif.

### B-08 — Telegram-native UI adalah target pengalaman, bukan salinan aplikasi resmi

Implementasi harus mempertahankan pola UX Telegram, interaksi pesan, status, tema, dan navigasi sejauh didukung TDLib/platform. Sanovabase tetap harus jelas sebagai produk sendiri, bukan mengklaim sebagai aplikasi resmi Telegram. Tidak perlu meminta Owner menentukan widget/layout detail standar.

---

## 4. Keputusan yang sudah cukup jelas — jangan ditanyakan ulang

Daftar berikut dinyatakan cukup jelas dalam sumber dan pembahasan terakhir:
- Phase 1: Telegram Private Chat saja; groups/supergroups/channels ditunda.
- Flutter; Android, iOS, Windows, macOS; TDLib lokal melalui native bridge.
- Alibaba Cloud Model Studio Singapore sebagai provider AI awal; model spesifik sengaja ditunda dan harus configurable.
- Global target language dengan override per-chat; state spesifik chat harus terisolasi.
- Outgoing translation preview/edit default; `Send Directly` global OFF.
- Incoming translation otomatis untuk pesan baru saat ON; no history backfill.
- Voice: press-and-hold MIC, release to stop; tidak mengirim voice; tampilkan transkripsi asli + terjemahan; hanya terjemahan final dikirim.
- Original + translation berada dalam satu message block; original di atas.
- Telegram-native UX; tema mengikuti Telegram bila dapat dibaca secara andal, fallback ke OS theme.
- Tidak ada duplikasi message, bubble, status, atau notifikasi akibat Sanovabase.
- Satu akun Telegram = satu koneksi aplikasi Sanovabase aktif.
- Telegram OIDC + PKCE, validasi backend, kecocokan `getMe`, device key/challenge-response, internal token binding sebagai arah autentikasi approved.
- No Content Retention untuk konten AI; metadata operasional/invoice/payment boleh disimpan.
- Paket 7/14/30 hari: USD 8/15/25 sebagai harga yang diajukan Owner (kelayakan biaya masih perlu divalidasi).
- Durasi 168/336/720 jam; kuota teks 80k/160k/320k karakter; STT 60/120/240 menit.
- Batas per request 4.000 karakter dan 3 menit audio.
- Maksimum 3 paket antrean di luar 1 paket aktif.
- Kuota habis: selesaikan request yang sudah diterima; setelah itu hentikan layanan AI yang kuotanya habis, bukan fungsi Telegram.
- Retry terbatas mengikuti status request dan tindakan pengguna; Cancel menghentikan retry.
- Actual usage metering; provider failure tanpa billable usage tidak memotong kuota; client disconnect setelah provider billable tetap dihitung.
- Request fairness dan isolasi antar pengguna wajib.
- Network pembayaran: BNB, ETH, SOL, TRX, BTC, POLYGON.
- Aset: USDT, USDC, ETH, BTC, BNB.
- Alamat wallet dikelola per network; satu alamat dapat menerima token kompatibel pada network itu.
- Invoice 30 menit dan countdown UI; pembayaran valid terlambat tetap direkonsiliasi.
- UI menampilkan nominal final transfer termasuk fee; selisih kurang/lebih masuk manual review Owner.
- Admin Panel hanya Telegram Bot; satu Owner; Owner ID diatur eksplisit di backend config.
- Incoming media tidak dianalisis pada Phase 1.

---

## 5. Open items yang benar-benar masih terbuka

Ini bukan alasan untuk menghentikan seluruh development. Kerjakan pada fase yang relevan dan gunakan adapter/configuration agar keputusan yang memang ditunda tidak mengunci arsitektur.

### Dapat dikerjakan selama fondasi/implementasi awal
1. Struktur repository, modular architecture, API contracts internal, database schema awal setelah audit kebutuhan.
2. Flutter shell, navigation, chat list/chat UI, TDLib native bridge spike untuk masing-masing platform.
3. Abstraksi provider AI dan konfigurasi backend; gunakan mock/test provider sampai model spesifik dipilih.
4. Abstraksi STT provider; jangan hardcode provider/model di Flutter.
5. State isolation per-chat dan test harness untuk deduplication.
6. Subscription/quota ledger dan idempotent usage settlement.
7. Admin Bot skeleton, Owner-only authorization, audit metadata.
8. Payment domain model/invoice state machine dan adapter interface; jangan mengaktifkan network produksi sebelum provider/RPC, token contracts, dan wallet address diverifikasi.
9. Privacy controls: redacted logs, in-memory request lifecycle, no-content-retention tests.

### Harus ditutup sebelum produksi terkait
1. Model translation dan STT yang tersedia/berbiaya layak di Singapore; API compatibility dan bahasa aktual.
2. OIDC SDK/callback per platform, token lifecycle, device replacement/revocation, threat model.
3. Nilai numerik concurrency/rate limit/queue/timeouts/retry/cost guard hasil load test.
4. Provider/RPC/indexer, token contract, wallet address, finality, exchange-rate source/fallback untuk setiap network yang diaktifkan.
5. Fee calculation per network/wallet/exchange agar nominal final yang ditampilkan benar-benar sesuai jumlah yang diterima.
6. Privacy disclosure/consent dan retensi provider AI.
7. Purge verification untuk temporary data, cache, logs, crash reporting, backup, dan observability.
8. Build/signing/CI/CD dan pengujian perangkat nyata iOS/macOS.
9. Refund terms lengkap sebelum dipublikasikan.

---

## 6. Rekomendasi perbaikan struktur dokumen

Versi sumber memiliki 1.211 baris dan keputusan terbaru ditambahkan setelah penanda **“Akhir dokumen”** pada baris 956. Ini membuat dokumen sulit dipakai sebagai sumber tunggal.

Struktur yang disarankan:
1. Product scope & platform.
2. UX/Telegram behavior.
3. Translation, language, incoming, outgoing, voice.
4. Per-chat isolation and state.
5. Identity/authentication/device lifecycle.
6. Subscription, packages, quota, metering, retry/cancel.
7. Crypto payments and invoice.
8. Admin Bot.
9. Privacy/no-retention/security.
10. Deferred scope.
11. Owner-approved decisions summary.
12. Technical decisions delegated to engineering.
13. True open items / production gates.
14. Acceptance criteria and implementation instructions.
15. Change log.

Hapus penanda “Akhir dokumen” dari tengah file dan letakkan hanya pada bagian paling akhir. Setiap keputusan harus punya satu lokasi kanonis; jangan terus menambahkan appendix duplikat.

---

## 7. Putusan audit

**READY FOR DOCUMENT CONSOLIDATION — NOT YET READY AS A CLEAN CODEX SOURCE**

**Sanovabase tidak membutuhkan sesi tanya-jawab produk baru yang panjang.** Sebagian besar keputusan produk sudah tersedia. Yang dibutuhkan sekarang adalah membersihkan dokumen agar keputusan terbaru mengalahkan teks lama secara eksplisit, kemudian memulai implementasi bertahap.

**Tidak ada keputusan produk baru yang diminta dalam audit ini.** Detail engineering yang belum ditetapkan harus ditangani oleh implementer dengan konfigurasi, adapter, pengujian, dan catatan teknis. Owner hanya perlu dimintai keputusan jika ada konflik kebijakan, perubahan scope/biaya/risiko yang material, atau tindakan eksternal yang memerlukan persetujuan.
