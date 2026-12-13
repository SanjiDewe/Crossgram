# Telegram Native Features Implementation Plan

Branch kerja: `codex/telegram-native-features`

Base branch: `codex/unigram-ui-ux-parity`

Dokumen ini mencatat pekerjaan lanjutan untuk enam keluarga fitur yang diminta:
calls, stories, polls, bots/Web Apps, Telegram-native payments, dan secret
chats. Branch ini harus dibuat dan dibandingkan terhadap branch parity di atas;
`main` bukan target base karena tertinggal dari baseline UI/UX terbaru.

## Prinsip implementasi

- Semua operasi Telegram harus melewati TDLib/native bridge yang dipin di
  repository. Jangan membuat simulasi yang terlihat berhasil tetapi tidak
  mengubah state Telegram.
- Setiap fitur membutuhkan domain model, application port, TDLib request/update
  mapping, runtime projection, UI Unigram-style, error/loading/permission state,
  unit/widget tests, dan real-account E2E sebelum dinyatakan selesai.
- Capability detection harus datang dari Telegram/TDLib. Tombol disembunyikan
  atau dinonaktifkan jika akun, chat, OS, permission, atau versi TDLib tidak
  mendukung operasi tersebut.
- Backend Sanovabase payment dan AI tidak boleh disamakan dengan Telegram-native
  payment atau Telegram transport state.
- Jangan mengaktifkan secret chats hanya dengan mengubah satu boolean. Encrypted
  chat memiliki lifecycle, device identity, key material, dan aturan penghapusan
  yang berbeda.

## Urutan pengerjaan

## Status implementasi pada branch ini

- Poll history dan live update sudah memiliki model domain, TDLib mapping,
  runtime projection, Unigram-style bubble, voting single/multiple choice, dan
  quiz rendering. Contract test mencakup `messagePoll`, `updatePoll`, dan
  `setPollAnswer`; seluruh suite Flutter lulus.
- Poll creation melalui `inputMessagePoll` sekarang tersedia untuk regular poll
  dan quiz, dengan validasi client-side serta contract test untuk payload TDLib.
  Real-account E2E dan verifikasi callback/poll error state masih terbuka sebelum
  polls dapat dinyatakan selesai.
- Stories now have TDLib contract models for active-story loading, open/close,
  reactions, and local-photo posting. Viewer navigation, camera/file UX,
  upload progress, and real-account story E2E remain open.
- Telegram-native invoice and Stars contract ports now cover bot invoice
  sending, payment-form/Stars option mapping, and authoritative TDLib request
  boundaries. Provider checkout UI, bot identity/provider configuration, and
  payment E2E remain open.
- Secret-chat contract ports now cover create/accept/close and TTL requests;
  secret identity is isolated from translation. `use_secret_chats` remains
  disabled by default until fingerprint UI, media self-destruct, lifecycle
  isolation, and two-account E2E evidence are complete.
- Bot inline keyboard untuk callback, URL, dan Web App sudah dipetakan dari
  TDLib. Callback memakai `getCallbackQueryAnswer`, sedangkan Web App dibuka
  melalui `openWebApp` dengan validasi HTTPS dan same-host. Embedded WebView
  sekarang memakai `webview_flutter` untuk Apple/Android dan
  `webview_flutter_windows` untuk Windows; initData lifecycle dan real-bot E2E
  masih terbuka.
- Calls, story viewer/posting UX, Web Apps/payment provider, Telegram-native
  payment UI, and secret-chat security UX are not claimed complete. No dummy
  implementation is used to close these gaps.

### 1. Polls dan quizzes

Scope awal:

- Map `messagePoll`, `poll`, `pollOption`, dan `updatePoll` dari TDLib.
- Simpan question, options, total voters, closed/public/anonymous state,
  correct option, explanation, dan pilihan lokal pengguna.
- Render poll bubble dengan pilihan, progress bar, vote count, quiz result,
  closed state, dan retry/error state.
- Tambahkan request `sendMessage` dengan `inputMessagePoll` dan operasi vote
  yang sesuai schema TDLib. Implementasi creation memakai idempotency key dan
  tidak melakukan retry buta ketika hasil pengiriman tidak diketahui.
- Tambahkan tests untuk history, live update, single/multiple choice, quiz,
  duplicate update, dan permission failure.

Definition of done: poll history dan update live konsisten, vote hanya dikirim
sekali, dan UI tidak menampilkan pilihan yang tidak diizinkan Telegram.

### 2. Bots, reply markup, dan Web Apps

Scope awal:

- Map bot identity, bot commands, `replyMarkupInlineKeyboard`, callback buttons,
  URL buttons, and Web App buttons.
- Tambahkan port untuk callback query, bot command, dan membuka Web App.
- Gunakan WebView/platform browser yang memiliki allowlist URL, origin check,
  external-link confirmation, back navigation, dan lifecycle yang jelas.
- Teruskan `initData`/payload hanya melalui kontrak Telegram yang resmi;
  jangan mengirim kredensial atau token internal Sanovabase ke Web App.
- Render keyboard dan callback progress/result mengikuti hierarchy Unigram.

Definition of done: callback acknowledgement, failure, expired query, dan
Web App close/back state tertangani; setiap URL diuji terhadap policy keamanan.

### 3. Telegram-native payments

Scope awal:

- Bedakan invoice Telegram dari invoice Sanovabase yang sudah ada.
- Map `messageInvoice`, invoice payload, shipping query, pre-checkout query,
  successful payment, refunds/status, dan Stars jika tersedia pada TDLib build.
- Tambahkan UI invoice, checkout confirmation, payment pending, success,
  failure, and cancellation.
- Jangan menyimpan atau memproses data kartu di aplikasi; ikuti provider flow
  dan callback resmi Telegram.
- Tambahkan idempotency, reconciliation, dan tests untuk duplicate update serta
  payment timeout.

Definition of done: pembayaran hanya dianggap sukses setelah update otoritatif
Telegram; UI tidak menyatakan paid berdasarkan respons lokal sementara.

### 4. Secret chats

Scope awal:

- Audit dan pin TDLib secret-chat schema yang benar untuk semua platform.
- Aktifkan `use_secret_chats` hanya setelah local encrypted-storage, device
  binding, key deletion, and session recovery tests tersedia.
- Map secret chat creation/accept/close, encrypted message content, TTL/self
  destruct, screenshot/security notifications, and key fingerprint display.
- Bedakan secret chat dari cloud chat pada list, profile, composer, and media
  policy.
- Pastikan logs, crash reports, notifications, and translation backend tidak
  membocorkan plaintext atau key material.

Definition of done: create/accept/close/restart flows teruji pada dua device
Telegram nyata dan data secret chat tidak masuk ke backend AI/logging.

### 5. Calls

Scope awal:

- Tentukan apakah baseline pertama adalah one-to-one voice call; group call,
  livestream, screen sharing, and video call tetap menjadi tahap terpisah.
- Tambahkan native media engine, microphone/camera permissions, audio route,
  foreground/background lifecycle, network transitions, reconnect, mute,
  speaker, and hang-up states.
- Map call state/update dari TDLib/native layer ke domain port.
- Buat incoming call surface, outgoing call surface, minimized call bar, and
  error/permission state dengan UI konsisten Unigram.
- Uji Windows terlebih dahulu sesuai CI, kemudian Android/iOS/macOS.

Definition of done: two-account real-device voice call completes, reconnects,
ends cleanly, and releases microphone/audio resources on every exit path.

### 6. Stories

Scope awal:

- Map story list, story item, story view, read state, reactions/replies,
  privacy, expiration, and upload progress.
- Tambahkan viewer with next/previous, pause/resume, media preload, captions,
  error/retry, and seen state.
- Tambahkan capture/upload only after platform camera/media permissions and
  background upload lifecycle are defined.
- Keep stories outside ordinary chat-history projections while preserving
  Unigram navigation and notification behavior.

Definition of done: eligible account can view and mark stories read; posting is
only enabled after upload/privacy/update contracts are implemented and tested.

## Verification gates

1. `dart format --output=none --set-exit-if-changed lib test`.
2. `flutter analyze --no-pub`.
3. `flutter test --no-pub`.
4. Platform build and native-loader smoke test for the affected target.
5. TDLib request/update contract tests with unknown/unsupported constructors.
6. Real-account E2E on the supported device matrix.
7. Screenshot comparison against the Unigram visual reference for normal,
   loading, error, permission, compact, and dark-theme states.

## Current baseline and known blockers

The current client has text/media/history, reactions, profiles, search,
translation, backend invoices, and an Unigram-style desktop shell. The inspected
baseline has no functional implementation for calls, stories, polls, bot Web
Apps, Telegram-native payments, or secret chats. Secret chats are explicitly
disabled in the TDLib parameters until their security work is complete.

The Windows CI setup now installs `unzip` before `subosito/flutter-action`,
because the Windows runner failure occurred inside Flutter installation with
`unzip: command not found`; that CI fix belongs to the parity branch, not this
feature branch.
