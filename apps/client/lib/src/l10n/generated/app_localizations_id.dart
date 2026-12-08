// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appTitle => 'Sanovabase';

  @override
  String get settings => 'Pengaturan';

  @override
  String get languageSection => 'Bahasa';

  @override
  String get appLanguage => 'Bahasa aplikasi';

  @override
  String get chatListTitle => 'Chat';

  @override
  String get loadingChats => 'Memuat chat Telegram…';

  @override
  String get telegramNotConnected => 'Telegram belum terhubung';

  @override
  String get connectTelegram => 'Hubungkan Telegram';

  @override
  String get connectService => 'Hubungkan layanan Sanovabase';

  @override
  String get invoiceHistory => 'Invoice dan pembayaran';

  @override
  String get unlinkAccount => 'Putuskan akun';

  @override
  String get offline =>
      'Offline — chat lokal tetap tersedia. Pesan baru menunggu koneksi.';

  @override
  String get noChats => 'Belum ada chat';

  @override
  String get loadMoreChats => 'Muat lebih banyak chat';

  @override
  String get noMessages => 'Belum ada pesan lokal';

  @override
  String get noMessagesHint => 'Pesan dari chat ini akan tampil di sini.';

  @override
  String get loadingChatHistory => 'Memuat riwayat chat…';

  @override
  String get chatHistoryLoadFailed => 'Riwayat chat tidak dapat dimuat.';

  @override
  String get loadOlderMessages => 'Muat pesan yang lebih lama';

  @override
  String get loadingOlderMessages => 'Memuat pesan yang lebih lama…';

  @override
  String get chatHistoryLoadFailedRetry =>
      'Pesan yang lebih lama tidak dapat dimuat. Coba lagi.';

  @override
  String get archivedChat => 'Diarsipkan';

  @override
  String get archiveFolderTitle => 'Chat yang diarsipkan';

  @override
  String get searchChatsHint => 'Cari chat';

  @override
  String get openChat => 'Buka chat';

  @override
  String get mediaPhoto => 'Foto';

  @override
  String get unsupportedTelegramContent =>
      'Pesan Telegram ini belum dapat ditampilkan.';

  @override
  String get mediaVideo => 'Video';

  @override
  String get mediaFile => 'Berkas';

  @override
  String get mediaAudio => 'Audio';

  @override
  String get mediaVoiceMessage => 'Pesan suara';

  @override
  String get mediaAnimation => 'Animasi';

  @override
  String get aiInactive => 'AI tidak aktif';

  @override
  String get freeTrialLabel => 'Uji Coba Gratis';

  @override
  String get freeTrialAvailable => 'Uji coba gratis 7 hari tersedia';

  @override
  String get freeTrialExpired => 'Masa uji coba berakhir';

  @override
  String get freeTrialExhausted => 'Kuota uji coba habis';

  @override
  String freeTrialUsage(
    String characters,
    String seconds,
    String textRequests,
    String voiceRequests,
  ) {
    return '$characters karakter • $seconds detik suara • hari ini: $textRequests teks / $voiceRequests suara';
  }

  @override
  String get phoneConnectTitle => 'Hubungkan akun Telegram Anda';

  @override
  String get phoneNumber => 'Nomor telepon';

  @override
  String get continueButton => 'Lanjutkan';

  @override
  String get cancel => 'Batalkan';

  @override
  String get qrLogin => 'Gunakan QR dari perangkat lain';

  @override
  String get firstName => 'Nama depan';

  @override
  String get lastName => 'Nama belakang';

  @override
  String get emailAddress => 'Alamat email';

  @override
  String get emailCode => 'Kode email';

  @override
  String get loginCode => 'Kode login Telegram';

  @override
  String get twoStepPassword => 'Password verifikasi dua langkah';

  @override
  String get registrationTitle => 'Selesaikan pendaftaran';

  @override
  String get verifyOtherDevice => 'Konfirmasi di perangkat lain';

  @override
  String get starting => 'Memulai…';

  @override
  String get awaitingCode => 'Masukkan kode yang dikirim Telegram';

  @override
  String get loginGenericError => 'Terjadi kesalahan. Silakan coba lagi.';

  @override
  String get savedLocally => 'Tersimpan di perangkat ini.';

  @override
  String get translationSection => 'Terjemahan';

  @override
  String get targetLanguageLabel => 'Bahasa target default';

  @override
  String get targetLanguageHint => 'Dapat diubah untuk setiap chat.';

  @override
  String get sendDirectly => 'Kirim terjemahan langsung';

  @override
  String get sendDirectlyHint =>
      'Jika nonaktif, hasil terjemahan ditampilkan untuk ditinjau sebelum dikirim.';

  @override
  String get autoIncoming => 'Terjemahkan pesan masuk otomatis';

  @override
  String get autoIncomingHint => 'Hanya berlaku untuk pesan baru di chat ini.';

  @override
  String get saveSettings => 'Simpan pengaturan';

  @override
  String get settingsSaved => 'Pengaturan tersimpan di perangkat ini.';

  @override
  String get settingsSaveFailed => 'Pengaturan tidak dapat disimpan.';

  @override
  String get subscriptionSection => 'Langganan';

  @override
  String get replyMessage => 'Balas';

  @override
  String get translateMessage => 'Terjemahkan';

  @override
  String get copyMessage => 'Salin';

  @override
  String get editMessage => 'Edit';

  @override
  String get forwardMessage => 'Teruskan';

  @override
  String get deleteMessage => 'Hapus';

  @override
  String get messageActions => 'Aksi pesan';

  @override
  String get sendMessage => 'Kirim pesan';

  @override
  String get voiceTranslation => 'Terjemahan suara';

  @override
  String get privateChatType => 'Obrolan pribadi';

  @override
  String get basicGroupType => 'Kelompok';

  @override
  String get supergroupType => 'Supergrup';

  @override
  String get channelType => 'Saluran';

  @override
  String get buyPackage => 'Beli rencana';

  @override
  String get supportRefund => 'Dukungan dan pengembalian dana';

  @override
  String get refundPolicy =>
      'Permintaan pengembalian dana ditinjau secara manual dan tidak disetujui secara otomatis.';

  @override
  String get contactTelegram => 'Hubungi melalui Telegram';

  @override
  String get contactEmail => 'Hubungi melalui email';

  @override
  String get openAppFailed => 'Tidak dapat membuka aplikasi yang diminta.';

  @override
  String get subscriptionNotLoaded => 'Langganan tidak dimuat';

  @override
  String get backendSessionStatus =>
      'Status muncul setelah sesi backend aktif.';

  @override
  String get paymentWaitingCapacity =>
      'Pembayaran selesai • menunggu kapasitas';

  @override
  String activePlan(String plan) {
    return 'Paket aktif: $plan';
  }

  @override
  String get noActiveEntitlement => 'Tidak ada langganan aktif.';

  @override
  String paymentQueuePosition(Object position) {
    return 'Posisi antrian pembayaran : $position';
  }

  @override
  String quotaTypesAvailable(Object count) {
    return 'Tersedia jenis kuota $count';
  }

  @override
  String queuedPlans(Object count) {
    return 'Paket antri: $count';
  }

  @override
  String get refreshStatus => 'Segarkan status';

  @override
  String get fieldRequired => 'Bidang ini wajib diisi.';

  @override
  String get paymentOptionsUnavailable =>
      'Opsi pembayaran tidak dapat dimuat. Coba lagi nanti.';

  @override
  String get paymentRoutesUnavailable =>
      'Tidak ada kombinasi aset dan jaringan terverifikasi yang tersedia.';

  @override
  String get selectPlan => 'Pilih rencana';

  @override
  String get plan => 'Rencana';

  @override
  String get assetAndNetwork => 'Aset dan jaringan';

  @override
  String get network => 'Jaringan';

  @override
  String get asset => 'Aset';

  @override
  String get verifiedInvoiceOnly =>
      'Jumlah kripto akhir, biaya, alamat tujuan, dan nilai tukar berasal dari faktur backend yang terverifikasi.';

  @override
  String get creatingInvoice => 'Membuat faktur…';

  @override
  String get createInvoice => 'Buat faktur';

  @override
  String get invoiceReady => 'Faktur sudah siap';

  @override
  String get amountReceived => 'Jumlah yang diterima';

  @override
  String get networkFee => 'Biaya jaringan';

  @override
  String get finalTransferAmount => 'Jumlah transfer akhir';

  @override
  String get destinationAddress => 'Alamat tujuan';

  @override
  String get tokenContract => 'Kontrak token/pengidentifikasi aset';

  @override
  String get invoiceValid30Minutes => 'Faktur berlaku selama 30 menit';

  @override
  String remainingTime(String time) {
    return 'Sisa waktu: $time';
  }

  @override
  String get expiredInvoiceReconcile =>
      'Faktur sudah habis masa berlakunya — pembayaran yang sah masih direkonsiliasi.';

  @override
  String get sendOnlyListedNetwork =>
      'Kirim hanya aset melalui jaringan yang tercantum. Paket aktif setelah backend memverifikasi status final COMPLETE.';

  @override
  String get retry => 'Mencoba kembali';

  @override
  String get paymentRequestConflict =>
      'Permintaan faktur bertentangan. Segarkan sebelum mencoba lagi.';

  @override
  String get invoiceCreationFailed =>
      'Faktur tidak dapat dibuat dengan aman. Silakan coba lagi.';

  @override
  String get noInvoices => 'Belum ada faktur.';

  @override
  String invoiceStatus(String status) {
    return 'Status: $status';
  }

  @override
  String get invoicePending => 'Menunggu pembayaran';

  @override
  String get invoiceExpired => 'Faktur sudah habis masa berlakunya';

  @override
  String get ownerManualReview => 'Tinjauan manual pemilik';

  @override
  String get verificationFailed => 'Verifikasi gagal';

  @override
  String get invoiceCountdownExpired =>
      'Faktur sudah habis masa berlakunya — pembayaran yang sah masih direkonsiliasi.';

  @override
  String waitingPosition(Object position) {
    return 'Pembayaran SELESAI • menunggu kapasitas (posisi $position)';
  }

  @override
  String transactions(String hashes) {
    return 'Transaksi: $hashes';
  }

  @override
  String planDurationSummary(Object days, Object characters, Object minutes) {
    return '$days hari • $characters karakter • $minutes menit STT';
  }

  @override
  String get disconnectDeviceTitle =>
      'Putuskan sambungan akun ini dari perangkat ini?';

  @override
  String get disconnectDeviceDescription =>
      'Tindakan ini akan mencabut sesi Sanovabase dan menghapus database Telegram lokal, kunci enkripsi, cache, dan token dari perangkat ini. Riwayat faktur dan pembayaran tetap ada di backend.';

  @override
  String get accountDisconnected => 'Akun terputus.';

  @override
  String disconnectIncomplete(String code) {
    return 'Pembersihan tidak lengkap ($code). Jangan menganggap perangkat ini bersih.';
  }

  @override
  String get disconnecting => 'Memutuskan sambungan…';

  @override
  String get disconnectAndDeleteLocalData =>
      'Putuskan sambungan dan hapus data lokal';

  @override
  String get deleteMessagePrompt => 'Hapus pesan?';

  @override
  String get deleteMessageExplanation =>
      'Pilih apakah akan menghapus pesan ini hanya untuk akun ini atau untuk semua orang jika Telegram mengizinkannya.';

  @override
  String get deleteForMe => 'Hapus untuk saya';

  @override
  String get deleteForEveryone => 'Hapus untuk semua orang';

  @override
  String get forwardTo => 'Teruskan ke';

  @override
  String get noForwardTargets => 'Tidak ada obrolan lain yang tersedia.';

  @override
  String get microphoneStartFailed => 'Tidak dapat memulai mikrofon.';

  @override
  String get recordingActiveNotice =>
      'Perekaman aktif. Audio tetap berada di memori sampai diproses.';

  @override
  String get voiceNoteRecordingNotice =>
      'Rekaman tetap di perangkat ini sampai Anda mengirimnya ke Telegram atau membatalkannya.';

  @override
  String get cancelRecording => 'Batalkan perekaman';

  @override
  String get finishRecording => 'Selesaikan perekaman';

  @override
  String get translationPreview => 'Pratinjau terjemahan';

  @override
  String get textToSend => 'Teks untuk dikirim';

  @override
  String get send => 'Kirim';

  @override
  String get operationFailed => 'Operasi gagal. Silakan coba lagi.';

  @override
  String get telegramActionNotAllowed =>
      'Telegram tidak mengizinkan tindakan ini di chat tersebut.';

  @override
  String get cancelUnconfirmed => 'Pembatalan tidak dapat dikonfirmasi.';

  @override
  String get messageSent => 'Pesan terkirim.';

  @override
  String get messageNotSent =>
      'Telegram mengonfirmasi pesan tersebut tidak terkirim.';

  @override
  String get sendStatusUnknown =>
      'Status pengiriman tidak diketahui. Pesan tidak terkirim lagi secara otomatis.';

  @override
  String get translationSent => 'Terjemahan terkirim.';

  @override
  String get doNotRetryUnknownSend =>
      'Status pengiriman tidak diketahui. Jangan mencoba lagi sampai direkonsiliasi.';

  @override
  String get translationFailed => 'Terjemahan gagal.';

  @override
  String get voiceSentAsText => 'Terjemahan suara dikirim sebagai teks.';

  @override
  String get voiceSendNotRetried =>
      'Status pengiriman tidak diketahui. Terjemahan suara tidak dikirim lagi.';

  @override
  String get voiceSendFailed => 'Terjemahan suara tidak dapat dikirim.';

  @override
  String get telegramConnected => 'Terhubung ke Telegram';

  @override
  String get telegramConnecting => 'Menghubungkan ke Telegram…';

  @override
  String get telegramOffline => 'Telegram offline';

  @override
  String get telegramDisconnected => 'Telegram terputus';

  @override
  String get attachMedia => 'Lampirkan media';

  @override
  String get downloadMedia => 'Unduh media';

  @override
  String get openMedia => 'Buka media';

  @override
  String get downloadingMedia => 'Mengunduh media…';
}
