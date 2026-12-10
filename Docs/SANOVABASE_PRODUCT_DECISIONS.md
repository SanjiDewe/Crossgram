# SANOVABASE --- TELEGRAM AI COMMUNICATION

> **Historical source record, written primarily in Indonesian.** This file
> preserves the original owner decision notes. The current consolidated product
> source is [`SANOVABASE_CANONICAL_SPEC.md`](SANOVABASE_CANONICAL_SPEC.md); use
> that specification when implementing current requirements.

## Dokumen Keputusan Produk dan Batasan Implementasi

**Status dokumen:** Catatan keputusan owner\
**Tanggal pembaruan:** 29 November 2026\
**Produk:** Sanovabase Telegram AI Communication\
**Tujuan:** Menjadi catatan yang dapat dimasukkan ke repository agar
keputusan yang telah disetujui tidak hilang ketika pembahasan berpindah
atau konteks percakapan tidak tersedia.

------------------------------------------------------------------------

## 1. Aturan membaca dokumen ini

Dokumen ini membedakan tiga status:

-   **DISETUJUI OWNER** --- keputusan yang secara eksplisit telah
    disetujui atau ditentukan oleh owner. Jangan diubah berdasarkan
    asumsi.
-   **BELUM DIPUTUSKAN** --- pertanyaan atau detail yang belum mendapat
    keputusan owner. Jangan menganggap rekomendasi sebagai keputusan.
-   **REKOMENDASI / CATATAN TEKNIS** --- arahan yang pernah dibahas,
    tetapi belum menjadi keputusan final owner.

Jika ada konflik antara implementasi, dokumentasi lain, atau asumsi,
keputusan owner yang tercatat di dokumen ini harus ditinjau terlebih
dahulu. Jangan diam-diam mengubah keputusan. Minta klarifikasi owner
jika konflik tidak dapat diselesaikan dari catatan yang ada.

Dokumen ini adalah catatan keputusan produk, bukan bukti bahwa fitur
sudah diimplementasikan atau diuji.

## 2. Tujuan dan ruang lingkup produk

### 2.1 DISETUJUI OWNER

-   Produk yang sedang dirancang adalah **Sanovabase Telegram AI
    Communication**.
-   Fase pertama hanya berfokus pada **Telegram Private Chat**.
-   Private chat dengan kontak maupun non-kontak harus didukung.
-   Pengguna tidak boleh diwajibkan menambahkan lawan bicara sebagai
    kontak Telegram.
-   Groups, Supergroups, dan Channels ditunda dari fase pertama.
-   Arsitektur boleh disiapkan agar fitur masa depan dapat ditambahkan,
    tetapi fitur yang ditunda tidak boleh ikut diimplementasikan
    sekarang tanpa persetujuan baru.
-   Produk berorientasi pada penggunaan foreground. Tidak perlu
    menerjemahkan ketika aplikasi berada di background atau tertutup.
-   Tidak perlu daemon/background process tanpa batas untuk menjalankan
    fitur penerjemahan.

### 2.2 Batasan yang harus dijaga

-   Jangan memperluas fase pertama ke group/channel.
-   Jangan mengubah ruang lingkup menjadi chatbot/clone ChatGPT.
-   Tidak perlu multi-agent, chat memory, atau automation kompleks pada
    fase pertama.
-   Jangan menambahkan infrastruktur seperti Redis/Kafka tanpa kebutuhan
    yang terbukti dan persetujuan.
-   Hindari refactor besar dan overengineering yang tidak diperlukan.

## 3. Arsitektur dan platform

### 3.1 DISETUJUI OWNER / ARAH YANG TELAH DITETAPKAN

-   Backend menggunakan **Python 3.14**.
-   Telegram diintegrasikan menggunakan **TDLib**.
-   TDLib berjalan secara lokal di perangkat pengguna.
-   Database dan sesi Telegram tetap lokal pada perangkat.
-   `database_encryption_key` dibuat secara lokal dan disimpan pada OS
    Secure Storage.
-   Encryption key TDLib berbeda dari kredensial autentikasi Telegram.
-   Gunakan satu encryption key untuk database TDLib/account terkait dan
    gunakan kembali saat aplikasi dibuka kembali.
-   Kehilangan encryption key dapat membuat database lokal tidak dapat
    dibuka; pengguna mungkin harus melakukan autentikasi Telegram
    kembali.
-   Target platform wajib: **Android, iOS, Windows, dan macOS**.
-   Pengguna memiliki perangkat Android dan Windows; iOS/macOS tetap
    merupakan target wajib dan perlu strategi pengujian melalui
    hosted/cloud Mac, CI macOS, tester eksternal, TestFlight, dan
    perangkat Apple nyata sebelum klaim produksi.

### 3.2 Struktur modular yang disepakati sebagai arah desain

-   **Sanovabase Core** --- fondasi bersama; tidak boleh bergantung pada
    Telegram atau provider AI tertentu.
-   **Shared AI Engine** --- mesin AI bersama dan modular.
-   **Telegram Integration Layer** --- lapisan integrasi Telegram/TDLib.
-   **Telegram AI Communication** --- produk yang menggunakan komponen
    tersebut.

Core tidak boleh bergantung pada Telegram atau provider AI tertentu.

### 3.3 KEPUTUSAN FRAMEWORK DAN DETAIL YANG MASIH TERBUKA

-   **Flutter DISETUJUI OWNER** sebagai framework aplikasi untuk Android,
    iOS, Windows, dan macOS. Owner menyetujui Flutter karena berdasarkan
    hasil penelitian, Flutter merupakan pilihan yang paling masuk akal
    untuk kebutuhan lintas platform proyek ini.
-   Integrasi TDLib dilakukan melalui **native bridge**.
-   Detail implementasi native TDLib bridge per platform masih perlu
    dirancang dan diuji.
-   Lifecycle foreground/background per OS harus ditentukan dan diuji.
-   Strategi build, signing, distribusi, dan CI/CD untuk keempat
    platform masih perlu dirancang.

## 4. AI provider dan konfigurasi

### 4.1 DISETUJUI OWNER

-   Provider AI awal: **Alibaba Cloud Model Studio**.
-   Region: **Singapore**.
-   Model AI tidak ditetapkan permanen sekarang; model harus dapat
    diatur melalui environment configuration.
-   Endpoint juga harus dapat dikonfigurasi.
-   API key dikelola melalui environment/secret configuration.
-   Pergantian model/provider tidak boleh mengharuskan perubahan source
    code pada bagian produk.
-   AI Engine harus tetap provider-agnostic dan tidak boleh mengunci
    seluruh arsitektur pada Alibaba.

### 4.2 BELUM DIPUTUSKAN

-   Nama model spesifik.
-   Model/layanan STT yang digunakan.
-   Batas biaya, batas request, dan kompatibilitas SDK/provider yang
    perlu diverifikasi pada Python 3.14.
-   Ketersediaan model dan endpoint yang dipilih di region Singapore
    harus diverifikasi sebelum implementasi produksi.

## 5. Bahasa dan deteksi bahasa

### 5.1 DISETUJUI OWNER

-   Tersedia bahasa target global/default.
-   Pengguna dapat mengatur bahasa target berbeda untuk chat tertentu
    (per-chat override).
-   Deteksi bahasa sumber dilakukan secara kontekstual, bukan hanya
    berdasarkan satu kata atau hitungan karakter.
-   Kata umum seperti `OK`, `Yes`, `Fine`, `True`, dan `Sure` tidak
    boleh memicu pergantian bahasa secara keliru; gunakan konteks
    percakapan sebelumnya.
-   Nama orang, brand, produk, teknologi, istilah teknis, dan kata
    serapan asing tidak otomatis berarti bahasa sumber berubah.
-   Contoh: `我正在使用 ChatGPT` tetap merupakan kalimat Mandarin;
    `Claude 很好用` juga merupakan Mandarin.
-   Code-switching harus ditangani secara alami dan dibedakan dari
    penyebutan nama produk/istilah teknis.
-   Jika ada perubahan bahasa yang kuat dan konsisten, pengguna harus
    diberi pemberitahuan dan diminta konfirmasi sebelum penerjemahan
    pertama dengan bahasa/konfigurasi baru.
-   Ketidakpastian deteksi tidak boleh menyebabkan konfigurasi berubah
    secara acak atau hasil terjemahan salah.
-   Bahasa sumber yang terdeteksi dan bahasa target adalah dua hal
    berbeda.
-   Deteksi bahasa incoming tidak boleh diam-diam mengubah bahasa target
    outgoing.

### 5.2 Dukungan bahasa — DISETUJUI OWNER

-   Owner menginginkan dukungan **sebanyak mungkin bahasa** yang tersedia dan didukung oleh model/layanan Alibaba Cloud Model Studio yang digunakan di region Singapore.
-   Daftar bahasa tidak dibatasi ke daftar kecil yang ditetapkan secara manual tanpa alasan teknis.
-   Dukungan nyata harus mengikuti kemampuan model/layanan yang dipilih dan diverifikasi; jangan mengklaim suatu bahasa didukung jika belum diuji.
-   Jika model atau layanan memiliki perbedaan kemampuan bahasa, aplikasi/backend harus menangani keterbatasan tersebut secara jelas dan tidak menjanjikan dukungan yang tidak tersedia.

## 5.3 Catatan riset provider (bukan pemilihan model)

Dokumentasi resmi Alibaba Cloud Model Studio yang diperiksa pada 29 November 2026 menyebut:
- Qwen-MT-Plus dan Qwen-MT-Flash mendukung 92 bahasa.
- Qwen-MT-Lite mendukung 31 bahasa.
- Region Singapore memiliki endpoint, API key, dan daftar model regional tersendiri; konfigurasi region tidak boleh dicampur dengan region lain.

Informasi ini adalah referensi riset, **bukan keputusan owner untuk memilih Qwen-MT atau model tertentu**. Ketersediaan aktual model harus diperiksa di daftar model region Singapore pada saat konfigurasi. Dukungan bahasa akhir mengikuti model/layanan yang benar-benar dipilih dan diuji.

Referensi:
- Alibaba Cloud Model Studio — Machine translation (Qwen-MT): https://www.alibabacloud.com/help/en/model-studio/machine-translation
- Alibaba Cloud Model Studio — Regions and service deployment scopes: https://www.alibabacloud.com/help/en/model-studio/regions

## 5.4 BELUM DIPUTUSKAN

-   Model/layanan spesifik dan matriks bahasa aktual yang didukung di region Singapore.
-   Ambang/threshold dan pendekatan teknis deteksi bahasa.
-   Contoh uji dan acceptance criteria final untuk deteksi bahasa.
    Codex/implementer boleh mengusulkan pendekatan dan pengujian, tetapi
    tidak boleh mengubah aturan produk di atas.

## 6. Outgoing text translation

### 6.1 DISETUJUI OWNER

-   Outgoing translation adalah fitur inti.
-   Pengguna mengetik pesan dalam bahasa A dan aplikasi menerjemahkannya
    ke bahasa target B.
-   Secara default, hasil terjemahan ditampilkan untuk diperiksa dan
    diedit sebelum dikirim.
-   Tersedia pengaturan global **Send Directly**.
-   Default `Send Directly` adalah **OFF**.
-   Jika OFF: tampilkan preview, izinkan edit, lalu pengguna menekan
    Send.
-   Jika ON: hasil terjemahan dikirim langsung sesuai pengaturan yang
    secara eksplisit diaktifkan pengguna.
-   `Send Directly` adalah pengaturan global; tidak ada override per
    chat pada fase pertama.
-   AI tidak memiliki kewenangan mandiri untuk memilih penerima atau
    mengirim pesan di luar alur yang secara eksplisit dikonfigurasi
    pengguna.
-   Jika penerjemahan gagal, aplikasi tidak boleh otomatis mengirim teks
    asli.
-   Jika hasil terjemahan kosong, pengiriman harus diblokir.
-   Jika pengguna mengedit hasil terjemahan, teks yang diedit itulah
    yang dikirim.
-   Retranslate memperbarui preview/draft yang sama, bukan membuat
    beberapa pesan baru.

### 6.2 ATURAN KRITIS PENGIRIMAN

**Displayed Translation == Final Outgoing Payload**

Teks terjemahan final yang ditampilkan kepada pengguna harus identik
dengan payload yang benar-benar dikirim ke Telegram. Pesan asli yang
diketik tidak dikirim sebagai payload, kecuali ada fitur eksplisit di
masa depan yang disetujui owner.

Aturan ini harus dibuktikan melalui integration test yang memeriksa
payload Telegram, bukan hanya UI test.

## 7. Incoming translation

### 7.1 DISETUJUI OWNER

Pengaturan **Auto Translate Incoming**:

-   Jika ON, setiap pesan baru yang masuk langsung diterjemahkan
    otomatis.
-   Pengguna tidak perlu menekan tombol Translate saat pengaturan ON.
-   Jika OFF, penerjemahan otomatis tidak berjalan.
-   Hanya pesan baru setelah fitur diaktifkan yang diterjemahkan.
-   Tidak ada backfill atau penerjemahan otomatis terhadap riwayat pesan
    lama.
-   Manual command `/translate` tetap tersedia dengan membalas pesan
    tertentu.

## 8. Voice message

### 8.1 DISETUJUI OWNER

Fase pertama hanya mendukung **STT (Speech-to-Text)**:

1.  Pengguna merekam voice message.
2.  Sistem mentranskripsikan audio.
3.  AI menerjemahkan hasil transkripsi.
4.  Pengguna melihat hasil terjemahan.
5.  Pengguna dapat mengedit hasil terjemahan.
6.  Hasil dikirim sebagai pesan teks Telegram.

-   Perilaku edit/retranslate mengikuti mekanisme draft yang sama
    seperti outgoing text.
-   Retranslate memperbarui draft yang sama, bukan menambahkan pesan
    baru.
-   Tidak ada TTS atau Audio-to-Audio pada fase pertama.
-   TTS dan Audio-to-Audio ditunda/Coming Soon.
-   Pengguna secara eksplisit perlu melihat hasil terjemahan dan dapat
    mengeditnya. Belum ada keputusan bahwa transkripsi mentah wajib
    ditampilkan.

### 8.2 BELUM DIPUTUSKAN

-   Provider/model STT.
-   Batas durasi dan ukuran file audio.
-   Format audio yang didukung.
-   Tampilan transkripsi mentah sudah diputuskan: tampil bersama hasil terjemahan dalam satu blok Voice Translation.
-   Detail retensi dan penghapusan audio/transkripsi.

### Tampilan Voice STT dan payload pesan terkirim — DISETUJUI OWNER
- UI menampilkan dua bagian dalam satu blok Voice Translation: (1) transkripsi asli hasil STT dan (2) hasil terjemahan.
- Transkripsi asli hanya untuk pemeriksaan pengguna; transkripsi tersebut bukan payload yang dikirim sebagai pesan Telegram.
- **Payload yang dikirim ke Telegram wajib berupa hasil terjemahan final**, bukan transkripsi asli.
- Pengguna dapat memeriksa dan mengedit hasil terjemahan sebelum mengirim, mengikuti aturan outgoing translation yang telah disetujui.
- Jika pengguna mengedit hasil terjemahan, teks hasil edit itulah yang dikirim.
- Jika penerjemahan gagal atau hasil terjemahan kosong, jangan mengirim transkripsi asli sebagai fallback; pengiriman harus diblokir.
- Acceptance criterion wajib: teks hasil terjemahan final yang terlihat/terkonfirmasi untuk dikirim harus identik dengan payload outgoing Telegram. Buktikan melalui integration test pada payload aktual.


## 9. Chat UI dan representasi pesan

### 9.1 DISETUJUI OWNER

-   Untuk Auto Translate Incoming dan terjemahan outgoing, pesan asli dan
    terjemahan berada dalam **satu blok pesan**, bukan bubble/row terpisah.
-   Pesan asli selalu ditampilkan di atas terjemahan pada blok tersebut.
-   Jika terjemahan otomatis pending, status ditampilkan di area terjemahan.
-   Jika penerjemahan gagal, pesan asli tetap utuh.
-   Translate manual dari menu konteks membuka modal pemilihan bahasa yang
    dapat dicari; teks asli dan hasil terjemahan ditampilkan di modal yang sama.
    Hasil manual tidak mengubah bubble chat maupun preferensi bahasa, dan tidak
    dikirim sebagai pesan Telegram.
-   Edit/retranslate memperbarui hasil/draft yang sama.
-   Untuk pesan yang sudah terkirim, jika edit diizinkan, gunakan
    kemampuan edit pesan TDLib (`editMessage`).
-   Jika edit tidak diizinkan, beri tahu pengguna dan jangan diam-diam
    membuat pesan pengganti.
-   Terjemahan incoming tidak boleh dikirim sebagai pesan Telegram
    terpisah.

## 10. Penggunaan foreground/background

### 10.1 DISETUJUI OWNER

-   Aplikasi berorientasi foreground.
-   Tidak perlu menerjemahkan ketika aplikasi background atau tertutup.
-   Pengguna memiliki kontrol ON/OFF.
-   Tidak perlu implementasi background push atau daemon persisten untuk
    fase pertama.
-   Lifecycle harus didefinisikan sesuai perilaku masing-masing OS.

## 11. Identitas pengguna dan akun Telegram

### 11.1 DISETUJUI OWNER

-   Autentikasi pengguna cukup menggunakan akun Telegram.
-   Tidak perlu akun Sanovabase terpisah dengan email/password.
-   Satu instalasi aplikasi hanya boleh menghubungkan **satu akun
    Telegram**.
-   **Satu akun Telegram hanya boleh memiliki satu koneksi aplikasi aktif
    pada satu waktu.** Akun yang sama tidak boleh digunakan secara
    bersamaan dari beberapa perangkat.
-   Jika pengguna login pada perangkat baru, koneksi aplikasi aktif
    sebelumnya harus digantikan/dicabut sehingga hanya koneksi baru yang
    tetap aktif. Perangkat lama tidak boleh terus menggunakan backend
    dengan sesi koneksi yang sudah digantikan.
-   Jika ingin menghubungkan akun Telegram lain pada instalasi yang sama,
    pengguna wajib melepas/revoke akun sebelumnya terlebih dahulu.
-   Tidak mendukung beberapa akun Telegram aktif dalam satu instalasi
    maupun beberapa koneksi aplikasi aktif untuk satu akun.
-   Telegram User ID dapat digunakan sebagai identifier untuk mengaitkan
    subscription, kuota, dan status penggunaan di backend.
-   **Backend DILARANG mempercayai Telegram User ID mentah yang hanya
    dikirim oleh client.** Mengetahui atau mengirim User ID bukan bukti
    kepemilikan akun.
-   Request anonim atau request dari client yang belum terautentikasi
    tidak boleh memperoleh akses dengan menyebut Telegram User ID milik
    pengguna lain.
-   Harus ada mekanisme autentikasi tambahan yang aman secara kriptografis
    untuk membuktikan kepemilikan akun dan mengikat sesi API ke instalasi
    yang sah.
-   Sesi dan kredensial autentikasi TDLib tetap lokal; backend tidak boleh
    meminta atau menyimpan kredensial sesi Telegram hanya untuk
    mengidentifikasi pengguna.

### 11.2 DETAIL AUTENTIKASI YANG BELUM DIPUTUSKAN

-   Metode tepercaya untuk membuktikan bahwa Telegram User ID yang
    diklaim benar-benar dikuasai oleh pengguna.
-   Mekanisme device key / challenge-response dan pengikatan token internal
    ke instalasi.
-   Format, masa berlaku, rotasi, dan pencabutan token internal.
-   Perlindungan terhadap replay, pencurian token, serta pencabutan token/koneksi lama saat pengguna berpindah perangkat.
-   Detail implementasi harus mempertahankan aturan bahwa kredensial sesi
    Telegram/TDLib tidak dikirim atau disimpan backend.

### 11.3 Logout biasa

-   Logout dari aplikasi tidak sama dengan unlink akun.
-   Logout biasa tidak menghapus sesi autentikasi Telegram.
-   Database TDLib lokal tetap tersimpan.
-   Encryption key tetap tersimpan di OS Secure Storage.
-   Pengguna dapat kembali menggunakan sesi yang ada tanpa autentikasi
    Telegram dari awal, kecuali sesi tidak valid atau telah dicabut.

## 12. Unlink / Revoke Account dan penghapusan data

### 12.1 DISETUJUI OWNER --- WAJIB

Unlink/Revoke adalah tindakan destruktif dan harus menjadi tindakan
eksplisit pengguna.

Sebelum eksekusi: - Tampilkan peringatan yang jelas. - Jelaskan data
yang akan dihapus dan konsekuensinya. - Jelaskan bahwa pengguna mungkin
harus autentikasi Telegram kembali jika ingin menggunakan akun itu
lagi. - Wajib ada konfirmasi eksplisit. - Jika pengguna membatalkan,
tidak boleh ada data yang dihapus.

### 12.2 Penghapusan pada perangkat

Setelah konfirmasi dan proses berjalan: - Hapus database TDLib lokal. -
Hapus sesi autentikasi Telegram. - Hapus encryption key dari OS Secure
Storage. - Bersihkan cache dan data lokal terkait akun. - Proses
penghapusan harus terkontrol dan hasilnya diverifikasi. - Aplikasi tidak
boleh menyatakan sukses sebelum penghapusan benar-benar berhasil.

### 12.3 Penghapusan pada backend

-   Hapus token autentikasi dan kredensial sesi.
-   Hapus data sesi Telegram yang tersimpan di database backend.
-   Bersihkan cache, temporary storage, dan salinan terkait yang memuat
    kredensial sesi.
-   Tidak boleh ada salinan tersembunyi yang dapat menghidupkan kembali
    sesi yang telah di-revoke.
-   Identitas/sesi lama tidak boleh lagi dipakai untuk autentikasi atau
    pemrosesan AI.
-   Penghapusan harus diverifikasi, bukan sekadar mengubah status
    menjadi `revoked`.
-   Jika penghapusan gagal, status kegagalan harus dilaporkan secara
    jujur.
-   Operasi harus idempotent agar aman bila perlu dijalankan ulang.

### 12.4 Audit dan transparansi

Owner menyetujui penyimpanan **audit minimal tanpa rahasia sesi** agar
status dapat dimonitor dan transparan kepada pengguna.

Informasi audit yang dapat disimpan/ditampilkan antara lain: - Waktu
permintaan unlink/revoke. - Status proses. - Hasil penghapusan lokal. -
Hasil penghapusan backend. - Status akhir dan informasi kegagalan yang
relevan.

Audit tidak boleh berisi token, kredensial, database TDLib, encryption
key, atau data yang memungkinkan sesi dipulihkan.

Riwayat invoice dan pembayaran tetap disimpan untuk administrasi dan
audit.

**Catatan implementasi penting:** penghapusan data pada backup, log,
cache, dan sistem penyimpanan harus memiliki kebijakan yang eksplisit
dan dapat diverifikasi. Jangan menjanjikan penghapusan dari media yang
tidak dapat dihapus seketika tanpa merancang mekanisme retensi/purge
yang benar. Kebijakan retensi teknis ini masih perlu dirinci, tetapi
tidak boleh digunakan untuk menyimpan kredensial sesi yang dapat
memulihkan akses.

## 13. Model bisnis, subscription, dan kuota

### 13.1 DISETUJUI OWNER

Model bisnis: **Fixed Subscription + Usage Limits**.

-   Pengguna membayar sekali di muka.
-   Tidak ada pembayaran per request.
-   Tidak ada internal credit system.
-   Tidak ada automatic top-up.
-   Tidak ada auto-renewal.
-   Ketika batas penggunaan tercapai, AI processing berhenti sampai
    reset berikutnya.
-   Tidak ada biaya tambahan ketika kuota habis.
-   Masa subscription tetap berjalan meskipun kuota telah habis.
-   Pengguna dapat melihat plan, expiry, penggunaan teks, penggunaan
    STT, sisa kuota, dan waktu reset berikutnya.
-   Counter dikelola backend.
-   Counter berlaku lintas perangkat dan tidak boleh bergantung pada
    nilai dari client.
-   Backend tetap harus memonitor total biaya provider dan
    infrastruktur.
-   Batas per request, kuota, rate limit, concurrency, dan perlindungan
    retry/abuse harus dapat dikonfigurasi di backend.

### 13.2 Harga paket yang diajukan owner

  Durasi      Harga yang diajukan
  --------- ---------------------
  7 hari                    USD 8
  14 hari                  USD 15
  1 bulan                  USD 25

Harga ini adalah proposal owner yang dicatat; kelayakan biaya/provider
dan angka kuota belum divalidasi. Jangan mengubah harga tanpa
persetujuan owner.

### Durasi paket 1 bulan — DISETUJUI OWNER

### Durasi paket 7 dan 14 hari — DISETUJUI OWNER
- Paket 7 hari berlaku tepat 7 × 24 jam (168 jam) sejak waktu aktivasi yang ditetapkan backend.
- Paket 14 hari berlaku tepat 14 × 24 jam (336 jam) sejak waktu aktivasi yang ditetapkan backend.
- Perhitungan menggunakan waktu backend, bukan pergantian tanggal kalender atau jam perangkat pengguna.
- Paket 30 hari tetap tepat 30 × 24 jam (720 jam), sesuai keputusan Owner sebelumnya.


- Paket **1 bulan** memiliki masa aktif tepat **30 × 24 jam (720 jam)** sejak waktu aktivasi yang ditetapkan backend.
- Durasi ini tidak mengikuti jumlah hari kalender pada bulan tertentu.
- Waktu mulai dan berakhir dihitung backend; jam perangkat pengguna tidak menjadi sumber kebenaran.

### 13.3 Pemisahan kuota --- DISETUJUI OWNER

-   **Text Translation** memiliki penghitung/kuota sendiri.
-   **Voice STT** memiliki penghitung/kuota menit sendiri.
-   Pemakaian STT tidak mengurangi kuota teks.
-   Pemakaian teks tidak mengurangi kuota STT.
-   Jika salah satu kuota habis, fitur yang lain tetap dapat digunakan
    selama kuotanya tersedia.
-   Counter dikelola backend dan berlaku lintas perangkat.

### 13.4 Reset dan transparansi kuota

-   Keputusan reset harian 00:00 UTC yang pernah dibahas **telah
    digantikan** oleh keputusan kuota total selama masa aktif subscription.
-   Kuota teks dan STT masing-masing diberikan untuk seluruh periode
    subscription (misalnya 7, 14, atau 30 hari), bukan di-reset harian.
-   Penghitung penggunaan dan sisa kuota harus diperbarui secara
    real-time.
-   Kuota yang tidak terpakai tidak hangus setiap tengah malam; sisa
    kuota berakhir ketika masa subscription berakhir.
-   Detail periode efektif, batas waktu, dan perilaku perpanjangan paket
    tetap harus ditetapkan secara eksplisit sebelum implementasi.

### 13.5 BELUM DIPUTUSKAN

-   Angka kuota teks dan menit STT per paket.
-   Definisi kuota paket 7 hari, 14 hari, dan 1 bulan secara lengkap.
-   Jadwal reset final untuk setiap jenis kuota.
-   Batas request, karakter, durasi audio, concurrency, dan rate limit
    final.
-   Target margin dan validasi keekonomian.

Angka contoh yang pernah dibahas (misalnya 100 teks/hari, 15 menit
STT/hari, 3 concurrent, 10 request/menit, 3.000 karakter, audio 2 menit,
target margin 60--70%) **hanya contoh/rekomendasi dan bukan keputusan
owner**.

### Pergantian perangkat / instalasi ulang — DISETUJUI OWNER

- Hak subscription melekat pada akun Telegram pengguna yang telah diverifikasi di backend, bukan pada perangkat fisik atau instalasi aplikasi tertentu.
- Selama subscription masih aktif, pengguna boleh mengganti HP atau menginstal ulang aplikasi dan cukup login kembali menggunakan akun Telegram yang sama untuk memulihkan akses subscription.
- Pengguna tidak kehilangan sisa masa aktif atau kuota yang masih berlaku hanya karena mengganti perangkat atau menginstal ulang aplikasi.
- Backend tetap menjadi sumber kebenaran untuk identitas akun, status subscription, masa aktif, dan sisa kuota; data tersebut tidak boleh dipulihkan berdasarkan klaim dari client.
- Login ulang pada perangkat pengganti tetap harus melewati autentikasi dan pemeriksaan kepemilikan akun yang telah ditetapkan.
- **DISETUJUI OWNER:** Satu akun hanya memiliki satu koneksi aplikasi aktif. Saat pengguna berpindah perangkat dan login kembali, koneksi pada perangkat sebelumnya harus digantikan/dicabut; tidak boleh ada dua perangkat yang menggunakan akun tersebut secara bersamaan.
- Detail teknis pencabutan token/sesi koneksi lama dan penanganan perangkat yang hilang tetap harus dirancang, tetapi batas produk **1 akun = 1 koneksi aktif** sudah diputuskan.

### Subscription kedaluwarsa — DISETUJUI OWNER

### Kuota Text Translation — DISETUJUI OWNER
- Paket 7 hari ($8): 80.000 karakter.
- Paket 14 hari ($15): 160.000 karakter.
- Paket 30 hari ($25): 320.000 karakter.
- Kuota berlaku sebagai total kuota selama masa paket, tanpa reset harian; sisa kuota hangus saat paket berakhir.
- Kuota Text Translation terpisah dari kuota STT dan tidak saling mengurangi.
- Angka ini menggantikan rekomendasi sebelumnya (100.000 / 200.000 / 400.000 karakter).
- Validasi biaya aktual berdasarkan model/provider AI masih terbuka; backend harus dapat mengonfigurasi batas kuota.


- Ketika masa subscription berakhir, seluruh pemrosesan AI harus langsung dihentikan/ditolak oleh backend.
- Pengguna tetap dapat membuka aplikasi dan mengakses informasi akun/subscription serta invoice dan catatan pembayaran yang memang boleh dipertahankan.
- Fitur AI tidak dapat digunakan kembali sampai pengguna membeli dan mengaktifkan subscription baru.
- Tidak ada auto-renewal, auto top-up, atau tagihan otomatis.
- Status subscription dan pemeriksaan hak akses harus ditentukan backend; perubahan jam/perangkat atau manipulasi aplikasi Flutter tidak boleh memperpanjang masa aktif.
- Request AI yang datang setelah masa aktif berakhir harus ditolak secara konsisten, termasuk request yang dikirim dari perangkat lain.

- **DISETUJUI OWNER:** Request AI yang sudah diterima backend secara sah sebelum waktu subscription berakhir boleh diselesaikan sampai selesai.
- Setelah subscription berakhir, backend harus menghentikan penerimaan request AI baru dan menolak request baru, termasuk dari perangkat lain.
- Penyelesaian request yang sudah diterima tidak memperpanjang subscription, tidak membuka masa tenggang, dan tidak memberi hak untuk memulai request AI berikutnya.
- **BELUM DIPUTUSKAN:** penanganan teknis jika request yang sudah diterima gagal, timeout, atau membutuhkan retry setelah waktu subscription berakhir. Aturan no-retention dan larangan automatic retry atas konten lama tetap berlaku.

## 14. Pembayaran cryptocurrency

### Kuota STT (Voice Translation) — DISETUJUI OWNER
- Paket 7 hari ($8): 60 menit audio.
- Paket 14 hari ($15): 120 menit audio.
- Paket 30 hari ($25): 240 menit audio.
- Kuota dihitung berdasarkan total durasi audio yang diproses, bukan jumlah voice note.
- Contoh: audio berdurasi 30 detik mengurangi 0,5 menit kuota.
- Kuota berlaku sebagai total kuota selama masa paket, tanpa reset harian; sisa kuota hangus saat paket berakhir.
- Kuota STT terpisah dari kuota Text Translation dan tidak saling mengurangi.

### Batas Maksimal per Request — DISETUJUI OWNER
- Text Translation: maksimal 4.000 karakter per satu request.
- STT (Voice Translation): maksimal 3 menit audio per satu request.
- Batas ini berlaku per request, terpisah dari total kuota paket.
- Backend menjadi sumber kebenaran untuk validasi batas; client tidak boleh menjadi satu-satunya pengaman.

### Pembelian paket sebelum subscription lama berakhir — DISETUJUI OWNER

- Jika pengguna membeli paket baru ketika subscription saat ini masih aktif, paket baru masuk antrean aktivasi.
- Masa aktif paket baru dimulai setelah masa aktif paket sebelumnya berakhir.
- Sisa masa aktif paket lama yang sudah dibayar tidak boleh hangus karena pembelian lebih awal.
- Backend menjadi sumber kebenaran untuk urutan paket, waktu mulai, waktu berakhir, dan status antrean.
- Pengguna harus dapat melihat paket aktif dan paket berikutnya yang menunggu aktivasi.
- Tidak ada auto-renewal atau tagihan otomatis; antrean hanya terbentuk setelah pembayaran paket baru berhasil diverifikasi.

Detail refund, pembatalan, atau perubahan produk paket tetap mengikuti bagian
kebijakan terkait; batas antrean dan penanganan pembayaran saat kapasitas penuh
telah diputuskan di bawah.

### Batas maksimum antrean paket — DISETUJUI OWNER

- Maksimum **3 paket** boleh menunggu aktivasi dalam antrean, di luar 1 paket yang sedang aktif.
- Jika antrean sudah berisi 3 paket, backend tidak boleh menambah subscription antre
  keempat. Penawaran/penerbitan pembelian baru dapat ditolak sebelum pembayaran;
  pembayaran yang sudah sah dan `COMPLETE` mengikuti state berbayar menunggu
  kapasitas di bawah.
- Pemeriksaan dan penambahan antrean harus dilakukan secara atomik di backend agar pembelian bersamaan tidak dapat melewati batas.
- Flutter tidak boleh menjadi penentu batas; backend adalah sumber kebenaran.
- Pengguna harus menerima informasi yang jelas bahwa antrean penuh dan kapan ia dapat membeli/menambahkan paket lagi.
- Batas ini berlaku lintas perangkat untuk identitas subscription yang sama.

### Pembayaran COMPLETE ketika antrean penuh — DISETUJUI OWNER

- Pembayaran yang sudah terverifikasi tetap berstatus **`COMPLETE`** walaupun satu
  paket aktif dan tiga slot antrean subscription sedang terisi.
- Hak paket masuk state **`paid_waiting_capacity`** di luar tiga slot antrean; state
  tersebut bukan pembayaran gagal dan bukan subscription antre keempat.
- Backend otomatis mempromosikan entitlement saat slot tersedia. Urutan FIFO
  berdasarkan waktu pembayaran dipilih sebagai aturan fairness teknis; ID stabil
  menjadi tie-breaker jika timestamp sama.
- Promosi harus atomik, idempoten, dan tidak boleh membuat lebih dari tiga paket
  berstatus queued. Durasi paket dihitung ketika entitlement dipromosikan, tanpa
  membuat tanggal aktivasi/kedaluwarsa semu selama menunggu kapasitas.
- Status menunggu kapasitas dan urutannya harus terlihat oleh pengguna dan Owner.
- Keputusan ini juga berlaku untuk pembayaran valid yang terlambat direkonsiliasi
  serta manual activation Owner ketika kapasitas sudah penuh.

### Perubahan paket — DISETUJUI OWNER

- Paket yang sedang aktif tidak dapat diubah, di-upgrade, atau di-downgrade di tengah masa aktifnya.
- Pengguna dapat memilih paket berbeda untuk pembelian berikutnya.
- Paket berikutnya mengikuti aturan antrean aktivasi yang telah disetujui: masa aktif paket baru dimulai setelah paket sebelumnya berakhir.
- Backend menjadi sumber kebenaran untuk paket aktif, paket antrean, harga, kuota, serta waktu aktivasi dan kedaluwarsa.
- Perubahan paket tidak boleh menghapus atau mengurangi masa aktif paket yang sudah dibayar.

### Refund dan pengajuan komplain pembayaran — DISETUJUI OWNER

- Refund tidak diproses otomatis oleh sistem. Semua permintaan refund ditinjau dan diproses **secara manual oleh owner**.
- Pengguna harus menghubungi owner secara langsung dengan menyertakan alasan yang jelas dan bukti pendukung yang relevan.
- Permintaan refund harus diajukan ketika paket/benefit masih memiliki sisa yang dapat ditinjau. Permintaan yang baru diajukan setelah seluruh kuota/benefit paket habis atau masa paket berakhir tidak memenuhi syarat untuk refund.
- Pengajuan refund tidak otomatis berarti refund disetujui. Keputusan akhir dibuat setelah owner memeriksa alasan dan bukti.
- Sistem harus menyediakan cara untuk mencatat status pengajuan secara administratif tanpa menyimpan isi pesan, audio, transkripsi, prompt, atau hasil terjemahan pengguna.
- Jangan melakukan refund otomatis, pembatalan otomatis, atau pengembalian dana hanya berdasarkan screenshot tanpa pemeriksaan owner.

**Detail yang belum diputuskan:** kanal kontak resmi owner, bukti minimum yang diperlukan, batas waktu pengajuan ketika paket masih aktif/masih memiliki kuota, metode pengembalian dana, biaya jaringan/transaksi, serta dampak persetujuan refund terhadap paket aktif dan paket dalam antrean. Detail tersebut harus ditetapkan sebelum kebijakan refund dipublikasikan sebagai ketentuan lengkap.

### Kanal resmi pengajuan refund — DISETUJUI OWNER

Kanal kontak resmi untuk pengajuan refund:
- Telegram owner: `@Sanjidewe`
- Email: `founder@sanovabase.com`

**Aturan tampilan UI:**
- UI tidak boleh menampilkan username Telegram `@Sanjidewe` sebagai teks biasa.
- Tampilkan tombol, misalnya **Hubungi via Telegram**, yang langsung membuka private chat atau profil Telegram owner melalui tautan `https://t.me/Sanjidewe`.
- Untuk email, tampilkan tombol **Hubungi via Email** yang membuka aplikasi email dengan tujuan `founder@sanovabase.com` (misalnya melalui `mailto:`).
- Tombol harus benar-benar menjalankan tujuan kontaknya; jangan hanya menampilkan teks tombol tanpa aksi.
- Kanal kontak digunakan untuk mengajukan refund dengan alasan dan bukti pendukung yang jelas. Persetujuan refund tetap melalui pemeriksaan manual owner.

### 14.1 DISETUJUI / DINYATAKAN OWNER

Koin yang ingin didukung: - USDT - ETH - BTC - BNB - USDC

Network yang disebut: - `BSC20` (istilah persis dari owner; perlu
konfirmasi apakah maksudnya BEP20). - ETH - SOL - TRX - POLYGON

Owner akan menyediakan alamat wallet sendiri. Tidak ada wallet
generation oleh aplikasi.

### Verifikasi pembayaran blockchain otomatis — DISETUJUI OWNER

Owner menyetujui verifikasi pembayaran secara otomatis melalui blockchain. Paket hanya boleh diaktifkan setelah backend memverifikasi transaksi dan memperoleh status final **`COMPLETE`** dari sumber verifikasi blockchain/payment provider yang tepercaya.

**Syarat wajib sebelum aktivasi paket**
1. **Validasi alamat wallet tujuan sebelum invoice diterbitkan:** backend harus memvalidasi bahwa alamat tujuan memiliki format yang valid untuk network yang dipilih, lolos aturan/checksum yang berlaku pada network tersebut, dan merupakan alamat wallet milik owner yang telah dikonfigurasi serta diverifikasi. Alamat yang tidak valid atau pasangan coin/network yang belum diaktifkan harus ditolak.
2. **Pencocokan transaksi on-chain:** verifikasi bahwa transaksi benar-benar tercatat pada network yang diminta dan mengirim aset/token yang tepat ke alamat tujuan invoice yang tepat.
3. **Pencocokan nominal dan aset:** nilai yang diterima harus memenuhi jumlah invoice dan asset/contract token harus cocok. Jangan hanya memeriksa simbol/nama token; identifikasi token menggunakan network dan contract address yang telah dikonfigurasi bila berlaku.
4. **Validasi transaction hash:** transaction hash harus valid, ditemukan pada network yang benar, dan tidak boleh digunakan untuk membayar invoice lain atau mengaktifkan paket lebih dari sekali.
5. **Status final tunggal:** backend hanya boleh menganggap pembayaran berhasil jika sumber verifikasi tepercaya mengembalikan status persis **`COMPLETE`** setelah pemeriksaan transaksi. Status selain `COMPLETE`—termasuk pending, confirming, processing, failed, expired, unknown, atau status yang tidak dikenal—tidak boleh mengaktifkan paket.
6. **Jangan percaya client:** Flutter, screenshot, teks status dari pengguna, atau callback yang tidak terautentikasi tidak boleh menjadi bukti pembayaran. Verifikasi dilakukan server-to-server melalui API/webhook tepercaya dengan validasi autentikasi/tanda tangan dan/atau pemeriksaan ulang status transaksi oleh backend.
7. **Aktivasi idempoten dan atomik:** satu pembayaran `COMPLETE` hanya boleh mengaktifkan satu invoice/paket satu kali. Update status pembayaran dan aktivasi paket harus aman terhadap webhook berulang, polling bersamaan, dan retry.
8. **Audit pembayaran:** simpan metadata yang diperlukan seperti invoice ID, network, asset/token, alamat tujuan, jumlah yang diharapkan/diterima, transaction hash, status verifikasi, waktu, dan referensi sumber verifikasi. Jangan menyimpan rahasia provider atau data konten AI.
9. **Kegagalan atau ketidakcocokan:** jika alamat, network, token, nominal, transaction hash, atau status tidak cocok/tidak dapat diverifikasi, pembayaran tidak boleh dianggap selesai dan paket tidak boleh diaktifkan. Tampilkan status yang jelas dan arahkan ke pemeriksaan manual bila diperlukan.

**Makna `COMPLETE`:** status tersebut harus berasal dari integrasi server-side yang tepercaya dan menandakan transaksi telah memenuhi kondisi finalitas/konfirmasi yang ditetapkan untuk network terkait. Backend tetap wajib memeriksa seluruh rincian transaksi di atas; status `COMPLETE` tidak boleh dipakai untuk melewati validasi alamat, network, token, nominal, invoice, atau duplikasi transaksi.

**BELUM DIPUTUSKAN — rincian teknis**
- **DISETUJUI OWNER:** Setiap network memiliki waktu dan mekanisme konfirmasi/finality sendiri. Sistem harus mengikuti kondisi aktual masing-masing network dan menyesuaikan pemeriksaan berdasarkan status/finality on-chain yang berlaku, bukan menerapkan satu waktu atau jumlah konfirmasi yang sama untuk semua network.
- **DISETUJUI OWNER:** Status `COMPLETE` hanya boleh diberikan setelah transaksi memenuhi finality yang berlaku pada network tersebut menurut sumber verifikasi tepercaya. Jika kondisi network berubah, pemeriksaan harus mengikuti kondisi aktual; jangan mengaktifkan paket hanya karena perkiraan waktu konfirmasi telah lewat.
- Blockchain/payment provider atau node/indexer yang akan digunakan untuk setiap network.
- Daftar final pasangan coin/network/token contract yang didukung.
- Alamat wallet owner per pasangan coin/network dan prosedur validasi/rotasi alamat.
- **DISETUJUI OWNER:** Invoice yang sudah melewati waktu kedaluwarsa tidak boleh menyebabkan dana pembayaran yang benar-benar masuk dan cocok dengan invoice menjadi hangus atau diabaikan. Jika backend memverifikasi transaksi on-chain yang sesuai dengan invoice—aset/token, network, alamat tujuan invoice, nominal, transaction hash, dan finality network—pembayaran harus tetap diproses sampai status `COMPLETE` dan paket yang dibeli diaktifkan sesuai aturan subscription.
- **DISETUJUI OWNER:** Status kedaluwarsa invoice tidak boleh menjadi alasan tunggal untuk menolak atau mengabaikan pembayaran valid yang terlambat terdeteksi. Backend harus tetap memiliki mekanisme rekonsiliasi/pemantauan agar dana yang masuk tidak berakhir tanpa penyelesaian invoice dan aktivasi paket.
- **DISETUJUI OWNER:** Sistem harus memetakan biaya/fee transaksi dan menampilkan perhitungan secara jelas: nominal invoice, fee yang terdeteksi atau berlaku, jumlah aktual yang diterima, jumlah yang seharusnya dibayar, serta selisih kekurangan atau kelebihan. Jangan menampilkan hanya status gagal tanpa rincian nominal yang dapat dipahami pengguna.
- **DISETUJUI OWNER:** Jika terjadi underpayment atau overpayment, sistem harus menyediakan jalur tindakan manual bagi Owner untuk memeriksa kasus dan mengaktifkan paket secara manual bila Owner memutuskan demikian. Aktivasi manual hanya boleh dilakukan oleh Owner melalui Admin Bot, dengan konfirmasi eksplisit dan audit log yang mencatat invoice, transaksi terkait, nominal aktual, alasan, waktu, dan hasil tindakan.
- **DISETUJUI OWNER:** Aktivasi manual oleh Owner merupakan jalur pengecualian yang terkontrol; bukan berarti sistem otomatis menganggap pembayaran kurang/lebih sebagai `COMPLETE`. Status verifikasi blockchain dan keputusan aktivasi manual harus tetap dibedakan.
- **BELUM DIPUTUSKAN:** rumus dan sumber data fee per network/provider, toleransi pembulatan, serta aturan keputusan Owner untuk jumlah kekurangan/kelebihan dan kondisi yang layak mendapat aktivasi manual.
- Mekanisme fallback ketika provider/node tidak tersedia atau status tidak dapat diverifikasi.
- Metode rate limiting, autentikasi webhook, polling, dan pemantauan integrasi.

Tidak boleh ada aktivasi paket berdasarkan status selain `COMPLETE` atau berdasarkan klaim dari aplikasi pengguna.

### Kebijakan fleksibilitas coin dan network pembayaran — DISETUJUI OWNER

- Sistem pembayaran harus fleksibel dan tidak diwajibkan mendukung seluruh network yang tersedia.
- Untuk setiap coin/token multi-network, target dukungan awal adalah **minimal 2–3 pilihan network** yang benar-benar didukung wallet penerima dan dapat diverifikasi backend.
- Tidak semua coin wajib dipaksakan memiliki 2–3 network. Jika suatu aset secara native hanya tersedia pada satu network (contohnya BTC pada Bitcoin), jangan menganggap wrapped/bridged representation sebagai aset native yang sama.
- Setiap kombinasi coin + network + token/contract address + alamat wallet merupakan konfigurasi terpisah dan harus diverifikasi sebelum diaktifkan.
- Owner/admin dapat mengaktifkan atau menonaktifkan kombinasi coin/network tanpa mengubah kode aplikasi.
- UI hanya menampilkan kombinasi yang aktif dan sudah diverifikasi. Jangan menampilkan network yang belum siap atau tidak didukung.
- Untuk Bitget Wallet, gunakan alamat penerimaan yang sesuai dengan network yang dipilih. Dukungan network pada wallet tidak dengan sendirinya membuktikan bahwa setiap token tersedia/layak digunakan pada semua network tersebut.
- Backend harus memverifikasi chain/network, aset/token, contract address (jika berlaku), alamat penerima, nominal, transaction hash, finality, dan status final `COMPLETE`.

**Catatan terminologi:** gunakan nama network kanonis seperti `BNB Smart Chain (BEP-20)`; istilah `BSC20` yang pernah disebut owner perlu dikonfirmasi sebagai BEP-20 sebelum konfigurasi produksi.

**BELUM DIPUTUSKAN:** daftar final 2–3 network untuk masing-masing coin/token, alamat wallet penerimaan per kombinasi, serta token contract address yang disetujui.

### 14.2 ATURAN KEAMANAN YANG HARUS DIJAGA

-   Jangan mengasumsikan setiap coin dapat digunakan pada setiap
    network.
-   Jangan mengasumsikan satu alamat wallet berlaku untuk semua
    kombinasi coin/network.
-   Setiap kombinasi coin/network/token contract/alamat harus diverifikasi
    secara eksplisit oleh owner sebelum diaktifkan; sistem tidak wajib
    mendukung seluruh network.
-   Admin/backend harus dapat mengaktifkan hanya pasangan coin/network
    yang sudah diverifikasi.
-   Invoice harus mencatat coin, network, alamat tujuan, jumlah,
    transaction hash, status, dan waktu.
-   Verifikasi harus mencakup network, token/asset, jumlah, alamat
    penerima, dan confirmation yang diperlukan.
-   Screenshot bukti transfer tidak cukup untuk mengaktifkan paket.

### 14.3 BELUM DIPUTUSKAN

-   Alamat wallet aktual.
-   Pasangan coin/network yang benar-benar diaktifkan.
-   Custodial/non-custodial dan arsitektur pemantauan chain.
-   Pemilihan blockchain/payment provider atau node/indexer untuk tiap network.
-   Pemilihan sumber data tepercaya dan cara teknis memantau finality aktual tiap network agar status `COMPLETE` akurat.
-   Masa berlaku invoice.
- **DISETUJUI OWNER:** Sumber kurs/harga crypto harus dapat dikonfigurasi dari backend; sistem tidak boleh mengunci sumber harga secara permanen di source code.
- **DISETUJUI OWNER:** Saat invoice dibuat, backend mengambil kurs yang berlaku dan menyimpan snapshot kurs serta hasil perhitungan nominal crypto untuk invoice tersebut. Nilai invoice yang sudah diterbitkan tidak boleh berubah mengikuti pergerakan kurs setelahnya.
- **DISETUJUI OWNER:** Perlindungan terhadap kurs yang tidak tersedia atau stale tidak boleh menghambat transaksi secara tidak perlu. Sistem harus berusaha memperoleh harga valid melalui mekanisme fallback yang telah dikonfigurasi sebelum menolak pembuatan invoice.
- **DISETUJUI OWNER:** Jika sumber utama gagal atau datanya stale, backend harus mencoba sumber cadangan yang tersedia dan tervalidasi. Jika sumber cadangan memberikan harga valid, invoice tetap dapat diterbitkan menggunakan snapshot harga tersebut.
- **DISETUJUI OWNER:** Jika tidak ada sumber yang dapat memberikan harga valid, jangan menerbitkan invoice dengan kurs yang tidak dapat dipercaya. Berikan informasi yang jelas dan opsi untuk mencoba kembali; kondisi ini tidak boleh mengubah atau membatalkan invoice yang sudah diterbitkan sebelumnya maupun menghentikan pemantauan pembayaran yang sudah dilakukan.
- **REKOMENDASI TEKNIS:** Gunakan lebih dari satu sumber kurs yang dapat dikonfigurasi, validasi umur data dan konsistensi harga, serta tetapkan ambang stale dan aturan fallback per aset/pasangan market. Detail provider, ambang, dan strategi fallback harus diuji sebelum produksi.
- **BELUM DIPUTUSKAN:** penyedia/sumber kurs yang dipilih, pasangan market yang digunakan, frekuensi pembaruan harga, aturan spread/markup (jika ada), batas umur data, dan aturan pemilihan/fallback antar-sumber.
-   Prosedur refund dan dispute.

## 15. Privasi, retensi, dan pemrosesan data

### 15.1 DISETUJUI OWNER — PEMROSESAN SEMENTARA, TANPA PENYIMPANAN KONTEN LAMA

-   Sesi/database Telegram tetap lokal di perangkat melalui TDLib.
-   Backend hanya menerima konten pesan/audio yang diperlukan untuk
    pemrosesan AI.
-   Konten pesan, audio, transkripsi, prompt/konteks pemrosesan, dan hasil
    terjemahan hanya boleh digunakan sementara untuk menyelesaikan
    permintaan yang sedang berjalan.
-   Setelah proses selesai dan hasil dikirim/dikembalikan, backend tidak
    boleh menyimpan proses lama atau konten yang sudah dieksekusi/dikirim
    secara persisten.
-   Tidak boleh ada penyimpanan permanen/riwayat konten AI di database
    Sanovabase untuk mengulang atau membaca kembali pesan yang sudah
    diproses dan dikirim.
-   Terapkan prinsip minimal/no-retention dan minimal logging.
-   Data dikirim melalui transport yang aman.
-   Kredensial Telegram tidak boleh disimpan di backend sebagai mekanisme
    sesi yang dapat memulihkan akses Telegram.
-   Audit unlink/revoke hanya boleh menyimpan metadata minimal tanpa
    rahasia sesi.

### 15.2 PENGECUALIAN DATA NON-KONTEN

Keputusan tanpa penyimpanan di atas berlaku untuk konten pesan dan data
proses AI, bukan berarti semua metadata operasional harus dihapus.
Sistem tetap memerlukan metadata minimum yang telah disetujui untuk:
-   Penghitung penggunaan/kuota dan subscription.
-   Invoice serta catatan pembayaran.
-   Audit minimal proses unlink/revoke.

Metadata tersebut tidak boleh memuat isi pesan, audio, transkripsi,
prompt, atau hasil terjemahan.

### 15.3 DISETUJUI OWNER — PEMBUANGAN SAAT GAGAL, TIMEOUT, ATAU BATAL

-   Jika pemrosesan gagal, timeout, atau dibatalkan pengguna, seluruh
    konten sementara yang terkait request tersebut wajib dibuang.
-   Konten dari request yang gagal/batal tidak boleh disimpan untuk
    automatic retry atau dipulihkan sebagai proses lama.
-   Jika pengguna ingin mencoba lagi, pengguna membuat dan mengirim
    request baru dengan content baru.
-   Aturan ini berlaku konsisten untuk konten pesan, audio, transkripsi,
    prompt/konteks, dan hasil terjemahan sementara.

### 15.4 DISETUJUI OWNER — KEAMANAN KOMUNIKASI DAN LOGGING

-   Komunikasi aplikasi Flutter dengan backend Sanovabase wajib
    menggunakan TLS.
-   Komunikasi backend Sanovabase dengan Alibaba Cloud Model Studio juga
    wajib menggunakan TLS.
-   Isi pesan, audio, transkripsi, prompt/konteks AI, dan hasil terjemahan
    tidak boleh dicatat dalam access log maupun error log.
-   Logging dan observability harus menggunakan metadata operasional
    minimum yang tidak mengungkap konten pengguna atau rahasia autentikasi.

### 15.5 DISETUJUI OWNER — API KEY DAN SECRET PROVIDER

-   API Key Alibaba Cloud Model Studio hanya boleh dibaca dari environment
    variable pada backend.
-   API Key tidak boleh ditanamkan (hardcoded) di source code.
-   API Key tidak boleh dikirim, disimpan, atau diekspos di aplikasi Flutter.
-   Konfigurasi secret/provider hanya berada pada lingkungan backend atau
    secret configuration yang dikendalikan backend.

### 15.6 DETAIL TEKNIS YANG BELUM DIPUTUSKAN

-   Mekanisme memastikan konten sementara dibuang setelah selesai, gagal,
    timeout, atau pembatalan.
-   Pencegahan konten masuk ke application logs, tracing, crash reports,
    analytics, cache, temporary files, queue, atau backup.
-   Kebijakan retensi dan pemrosesan data pada Alibaba Model Studio/provider
    AI; jangan mengklaim provider tidak menyimpan data sebelum diverifikasi.
-   Cara menangani request yang masih berjalan ketika koneksi terputus.
-   Penghapusan sementara pada memory/storage dan verifikasi purge.
-   Pengungkapan/pemberitahuan kepada pengguna tentang pemrosesan oleh
    backend dan Alibaba Model Studio.
-   Mekanisme persetujuan pengguna dan kebijakan privasi.
-   Retensi backup dan purge policy untuk metadata non-konten.

Jangan mengarang kebijakan privasi final sebelum owner memutuskan detail
teknis yang masih terbuka.

## 16. Fitur dan infrastruktur yang ditunda

Berikut tidak termasuk implementasi fase pertama kecuali owner
menyetujui perubahan: - Telegram Groups, Supergroups, Channels. - TTS. -
Audio-to-Audio. - Background translation saat aplikasi
tertutup/background. - Chat memory. - Chatbot/clone ChatGPT. -
Multi-agent. - Automation kompleks. - Telegram Bot API sebagai jalur
integrasi produk ini. - Integrasi lintas produk Sanovabase dan sistem
izin antarproduk; dapat dipertimbangkan setelah produk-produk lain
terintegrasi. - Redis/Kafka atau infrastruktur tambahan tanpa kebutuhan
yang jelas.

------------------------------------------------------------------------

### Konfigurasi Voice STT — DISETUJUI OWNER

- Provider dan model Voice STT harus dapat dikonfigurasi melalui environment variable/backend configuration.
- Mengganti provider atau model STT nantinya tidak boleh mengharuskan perubahan kode aplikasi Flutter.
- Pemilihan provider, model, endpoint, nama variabel final, serta batas audio **belum dibahas dan belum diputuskan**. Pembahasan tersebut ditunda sampai diperlukan.

### Kuota subscription dan perlindungan lonjakan request — DISETUJUI OWNER

Owner menyetujui model **kuota total selama masa aktif subscription**
(subscription-cycle quota), dengan syarat pembatasan request yang jelas
dan wajib ditegakkan backend agar penggunaan serta biaya provider tidak
membeludak.

**Aturan kuota yang disetujui**
- Kuota Text Translation dan Voice STT tetap terpisah.
- Masing-masing kuota berlaku selama masa aktif paket (contoh periode
  paket 7, 14, atau 30 hari).
- Kuota tidak di-reset setiap hari dan tidak hangus setiap tengah malam.
- Sisa kuota berakhir saat masa subscription berakhir.
- Tidak ada auto top-up atau tagihan tambahan otomatis ketika kuota habis.
- Penggunaan dan sisa kuota ditampilkan/diperbarui secara real-time.
- Backend menjadi sumber kebenaran untuk menghitung dan menegakkan kuota.

**Pengaman wajib yang disetujui sebagai persyaratan desain**
1. Hard quota terpisah untuk teks dan STT; request ditolak sebelum
   pemrosesan jika kuota tidak mencukupi.
2. Rate limit per pengguna/per perangkat dan batas global untuk
   melindungi layanan dari lonjakan atau spam request.
3. Batas concurrency per pengguna serta batas concurrency global.
4. Batas kapasitas antrean dan backpressure; sistem harus menolak atau
   menunda request secara terkendali ketika kapasitas penuh, bukan
   menerima request tanpa batas.
5. Batas ukuran input teks, durasi/ukuran audio, dan batas biaya/maksimum
   pemrosesan per request.
6. Timeout dan pembatalan proses yang benar, termasuk pembersihan data
   sementara sesuai kebijakan No Content Retention.
7. Idempotency dan pencegahan pemrosesan/pemotongan kuota ganda akibat
   retry, timeout, atau pengiriman request berulang.
8. Monitoring biaya provider, penggunaan, antrean, concurrency, error,
   serta mekanisme circuit breaker/kill switch untuk menghentikan
   pemrosesan saat terjadi anomali atau batas biaya terlampaui.
9. Penghitungan kuota dilakukan secara atomik di backend agar request
   bersamaan tidak dapat melewati sisa kuota.
10. Kegagalan yang berasal dari server/provider tidak boleh menyebabkan
    pemotongan kuota final untuk pekerjaan yang tidak berhasil. Status
    request dan penggunaan harus direkonsiliasi agar tidak terjadi
    pemotongan ganda atau kehilangan kuota pengguna.

**BELUM DIPUTUSKAN — angka batas teknis**
- Request per menit/jam per pengguna dan per perangkat.
- Maksimum request bersamaan per pengguna dan secara global.
- Maksimum antrean dan kebijakan penolakan saat antrean penuh.
- Maksimum karakter/ukuran teks per request.
- Maksimum durasi dan ukuran audio per request.
- Timeout, retry policy, dan batas percobaan.
- Ambang biaya provider, circuit breaker, dan kill-switch.
- Rumus satuan pemakaian aktual untuk teks dan STT serta cara pembulatan.

Angka-angka tersebut tidak boleh ditebak atau dianggap telah disetujui.
Sebelum implementasi produksi, tetapkan nilai numerik berdasarkan
pengujian beban, batas provider, biaya aktual, dan pengalaman penggunaan.

## 17. Daftar keputusan terbuka untuk pembahasan lanjutan

Daftar ini adalah indeks ringkas dari hal-hal yang memang belum diputuskan.
Keputusan Owner yang sudah tercatat di bagian sebelumnya tidak boleh
ditanyakan ulang atau diperlakukan sebagai keputusan terbuka.

### Produk, AI, dan bahasa
1. Model AI spesifik, endpoint, serta verifikasi ketersediaan dan biaya di Alibaba Cloud Model Studio Singapore.
2. Kriteria, threshold, dan acceptance test deteksi bahasa kontekstual.
3. Provider/model STT, format audio, batas durasi/ukuran, dan apakah transkripsi mentah ditampilkan.

### Akun, autentikasi, dan perangkat
4. Detail implementasi Telegram OIDC, device key/challenge-response, token internal, rotasi, pencabutan, replay protection, dan pencabutan koneksi lama saat pengguna berpindah perangkat. Aturan produk **1 akun = 1 koneksi aktif** sudah disetujui.
5. Detail lifecycle TDLib dan lifecycle aplikasi pada Android, iOS, Windows, dan macOS.

### Subscription, kuota, dan operasional
6. Definisi masa aktif paket 7, 14, dan 30 hari sudah disetujui: masing-masing 168, 336, dan 720 jam sejak aktivasi backend.
7. Rumus penghitungan pemakaian aktual, pembulatan, serta perilaku teknis request yang sudah diterima tetapi gagal/timeout setelah subscription berakhir.
8. Batas numerik request, karakter, durasi audio, concurrency, rate limit, kapasitas antrean, timeout, retry, ambang biaya, circuit breaker, dan kill-switch.
9. Detail implementasi Admin Bot: verifikasi webhook/update, retensi audit log, notifikasi, serta mekanisme operasional dan pemulihan akses.

### Pembayaran cryptocurrency
10. Sumber/provider kurs, pasangan market, frekuensi pembaruan, spread/markup, batas umur data, dan aturan fallback antar-sumber.
11. Provider blockchain/RPC/node/indexer untuk setiap network serta mekanisme fallback dan pemantauan.
12. Daftar final kombinasi coin/network/token contract, alamat wallet Owner, dan validasi/rotasi alamat.
13. Masa berlaku invoice untuk penerbitan invoice baru, rekonsiliasi pembayaran terlambat, fee per network, toleransi pembulatan, serta keputusan manual untuk underpayment/overpayment.
14. Penanganan transaksi yang tidak dapat dipastikan, reorganisasi chain, dan pembayaran ke alamat yang sudah tidak aktif.
15. Detail refund/dispute: bukti minimum, batas waktu pengajuan saat paket masih aktif, metode pengembalian dana, biaya jaringan, dan dampak refund terhadap paket aktif/antrean.

### Privasi, kualitas, dan produksi
16. Mekanisme purge konten sementara, pencegahan kebocoran ke log/tracing/cache/backup, retensi metadata, serta penanganan request saat koneksi terputus.
17. Kebijakan retensi/pemrosesan data Alibaba Model Studio dan disclosure/consent privasi kepada pengguna.
18. Strategi build, signing, distribusi, CI/CD, pengujian perangkat nyata, dan kesiapan produksi iOS/macOS.
19. Error handling, retry, dan pencegahan duplicate send pada integrasi Telegram/TDLib.

Semua detail di atas harus dibahas berdasarkan kebutuhan produk, hasil pengujian,
dan kondisi provider/network aktual. Rekomendasi teknis tidak otomatis menjadi
keputusan Owner.

## 18. Aturan kerja untuk implementasi/Codex

Ketika implementasi dimulai, instruksi kerja minimal harus mencakup hal
berikut:

1.  Baca dokumen ini sebelum mengubah kode.
2.  Audit repository dan laporkan kondisi aktual terlebih dahulu.
3.  Jangan menganggap fitur sudah ada hanya karena tercantum di dokumen.
4.  Jangan mengubah keputusan berstatus DISETUJUI OWNER.
5.  Jangan mengubah rekomendasi atau contoh menjadi requirement final.
6.  Untuk keputusan yang belum ada, berhenti pada titik yang memerlukan
    keputusan owner dan ajukan pertanyaan yang spesifik.
7.  Jangan melakukan perubahan public contract, database migration,
    provider eksternal, DNS, atau infrastruktur tanpa kebutuhan yang
    jelas dan persetujuan yang sesuai.
8.  Hindari refactor besar yang tidak diperlukan.
9.  Implementasikan secara bertahap dan modular.
10. Setiap tahap harus memiliki test yang relevan dan bukti hasilnya.
11. Untuk pengiriman outgoing, uji bahwa payload aktual sama persis
    dengan hasil terjemahan final yang ditampilkan.
12. Untuk unlink/revoke, uji penghapusan lokal/backend, kegagalan
    parsial, idempotency, dan audit tanpa kredensial.
13. Perbarui dokumen ini atau dokumen status implementasi saat keputusan
    berubah atau implementasi selesai.
14. Jangan mengklaim fitur selesai tanpa bukti pengujian yang sesuai.

## 19. Catatan status proyek saat dokumen ini dibuat

-   Repository `F:\Telegram Core` sebelumnya telah diperiksa Codex dan
    dinyatakan kosong (tidak ada source, Git metadata, pyproject,
    dependencies, dokumentasi, atau deployment config).
-   Pemeriksaan tersebut tidak membuat perubahan.
-   Karena itu, dokumen ini adalah baseline keputusan produk. Dokumen
    ini tidak menyatakan bahwa implementasi sudah dimulai atau fitur
    telah selesai.
-   Langkah berikutnya adalah memasukkan dokumen ini ke repository dan
    melanjutkan pembahasan dari bagian **17. Daftar keputusan terbuka**.

------------------------------------------------------------------------

**Akhir dokumen.**\
**Prinsip utama:** keputusan owner harus dipertahankan; hal yang belum
diputuskan harus tetap ditandai belum diputuskan; tidak boleh ada asumsi
yang diam-diam berubah menjadi requirement.

### Autentikasi Telegram dan keamanan identitas akun — DISETUJUI OWNER

Owner menyetujui rancangan keamanan berikut sebagai arah desain autentikasi Sanovabase:

1. **Telegram Login OIDC** digunakan untuk membuktikan kepemilikan/kontrol akun Telegram. Gunakan Authorization Code Flow dengan PKCE (S256), serta validasi identitas di backend.
2. **Validasi identitas di backend** wajib memverifikasi tanda tangan ID token menggunakan JWKS Telegram dan memeriksa issuer, audience, masa berlaku, serta parameter keamanan alur seperti `state` dan `nonce`.
3. **Pemeriksaan kecocokan akun lokal**: aplikasi membandingkan identitas Telegram hasil OIDC dengan identitas akun TDLib lokal melalui `getMe`. Ketidakcocokan harus menghentikan proses autentikasi/penggunaan akun tersebut.
4. **Device Key**: aplikasi membuat pasangan kunci per instalasi/perangkat. Private key disimpan di penyimpanan aman OS; public key didaftarkan ke backend. Backend menggunakan challenge-response untuk membuktikan kepemilikan private key.
5. **Internal Token Sanovabase**: setelah identitas Telegram dan perangkat tervalidasi, backend menerbitkan token internal yang terikat pada identitas Telegram terverifikasi dan Device Key. Rancangan token harus mencakup access token berumur pendek, refresh-token rotation, pencabutan token/perangkat, dan perlindungan terhadap replay/pencurian token melalui proof-of-possession atau mekanisme setara.
6. **Batas kepercayaan**: backend tidak boleh mempercayai Telegram User ID mentah yang dikirim Flutter sebagai bukti identitas. Backend hanya menggunakan identitas dari token OIDC yang telah diverifikasi.
7. **Rahasia dan kredensial**: Telegram OIDC client secret hanya berada di backend environment/secret manager. Telegram session, TDLib auth key/session string, password, dan OTP tidak boleh dikirim atau disimpan di backend untuk tujuan identifikasi akun.
8. **Platform**: gunakan dukungan/native SDK OIDC pada Android dan iOS bila sesuai; Windows dan macOS dapat menggunakan alur OIDC melalui system browser dengan mekanisme callback yang aman.

**Catatan batas keamanan yang wajib dipertahankan:** OIDC membuktikan kontrol atas akun Telegram, tetapi tidak dengan sendirinya membuktikan bahwa sesi TDLib lokal yang aktif adalah akun yang sama. Pemeriksaan `getMe` di aplikasi diperlukan. Namun, klien yang telah dimodifikasi dapat berbohong tentang akun TDLib lokalnya; attestation perangkat/platform dapat menambah sinyal kepercayaan pada platform yang mendukungnya, tetapi tidak menghilangkan seluruh risiko pada desktop. Jangan mengklaim perlindungan absolut.

**Status:** arah rancangan autentikasi di atas DISETUJUI OWNER. Detail implementasi, pilihan pustaka/SDK per platform, format token, masa berlaku dan rotasi, mekanisme attestation, threat model, serta pengujian keamanan masih harus dirancang dan diverifikasi sebelum dianggap selesai.

## Admin Panel melalui Telegram Bot — DISETUJUI OWNER

### Keputusan utama
- Seluruh fungsi Admin Panel Sanovabase diakses **hanya melalui Telegram Bot**.
- Tidak dibuat Admin Web Panel untuk tahap produk ini.
- Telegram Bot adalah antarmuka administrasi; backend Sanovabase tetap menjadi sumber kebenaran untuk data, validasi, otorisasi, dan perubahan operasional.
- Owner harus dapat memantau dan mengelola operasional tanpa membongkar source code atau meminta perubahan kode untuk pekerjaan administrasi rutin.
- Konfigurasi operasional yang memang perlu berubah (misalnya alamat wallet, coin/network aktif, paket, kuota, dan batas operasional) harus dikelola melalui fungsi admin yang terotorisasi, bukan hardcoded di source code.

### Visibilitas pengguna dan subscription
Bot admin harus menyediakan pencarian/daftar dan detail pengguna terdaftar, sekurang-kurangnya menampilkan:
- Identitas akun Telegram yang telah diverifikasi backend (ID internal dan Telegram User ID yang didapat dari sumber autentikasi tepercaya).
- Status akun dan status perangkat/sesi Sanovabase yang relevan.
- Paket aktif, tanggal mulai dan berakhir, serta paket yang sedang mengantre.
- Kuota teks dan STT: total, terpakai, tersisa, dan rincian periode.
- Status pembayaran/invoice terkait dan referensi transaksi yang diperlukan untuk audit.
- Status penggunaan/limit dan indikator pembatasan atau anomali yang relevan.
- Riwayat tindakan administrasi yang memengaruhi akun, subscription, pembayaran, atau kuota.

Informasi yang ditampilkan harus berupa metadata operasional. Bot admin tidak boleh menampilkan atau menyimpan isi pesan Telegram, audio, transkripsi, prompt, atau hasil terjemahan pengguna, sesuai keputusan No Content Retention.

### Pengelolaan operasional melalui bot
Fungsi admin yang perlu disediakan:
1. **Dashboard/ringkasan:** jumlah pengguna terdaftar, pengguna aktif, subscription aktif/kedaluwarsa, paket dalam antrean, invoice menunggu/verifikasi/COMPLETE/gagal, penggunaan kuota, serta ringkasan biaya provider jika tersedia.
2. **Pengguna:** cari pengguna, lihat profil operasional, status subscription/perangkat, kuota, dan invoice.
3. **Paket dan subscription:** kelola katalog paket, harga, kuota teks/STT, masa aktif, aktivasi yang telah diverifikasi, antrean, serta status kedaluwarsa. Perubahan tidak boleh mengubah paket yang sudah dibayar secara retroaktif kecuali ada prosedur admin yang eksplisit dan tercatat.
4. **Wallet dan pembayaran:** tambah/ubah/nonaktifkan alamat penerimaan per kombinasi coin/network/token; mengaktifkan hanya kombinasi yang telah diverifikasi; melihat invoice dan status transaksi; melakukan pemeriksaan ulang transaksi; melihat alasan transaksi belum COMPLETE.
5. **Support dan penyelesaian masalah:** melihat kasus/keluhan operasional, mencatat kategori masalah, status, catatan admin non-konten, tindakan yang dilakukan, dan hasil verifikasi. Sediakan mekanisme untuk menandai kasus open, in progress, resolved, atau rejected.
6. **Kuota dan limit:** melihat penggunaan, mengatur batas operasional yang memang boleh dikonfigurasi, serta melakukan koreksi kuota hanya melalui tindakan khusus yang memiliki alasan dan audit trail.
7. **Operasional provider:** melihat health/status integrasi, error code non-sensitif, antrean, concurrency, timeout, rate-limit, circuit breaker, dan ringkasan biaya; menyediakan tindakan aman seperti pause/resume pemrosesan bila diperlukan.
8. **Audit:** melihat siapa melakukan tindakan, kapan, objek yang diubah, nilai sebelum/sesudah yang aman dicatat, alasan, dan hasil tindakan.
9. **Notifikasi:** mengirim pemberitahuan operasional kepada owner tentang pembayaran COMPLETE, anomali, antrean penuh, provider down, lonjakan biaya, dan kegagalan kritis.

### Keamanan Admin Bot — persyaratan wajib
- Bot hanya menerima perintah administrasi melalui private chat; administrasi dari grup ditolak.
- Otorisasi berdasarkan Telegram numeric user ID yang diperoleh dari update Telegram tepercaya dan didaftarkan secara aman sebagai owner/admin. Jangan mengandalkan username Telegram sebagai satu-satunya bukti otorisasi karena username dapat berubah.
- Hanya owner/admin yang secara eksplisit diizinkan yang dapat menjalankan perintah. Daftar admin dan hak akses harus dikelola backend.
- Bot token dan secret webhook disimpan hanya di backend environment/secret manager, tidak di source code atau Flutter.
- Webhook harus divalidasi (misalnya menggunakan secret token Telegram) dan endpoint admin harus memverifikasi identitas/otorisasi pada setiap tindakan.
- Terapkan role-based access control untuk membatasi tindakan admin; tindakan berisiko tinggi hanya untuk owner.
- Tindakan sensitif (mengubah alamat wallet, mengaktifkan network, koreksi kuota, mengubah paket/harga, suspend akun, refund manual, atau perubahan konfigurasi keamanan) wajib meminta konfirmasi eksplisit sebelum dijalankan.
- Tindakan finansial dan destruktif harus idempotent, tercatat dalam audit log, dan menampilkan hasil aktual; bot tidak boleh menyatakan berhasil sebelum backend mengonfirmasi.
- Jangan pernah meminta, menampilkan, atau menyimpan seed phrase, private key wallet, password, OTP, Telegram session/TDLib auth key, atau secret provider melalui chat bot.
- Pesan bot tidak boleh memuat konten pengguna yang dilarang disimpan; tampilkan metadata minimum dan redaksi rahasia.
- Sediakan perlindungan terhadap replay, duplicate callback, brute force, penyalahgunaan command, serta pencabutan akses admin/perangkat.

### Batasan dan status
- **DISETUJUI OWNER:** Telegram Bot sebagai satu-satunya antarmuka Admin Panel; kebutuhan visibilitas pengguna, paket, kuota, pembayaran, dan penyelesaian masalah tanpa perubahan source code untuk operasional rutin.
- **DISETUJUI OWNER:** Pada tahap pertama hanya ada **satu akun Owner** yang memiliki kendali Admin Bot. Tidak ada admin tambahan atau operator lain. Kendali administratif berada pada owner.
- **DISETUJUI OWNER:** Pemulihan kendali Owner menggunakan mekanisme bootstrap/pemulihan terenkripsi tambahan yang dijalankan melalui repository, dengan password khusus yang dibuat oleh Owner. Mekanisme ini merupakan opsi pemulihan jika akun Telegram Owner hilang, bukan persyaratan untuk menjalankan aplikasi.
- **DISETUJUI OWNER:** Password untuk mekanisme bootstrap/pemulihan ini harus khusus dan berbeda dari password akun Telegram maupun password lain yang Owner gunakan. Password dimasukkan Owner secara lokal saat menjalankan prosedur pemulihan dari repository.
- **DISETUJUI OWNER:** Mekanisme bootstrap/pemulihan ini tidak wajib tersedia selama pengembangan dan tidak boleh menghambat, menunda, atau menjadi blocker untuk penyelesaian maupun peluncuran produk.
- **DISETUJUI OWNER:** Mekanisme tersebut dapat dibuat setelah aplikasi dinyatakan siap dan sudah live di produksi, sebagai opsi pemulihan apabila akun Telegram Owner hilang.
- **REKOMENDASI KEAMANAN:** Password pemulihan tidak disimpan dalam repository, source code, file konfigurasi yang di-commit, log, atau backend. Repository hanya menyediakan mekanisme/tool pemulihan; Owner memasukkan password secara lokal saat menjalankannya. Detail derivasi kunci, algoritma, format artefak pemulihan, dan prosedur validasinya dapat dirancang dan diuji pada tahap pasca-live.
- **REKOMENDASI DESAIN:** dashboard ringkasan, modul pengguna/subscription, pembayaran/wallet, support case, limit/provider operations, audit, dan notifikasi seperti daftar di atas menjadi cakupan awal yang disarankan.
- **DISETUJUI OWNER:** Bootstrap awal Owner dilakukan dengan cara normal melalui konfigurasi deployment/backend: Telegram Numeric User ID Owner ditetapkan secara eksplisit sebagai identitas Owner yang diizinkan mengakses Admin Bot. Akses Admin Bot hanya untuk Owner; tidak ada pendaftaran Owner otomatis dari pengguna pertama atau pengguna umum.
- **REKOMENDASI KEAMANAN:** Backend memvalidasi identitas pengirim dari Telegram update yang tepercaya dan mencocokkannya dengan Owner ID yang dikonfigurasi; jangan mempercayai username atau ID yang dikirim sebagai input bebas dari klien.
- **BELUM DIPUTUSKAN:** detail teknis verifikasi update/webhook Telegram, mekanisme enkripsi/pemulihan pasca-live, kebijakan retensi audit log, serta daftar notifikasi.
- Admin Bot tidak boleh menjadi jalur untuk membaca isi chat Telegram atau riwayat terjemahan pengguna.


### Voice input interaction — owner-approved
- Tombol MIC mengikuti interaksi familiar Telegram: pengguna menekan dan menahan MIC untuk merekam, lalu melepasnya untuk mengakhiri rekaman.
- Melepas MIC **tidak boleh langsung mengirim voice/audio ke Telegram**.
- Setelah rekaman selesai, audio hanya diproses untuk STT dan penerjemahan. Audio/voice asli tidak dikirim sebagai pesan Telegram.
- Setelah pemrosesan, tampilkan satu blok Voice Translation yang memuat transkripsi asli untuk ditinjau dan hasil terjemahan.
- Pengguna dapat mengedit hasil terjemahan sebelum mengirim.
- Saat pengguna menekan Send, **hanya teks terjemahan final (termasuk hasil edit pengguna) yang dikirim ke Telegram**.
- Jangan mengirim voice asli dan teks terjemahan sebagai dua pesan, jangan mengirim keduanya sekaligus, dan jangan mengirim transkripsi mentah sebagai fallback.
- Jika STT atau penerjemahan gagal, atau hasil terjemahan kosong, pengiriman diblokir; jangan mengirim audio asli maupun transkripsi mentah.
- Acceptance criterion: satu aksi Voice Translation yang berhasil menghasilkan paling banyak satu pesan Telegram, yaitu teks terjemahan final yang dikonfirmasi pengguna. Tidak ada voice/audio asli yang terkirim.

### Usage metering — actual consumption (owner-approved)
- Penggunaan kuota harus dihitung berdasarkan pemakaian aktual yang benar-benar diproses, bukan angka perkiraan atau pembulatan yang merugikan pengguna.
- **Text Translation:** kurangi kuota berdasarkan jumlah karakter aktual pada teks sumber yang benar-benar diproses.
- **STT:** kurangi kuota berdasarkan durasi audio aktual yang benar-benar diproses, dengan presisi per detik; jangan membulatkan ke menit penuh. Contoh: audio 1 menit 20 detik mengurangi 1 menit 20 detik kuota.
- Text Translation dan STT tetap menggunakan saldo kuota terpisah.
- Backend menjadi sumber kebenaran untuk pengukuran dan pencatatan penggunaan; klien tidak boleh menentukan atau mengubah angka pemakaian.
- Jika pemrosesan gagal atau hanya sebagian audio yang benar-benar diproses, pencatatan harus mencerminkan pemakaian aktual yang dapat dibuktikan, bukan otomatis menagih durasi penuh. Detail teknis pengukuran dan rekonsiliasi provider tetap perlu diverifikasi saat implementasi.


### Quota exhaustion during an in-flight request — owner-approved clarification
- Jika request AI sudah diterima dan sedang diproses secara sah sebelum kuota paket habis, request yang sedang berjalan tersebut diselesaikan; jangan memutusnya di tengah proses hanya karena saldo kuota mencapai batas selama request berlangsung.
- Setelah request yang sedang berjalan selesai, hentikan penerimaan/pemrosesan request AI baru untuk jenis kuota yang sudah habis sampai pengguna memiliki kuota/paket aktif kembali.
- Setelah kuota AI habis, aplikasi dan seluruh fungsi Telegram normal tetap dapat digunakan. Yang dinonaktifkan hanya fitur/layanan AI yang kuotanya habis.
- Jangan menghalangi pengguna membaca chat, mengirim pesan Telegram biasa, membalas, meneruskan, atau menggunakan fungsi Telegram standar.
- Jangan mengirim teks sumber secara otomatis sebagai pengganti terjemahan ketika kuota habis.
- Text Translation dan STT tetap independen: habisnya satu jenis kuota tidak menonaktifkan jenis AI lain yang masih memiliki kuota.

### Request limits, concurrency isolation, and queueing — owner-approved
- Backend wajib membatasi request AI agar beban provider dan infrastruktur tetap terkendali.
- Request dari satu pengguna tidak boleh menghabiskan kapasitas bersama atau mengganggu, menunda secara tidak wajar, atau memblokir request pengguna lain.
- Terapkan isolasi dan fairness antar-pengguna: batas concurrency per pengguna serta pengelolaan kapasitas global harus bekerja bersama.
- Request yang melampaui concurrency pengguna dapat masuk antrean terbatas/berumur pendek; jangan membuat antrean tanpa batas.
- Jika antrean penuh atau request tidak dapat diterima dengan aman, backend harus menolak secara terkontrol dan mengembalikan informasi bahwa pengguna dapat mencoba lagi.
- Kegagalan, lonjakan request, atau antrean milik satu pengguna tidak boleh menjatuhkan atau mengunci pemrosesan pengguna lain.
- Penentuan angka konkret untuk concurrency per pengguna, kapasitas global, panjang/waktu tunggu antrean, rate limit, dan kebijakan penolakan masih terbuka dan harus ditetapkan berdasarkan pengujian beban serta batas aktual provider.

### AI request retry and cancellation — owner-approved
- Retry harus mengikuti status dan tindakan pengguna.
- Sistem boleh melakukan retry otomatis secara terbatas hanya selama request masih aktif dan belum dibatalkan pengguna.
- Ketika pengguna membatalkan request, seluruh retry yang belum berjalan harus dihentikan dan hasil terlambat tidak boleh dikirim sebagai pesan.
- Pengguna dapat memilih Retry secara manual untuk mencoba kembali setelah kegagalan.
- Retry otomatis maupun manual tidak boleh menyebabkan pesan Telegram terkirim dua kali.
- Pengiriman pesan harus menggunakan mekanisme idempotensi/rekonsiliasi status agar timeout atau respons yang tidak pasti tidak memicu pengiriman duplikat.
- Batas jumlah retry, jeda/backoff, klasifikasi error yang dapat di-retry, dan detail idempotensi masih merupakan keputusan teknis yang perlu ditetapkan dan diuji.

### Request cancellation and quota accounting — owner-approved
- Ketika pengguna menekan Cancel, backend harus segera menandai request sebagai dibatalkan, menghentikan pekerjaan lanjutan, dan membatalkan pemrosesan di provider AI jika provider mendukung pembatalan.
- Jika provider tidak mendukung pembatalan atau pekerjaan yang sudah dikirim tidak dapat dihentikan, backend tetap harus mencegah hasil request yang sudah dibatalkan ditampilkan sebagai hasil aktif atau dikirim ke Telegram.
- **Pemakaian yang benar-benar sudah diproses sebelum pembatalan tetap dihitung ke kuota**, berdasarkan actual usage yang dapat dibuktikan.
- Bagian yang belum diproses dan berhasil dihentikan tidak boleh ditagihkan sebagai pemakaian.
- Jika provider hanya memberikan angka pemakaian final setelah request selesai, backend harus merekonsiliasi angka aktual tersebut ketika tersedia; jangan menebak atau membebankan seluruh request tanpa bukti pemakaian.
- Pembatalan harus menghentikan retry otomatis dan mencegah pengiriman pesan ganda atau hasil terlambat.

### Provider-side failure and quota charging — owner-approved
- Jika request gagal karena gangguan atau kegagalan yang berasal dari provider AI, dan provider tidak menghasilkan pemrosesan berhasil yang dapat ditagihkan, kuota pengguna **tidak dipotong**.
- Kegagalan provider tidak boleh membebani kuota pengguna hanya karena request sempat dikirim ke provider.
- Backend harus mencatat status kegagalan dan alasan teknis secara aman tanpa menyimpan konten pesan, audio, transkripsi, prompt, atau hasil terjemahan.
- Jika provider melaporkan pemakaian aktual meskipun respons berstatus gagal, backend harus merekonsiliasi status dan bukti pemakaian sesuai kontrak provider sebelum menentukan billing; jangan menebak atau memotong kuota secara otomatis tanpa aturan yang tervalidasi.


### Temporary conversation context for translation — owner-approved
- AI boleh menerima konteks beberapa pesan sebelumnya yang relevan agar dapat memahami makna, kata ambigu, slang, dan percakapan campuran bahasa dengan lebih akurat.
- Konteks hanya digunakan sementara untuk memproses permintaan terjemahan yang sedang berlangsung.
- Sanovabase backend tidak boleh menyimpan konteks percakapan, isi pesan, prompt/konteks yang dikirim ke AI, atau hasil terjemahan sebagai riwayat permanen.
- Setelah pemrosesan selesai atau dibatalkan, data konten sementara harus dibuang sesuai kebijakan No Content Retention.
- Konteks harus dibatasi pada pesan yang relevan dan secukupnya; batas jumlah pesan/token dan aturan pemilihan konteks ditetapkan dalam desain teknis serta pengujian.


### Per-chat conversation context isolation — owner-approved
- Konteks percakapan wajib dipisahkan secara ketat berdasarkan identitas chat Telegram, bukan hanya berdasarkan akun Telegram pengguna.
- Pesan dari Chat A hanya boleh menjadi konteks untuk permintaan terjemahan di Chat A; pesan dari Chat B hanya boleh menjadi konteks untuk Chat B.
- Kesamaan akun Telegram pemilik tidak boleh menyebabkan konteks dari dua chat berbeda digabungkan atau saling digunakan.
- Isolasi ini berlaku untuk private chat pada Phase 1 dan harus ditegakkan pada pemilihan konteks, pemrosesan request, antrean, cache, serta seluruh data sementara.
- Konteks tetap bersifat sementara sesuai keputusan Temporary Conversation Context dan No Content Retention; tidak disimpan sebagai riwayat permanen di backend Sanovabase.
- Acceptance criterion: tidak ada pesan, konteks, atau data sementara dari satu chat yang dapat masuk ke prompt atau hasil terjemahan chat lain, meskipun kedua chat berada di bawah akun Telegram yang sama.


### Independent language settings per chat — owner-approved
- Setiap chat menggunakan bahasa target yang ditetapkan pengguna untuk chat tersebut.
- Perubahan bahasa target di satu chat hanya berlaku untuk chat itu dan tidak boleh mengubah bahasa target chat lain.
- Pengaturan bahasa global tetap menjadi default untuk chat yang belum memiliki override sendiri.
- Jika pengguna menetapkan override pada Chat A, Chat B tetap menggunakan pengaturan Chat B (atau default global jika belum diubah).
- Backend dan Flutter harus menyimpan serta menerapkan pengaturan berdasarkan identitas chat, bukan hanya berdasarkan identitas akun Telegram.
- Acceptance criterion: mengubah bahasa target Chat A tidak mengubah konfigurasi maupun perilaku terjemahan Chat B.


### Global per-chat independence principle — owner-approved
- Prinsip produk: seluruh konfigurasi dan state yang bersifat spesifik percakapan harus independen untuk setiap chat Telegram. Satu akun Telegram tidak berarti semua chat berbagi konfigurasi.
- Tidak boleh ada kebocoran atau pencampuran konfigurasi, preferensi, konteks, status, draft, antrean, maupun perilaku antar-chat.
- Cakupan independensi per-chat meliputi, setidaknya: bahasa target dan override bahasa, deteksi/perubahan bahasa dan konfirmasi, preferensi terjemahan, Auto Translate Incoming, status Send Directly jika kelak ada pengaturan per-chat (saat ini tetap global sesuai keputusan yang sudah disetujui), draft dan hasil terjemahan, konteks sementara, serta status request/cancellation/retry yang terkait dengan pesan/chat.
- Aturan ini tidak membatalkan keputusan yang secara eksplisit ditetapkan global. Pengaturan yang telah disetujui sebagai global tetap global; pengaturan yang ditetapkan per-chat harus benar-benar terisolasi per-chat. Jangan mengubah cakupan global/per-chat tanpa persetujuan Owner.
- Identitas chat Telegram harus menjadi bagian dari kunci pemisahan state dan data sementara. Identitas akun saja tidak cukup.
- Acceptance criterion umum: mengubah pengaturan atau menjalankan proses di Chat A tidak boleh mengubah konfigurasi, konteks, draft, request, atau perilaku Chat B, meskipun kedua chat berada di bawah akun Telegram yang sama.
- Tujuan utama: pengalaman pengguna konsisten, dapat diprediksi, dan bebas dari efek samping antar-chat.

### Client connectivity failure and quota charging — owner-approved
- Jika koneksi internet pengguna terputus setelah request telah diteruskan ke provider AI dan provider benar-benar memproses atau menagihkan request tersebut, pemakaian tetap dihitung ke kuota pengguna meskipun hasil tidak berhasil diterima oleh aplikasi.
- Dasar pemotongan adalah pemakaian aktual yang ditagihkan/dilaporkan provider atau bukti pemakaian aktual yang dapat direkonsiliasi, bukan sekadar asumsi bahwa request pasti diproses.
- Jika request belum pernah diteruskan ke provider, atau terbukti provider tidak memproses dan tidak menagihnya, kuota tidak dipotong.
- Jika koneksi terputus dan status pemrosesan belum diketahui, backend harus merekonsiliasi status/pemakaian provider sebelum menetapkan pemotongan; jangan menganggap otomatis gratis atau otomatis menagih seluruh batas request.
- Kebijakan ini membedakan kegagalan provider tanpa pemakaian yang dapat ditagihkan (tidak memotong kuota) dari request yang sudah diproses/ditagihkan provider tetapi hasilnya gagal sampai ke pengguna (tetap memotong sesuai pemakaian aktual).

### Incoming media handling in Phase 1 — owner-approved
- Phase 1 mengabaikan media masuk sebagai objek yang perlu dipahami atau diterjemahkan oleh AI.
- Sanovabase tidak melakukan OCR gambar, analisis gambar/video, pemahaman dokumen, atau pemrosesan media masuk lainnya pada Phase 1.
- Alasannya: kemampuan tersebut memerlukan skill/tool tambahan dan model khusus/pendukung yang berada di luar cakupan AI Translation Phase 1.
- Media masuk tetap mengikuti perilaku Telegram normal; jangan mengklaim atau menampilkan bahwa isi media telah diterjemahkan.
- Dukungan pemrosesan media dapat dipertimbangkan sebagai pengembangan terpisah setelah kebutuhan skill/tool, model, biaya, privasi, dan batas implementasinya ditinjau.

### Telegram-native user experience — owner-approved
- Pengalaman utama Sanovabase harus terasa seperti menggunakan Telegram, bukan seperti aplikasi AI/dashboard yang terpisah.
- Pertahankan pola interaksi, navigasi, struktur daftar chat, tampilan percakapan, bubble pesan, composer, dan perilaku dasar yang familier bagi pengguna Telegram sejauh didukung oleh implementasi TDLib dan pedoman platform.
- Fitur Sanovabase seperti terjemahan, preview/edit, Voice-to-Text Translation, status pemrosesan, dan pengaturan bahasa harus terintegrasi secara kontekstual ke dalam pengalaman chat, bukan memaksa pengguna berpindah ke dashboard atau alur aplikasi lain.
- Jangan mengubah perilaku inti Telegram tanpa alasan produk yang jelas; perubahan khusus Sanovabase harus konsisten, mudah dipahami, dan tidak mengganggu kebiasaan pengguna.
- Tampilan tetap merupakan produk Sanovabase yang menggunakan Telegram/TDLib; jangan menyesatkan pengguna seolah-olah aplikasi ini adalah aplikasi resmi Telegram.
- Acceptance criterion: pengguna dapat menjalankan alur komunikasi dan penerjemahan utama dengan rasa penggunaan yang konsisten dengan Telegram, tanpa UI dashboard AI terpisah atau navigasi yang tidak perlu.

### Telegram-style theme behavior — owner-approved
- Tampilan Light/Dark Sanovabase harus mengikuti tema yang digunakan Telegram/perangkat secara otomatis sejauh integrasi platform memungkinkan.
- Jangan membuat sistem tema atau pengaturan visual terpisah yang tidak perlu dan memaksa pengguna mengatur hal yang sama dua kali.
- Prioritaskan konsistensi visual dan perilaku dengan Telegram: warna, kontras, tipografi, spacing, navigasi, komponen chat, dan transisi tema harus terasa familier.
- Jika preferensi tema Telegram dapat dibaca secara andal melalui integrasi yang tersedia, gunakan preferensi tersebut; jika tidak, ikuti tema sistem operasi sebagai fallback yang konsisten dan jangan mengklaim membaca pengaturan internal Telegram.
- Perubahan tema harus diterapkan konsisten di seluruh aplikasi tanpa mengubah konfigurasi atau state per-chat.

### Notification behavior and duplicate prevention — owner-approved
- Notifikasi pesan masuk harus mengikuti perilaku notifikasi Telegram yang normal dan familier.
- Sanovabase tidak boleh menghasilkan notifikasi kedua untuk pesan masuk yang sama jika notifikasi Telegram sudah ditangani oleh integrasi/aplikasi.
- Cegah notifikasi duplikat yang mengganggu pengguna, termasuk akibat event TDLib berulang, sinkronisasi, reconnect, retry, atau pemrosesan terjemahan.
- Status terjemahan/pemrosesan tidak boleh memunculkan notifikasi pesan baru yang seolah-olah merupakan pesan Telegram kedua.
- Jika notifikasi status terjemahan kelak diperlukan, notifikasi tersebut harus benar-benar opsional dan tidak boleh menduplikasi notifikasi pesan masuk; cakupan dan desainnya memerlukan keputusan Owner tersendiri.
- Acceptance criterion: satu pesan Telegram masuk menghasilkan paling banyak satu notifikasi pesan masuk yang relevan, tanpa notifikasi tambahan dari Sanovabase untuk pesan yang sama.

### Telegram message status indicators and duplicate prevention — owner-approved
- Indikator status pesan harus mengikuti status asli yang diberikan Telegram/TDLib; Sanovabase tidak boleh membuat atau mengarang status terkirim, diterima, atau dibaca sendiri.
- Tampilan dan perilakunya harus konsisten dengan pengalaman Telegram sejauh didukung oleh status dan kemampuan TDLib.
- Satu pesan Telegram harus direpresentasikan sebagai satu pesan dengan satu identitas; proses terjemahan tidak boleh membuat pesan Telegram kedua atau indikator status duplikat.
- Event status yang berulang, sinkronisasi, reconnect, atau retry harus ditangani secara idempoten agar tidak menghasilkan duplikasi UI, status, atau notifikasi.
- Acceptance criterion: satu pesan Telegram tetap satu pesan; statusnya bersumber dari Telegram/TDLib; tidak ada pesan, indikator, atau notifikasi duplikat akibat fitur Sanovabase.

### Native Telegram message interactions and single-device deduplication — owner-approved
- Interaksi pesan standar harus disamakan dengan pengalaman Telegram sejauh didukung oleh Telegram/TDLib, termasuk Reply, Forward, Edit, Delete, Copy, dan Select Message.
- Kehadiran terjemahan tidak boleh merusak, mengganti, atau menggandakan fungsi standar tersebut.
- Satu pesan Telegram harus tetap menjadi satu pesan/identitas pada satu perangkat; jangan membuat bubble, baris, atau pesan Telegram kedua hanya untuk menampilkan terjemahan.
- Terjemahan ditampilkan sebagai bagian dari representasi pesan yang sama sesuai keputusan UI yang telah disetujui (teks asli di atas, terjemahan di bawah).
- Event TDLib berulang, sinkronisasi, reconnect, retry, dan pembaruan status harus ditangani secara idempoten agar tidak menghasilkan duplikasi pesan, bubble, indikator, atau notifikasi pada perangkat yang sama.
- Pertahankan perilaku dasar Telegram; jangan meminta Owner menentukan mekanisme implementasi frontend untuk fungsi standar. Tim implementasi harus memilih mekanisme teknis yang tepat dan membuktikan kesesuaiannya melalui pengujian.
- Acceptance criterion: pada satu perangkat, setiap pesan Telegram hanya tampil satu kali; fungsi standar Telegram tetap bekerja; terjemahan tampil di dalam pesan yang sama; tidak ada duplikasi akibat fitur Sanovabase.

### Crypto invoice expiry and UI countdown — owner-approved
- Masa berlaku invoice pembayaran adalah **30 menit** sejak invoice dibuat.
- UI wajib menampilkan informasi masa berlaku secara jelas: **"Invoice berlaku selama 30 menit"** serta countdown/waktu tersisa yang diperbarui selama invoice masih aktif.
- Tampilkan waktu kedaluwarsa atau sisa waktu dengan zona waktu/perhitungan yang konsisten; backend menjadi sumber kebenaran untuk waktu pembuatan dan status expiry, bukan jam perangkat pengguna.
- Setelah 30 menit, invoice dapat ditandai EXPIRED untuk keperluan status pembayaran dan UI.
- Status EXPIRED tidak boleh otomatis membatalkan pembayaran on-chain yang valid dan telah disepakati dalam kebijakan late payment: transaksi yang cocok dengan invoice dan mencapai finality tetap harus direkonsiliasi dan dapat mengaktifkan paket meskipun terdeteksi setelah waktu invoice habis.
- UI harus menjelaskan bahwa invoice memiliki batas waktu 30 menit, tetapi pengguna tidak boleh diberi kesan bahwa dana yang valid otomatis hangus setelah batas waktu tersebut.\n\n### Crypto payment amount, fee-inclusive display, and discrepancy handling — owner-approved
- UI cukup menampilkan **nominal aktual yang harus ditransfer**, dan nominal tersebut harus sudah memperhitungkan fee yang relevan agar pengguna mengetahui jumlah pembayaran yang benar sejak awal.
- Jangan menampilkan nominal invoice seolah-olah itu jumlah final jika fee dapat menyebabkan jumlah yang diterima backend menjadi lebih kecil. Backend harus menghitung/menetapkan jumlah transfer yang diperlukan sehingga nominal yang diharapkan diterima sesuai dengan kewajiban pembayaran invoice.
- Tujuannya mencegah pembayaran dinilai kurang hanya karena fee jaringan, exchange, atau wallet memotong jumlah yang ditransfer/diterima.
- Backend tetap memverifikasi jumlah aktual yang diterima di blockchain terhadap jumlah pembayaran yang diharapkan untuk invoice tersebut.
- Jika jumlah aktual yang diterima kurang atau lebih, kasus tersebut masuk **manual review Owner melalui Admin Bot**; jangan otomatis mengaktifkan paket dan jangan membuat keputusan otomatis yang rapuh untuk selisih kecil.
- Tidak ada toleransi otomatis yang disetujui untuk selisih nominal. Bahkan selisih sangat kecil (contoh USD 0.001) ditandai untuk proses manual Owner, bukan dibiarkan mengganggu operasional melalui penolakan otomatis atau rangkaian error.
- UI menampilkan instruksi jumlah transfer final yang harus dibayar; rincian fee internal tidak perlu memenuhi layar dengan informasi tambahan jika tidak diperlukan pengguna.
- Status verifikasi blockchain dan keputusan manual Owner harus tetap dipisahkan serta tercatat dalam audit log. Manual activation hanya dilakukan setelah keputusan eksplisit Owner.

### Phase 1 supported blockchain networks and multi-asset addresses — owner-approved
- Daftar network yang ditetapkan Owner untuk dukungan pembayaran: **BNB, ETH, SOL, TRX, BTC, POLYGON**.
- Daftar aset pembayaran yang telah diberikan Owner tetap: **USDT, ETH, BTC, BNB, USDC**.
- Alamat penerimaan dikelola berdasarkan network, bukan harus membuat alamat wallet terpisah untuk setiap token.
- Satu alamat pada suatu network dapat menerima beberapa aset/token yang kompatibel dengan network tersebut. Contoh: satu alamat BNB Chain dapat digunakan untuk menerima BNB serta token seperti USDT dan USDC pada network itu, selama token/standar yang tepat didukung.
- Backend tetap harus mengidentifikasi pembayaran berdasarkan network, aset, dan untuk token kontrak token yang tepat, selain alamat tujuan, jumlah, dan transaction hash. Kesamaan alamat tidak berarti semua token atau network dapat dipertukarkan.
- UI hanya menampilkan kombinasi network dan aset yang benar-benar dikonfigurasi serta diverifikasi Owner. Tidak perlu memaksa semua aset tersedia di semua network.
- Jangan mengubah daftar network yang disetujui ini atau meminta Owner mengulang daftar. Detail teknis identifier/standar token per network dicatat dalam konfigurasi pembayaran saat implementasi dan diverifikasi sebelum network/token diaktifkan.
