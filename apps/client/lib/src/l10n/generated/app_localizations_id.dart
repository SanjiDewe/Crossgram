// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appTitle => 'Crossgram';

  @override
  String get settings => 'Pengaturan';

  @override
  String get refresh => 'Muat ulang';

  @override
  String get telegramSettingsTitle => 'Telegram';

  @override
  String get telegramAccount => 'Akun Telegram';

  @override
  String get telegramUserId => 'ID pengguna Telegram';

  @override
  String get telegramSession => 'Sesi Telegram';

  @override
  String get connectionStatus => 'Status koneksi';

  @override
  String get connecting => 'Menghubungkan';

  @override
  String get connected => 'Terhubung';

  @override
  String get disconnected => 'Terputus';

  @override
  String get telegramDevices => 'Perangkat';

  @override
  String get currentSession => 'Sesi saat ini';

  @override
  String get terminateSession => 'Hentikan sesi';

  @override
  String get terminateSessionTitle => 'Hentikan sesi ini?';

  @override
  String terminateSessionBody(String applicationName) {
    return 'Keluarkan $applicationName dari Telegram?';
  }

  @override
  String get sessionLoadFailed => 'Sesi aktif tidak dapat dimuat.';

  @override
  String get sessionActionFailed => 'Sesi tidak dapat diperbarui.';

  @override
  String get noActiveSessions => 'Tidak ada sesi aktif.';

  @override
  String get sessionUnknownDevice => 'Perangkat tidak dikenal';

  @override
  String get telegramSettingsOwnership =>
      'Pengaturan ini milik Telegram dan TDLib. Pengaturan Crossgram dan backend dipisahkan.';

  @override
  String get languageSection => 'Bahasa';

  @override
  String get appLanguage => 'Bahasa aplikasi';

  @override
  String get appearanceSection => 'Tampilan';

  @override
  String get themeModeLabel => 'Tema';

  @override
  String get themeModeSystem => 'Gunakan pengaturan sistem';

  @override
  String get themeModeLight => 'Terang';

  @override
  String get themeModeDark => 'Gelap';

  @override
  String get chatListTitle => 'Chat';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileLoadFailed => 'Profil Telegram ini tidak dapat dimuat.';

  @override
  String get editProfile => 'Edit profil';

  @override
  String get firstNameLabel => 'Nama depan';

  @override
  String get lastNameLabel => 'Nama belakang';

  @override
  String get profileUpdated => 'Profil Telegram diperbarui.';

  @override
  String get profileUpdateFailed => 'Profil Telegram tidak dapat diperbarui.';

  @override
  String get members => 'Anggota';

  @override
  String get membersLoadFailed => 'Anggota tidak dapat dimuat.';

  @override
  String get noMembers => 'Tidak ada anggota yang tersedia.';

  @override
  String get banMember => 'Blokir anggota';

  @override
  String get unbanMember => 'Buka blokir anggota';

  @override
  String get banMemberTitle => 'Blokir anggota ini?';

  @override
  String get unbanMemberTitle => 'Buka blokir anggota ini?';

  @override
  String get banMemberExplanation =>
      'Anggota ini tidak dapat lagi mengakses chat.';

  @override
  String get unbanMemberExplanation =>
      'Anggota ini dapat mengakses chat lagi jika diizinkan Telegram.';

  @override
  String get memberActionFailed => 'Anggota ini tidak dapat diperbarui.';

  @override
  String get restrictMember => 'Batasi anggota';

  @override
  String get unrestrictMember => 'Hapus pembatasan';

  @override
  String get restrictMemberTitle => 'Batasi anggota ini?';

  @override
  String get unrestrictMemberTitle => 'Hapus pembatasan anggota ini?';

  @override
  String get restrictMemberExplanation =>
      'Anggota ini tetap berada di chat tetapi tidak dapat mengirim pesan sampai pembatasan dihapus.';

  @override
  String get unrestrictMemberExplanation =>
      'Anggota ini dapat mengirim pesan lagi jika diizinkan Telegram.';

  @override
  String get promoteMember => 'Jadikan administrator';

  @override
  String get demoteMember => 'Turunkan administrator';

  @override
  String get promoteMemberTitle => 'Jadikan anggota ini administrator?';

  @override
  String get demoteMemberTitle => 'Turunkan administrator ini?';

  @override
  String get promoteMemberExplanation =>
      'Ini memberikan hak administrator konservatif: mengelola chat, mengundang pengguna, dan membatasi anggota.';

  @override
  String get demoteMemberExplanation =>
      'Ini menghapus status administrator dan mengembalikan anggota sebagai anggota biasa.';

  @override
  String get adminRightManageChat => 'Kelola chat';

  @override
  String get adminRightChangeInfo => 'Ubah info chat';

  @override
  String get adminRightPostMessages => 'Kirim pesan';

  @override
  String get adminRightEditMessages => 'Edit pesan';

  @override
  String get adminRightDeleteMessages => 'Hapus pesan';

  @override
  String get adminRightInviteUsers => 'Undang pengguna';

  @override
  String get adminRightRestrictMembers => 'Batasi anggota';

  @override
  String get adminRightPinMessages => 'Sematkan pesan';

  @override
  String get adminRightManageVideoChats => 'Kelola video chat';

  @override
  String get adminRightPromoteMembers => 'Tambah administrator';

  @override
  String get adminRightManageTopics => 'Kelola topik';

  @override
  String get inviteLinks => 'Tautan undangan';

  @override
  String get createInviteLink => 'Buat tautan undangan';

  @override
  String get inviteLinkName => 'Nama tautan';

  @override
  String get createJoinRequest => 'Setujui anggota baru';

  @override
  String get noInviteLinks => 'Tidak ada tautan undangan.';

  @override
  String get inviteLinkCopied => 'Tautan undangan disalin.';

  @override
  String get inviteLinkCreated => 'Tautan undangan dibuat.';

  @override
  String get revokeInviteLink => 'Cabut tautan undangan';

  @override
  String get revokeInviteLinkTitle => 'Cabut tautan undangan ini?';

  @override
  String get revokeInviteLinkExplanation =>
      'Orang yang menggunakan tautan ini tidak dapat lagi bergabung dengannya.';

  @override
  String get inviteLinkActionFailed =>
      'Tautan undangan tidak dapat diperbarui.';

  @override
  String get joinRequests => 'Permintaan bergabung';

  @override
  String get noJoinRequests => 'Tidak ada permintaan bergabung.';

  @override
  String get joinRequestsLoadFailed =>
      'Permintaan bergabung tidak dapat dimuat.';

  @override
  String get approveJoinRequest => 'Setujui permintaan';

  @override
  String get rejectJoinRequest => 'Tolak permintaan';

  @override
  String get joinRequestActionFailed =>
      'Permintaan bergabung tidak dapat diperbarui.';

  @override
  String get usernameLabel => 'Nama pengguna';

  @override
  String get bioLabel => 'Bio';

  @override
  String get descriptionLabel => 'Deskripsi';

  @override
  String get loadingChats => 'Memuat chat Telegram…';

  @override
  String get telegramNotConnected => 'Telegram belum terhubung';

  @override
  String get connectTelegram => 'Hubungkan Telegram';

  @override
  String get connectService => 'Hubungkan layanan Sanovabase';

  @override
  String get backendConnectDescription =>
      'Telegram sudah terhubung secara lokal. Masuk dengan Telegram untuk menghubungkan perangkat ini ke AI dan layanan akun Sanovabase. Sesi chat Anda tetap berada di perangkat ini.';

  @override
  String get backendAwaitingApproval =>
      'Setujui proses masuk Sanovabase di Telegram untuk menyelesaikan penyiapan.';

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
  String get searchFilter => 'Filter pencarian';

  @override
  String get searchFilterAll => 'Semua';

  @override
  String get searchFilterPhotos => 'Foto';

  @override
  String get searchFilterVideos => 'Video';

  @override
  String get searchFilterFiles => 'File';

  @override
  String get searchFilterLinks => 'Tautan';

  @override
  String get searchChatType => 'Jenis chat';

  @override
  String get searchChatTypeAll => 'Semua jenis chat';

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
  String get mediaSection => 'Media';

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
  String get autoplayVideo => 'Autoplay videos';

  @override
  String get autoplayVideoHint =>
      'Play videos automatically when they are visible in the chat.';

  @override
  String get autoDownloadWifi => 'Auto-download media on Wi-Fi';

  @override
  String get autoDownloadWifiHint =>
      'Downloads media up to 10 MB per item. Manual download is always available.';

  @override
  String get autoDownloadCellular => 'Auto-download media on mobile data';

  @override
  String get autoDownloadCellularHint =>
      'Keep disabled to avoid unexpected mobile data usage.';

  @override
  String get autoDownloadLimit => 'Wi-Fi auto-download limit';

  @override
  String get autoDownloadLimitHint =>
      'The maximum size per item when Wi-Fi auto-download is enabled.';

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
  String get pinMessage => 'Sematkan pesan';

  @override
  String get unpinMessage => 'Lepas sematan pesan';

  @override
  String get messageActions => 'Aksi pesan';

  @override
  String get reactMessage => 'Reaksi';

  @override
  String get sendMessage => 'Kirim pesan';

  @override
  String get sendMessagesDisabledByAdmins =>
      'Sending messages is disabled by the group administrators.';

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
      'Anda akan keluar dari Crossgram dan menghapus salinan chat serta file sementara dari perangkat ini. Chat cloud, invoice, dan riwayat pembayaran di akun Anda tetap tersimpan. Anda perlu masuk lagi untuk memakai aplikasi.';

  @override
  String get accountDisconnected => 'Akun terputus.';

  @override
  String disconnectIncomplete(String code) {
    return 'Proses keluar belum selesai. $code';
  }

  @override
  String get disconnecting => 'Mengeluarkan akun dan membersihkan perangkat…';

  @override
  String get disconnectAndDeleteLocalData => 'Keluar dan hapus data perangkat';

  @override
  String get disconnectBackendFailed =>
      'Crossgram belum dapat mengonfirmasi proses keluar. Periksa koneksi internet lalu coba lagi.';

  @override
  String get disconnectTelegramCleanupFailed =>
      'Sebagian data Telegram di perangkat ini belum terhapus. Coba lagi sebelum masuk dengan akun lain.';

  @override
  String get disconnectSecretCleanupFailed =>
      'Sebagian data akun di perangkat ini belum terhapus. Coba lagi.';

  @override
  String get disconnectGenericFailed =>
      'Proses keluar belum selesai. Coba lagi.';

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
  String get messageStatusSending => 'Mengirim';

  @override
  String get messageStatusSent => 'Terkirim di Telegram';

  @override
  String get messageStatusFailed => 'Telegram gagal mengirim pesan ini';

  @override
  String get messageStatusRead => 'Dibaca di Telegram';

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

  @override
  String get selectMessage => 'Pilih pesan';

  @override
  String selectedMessagesCount(int count) {
    return '$count dipilih';
  }

  @override
  String get copySelectedMessages => 'Salin pesan yang dipilih';

  @override
  String get deleteSelectedMessages => 'Hapus pesan yang dipilih';

  @override
  String get deleteSelectedMessagesPrompt => 'Hapus pesan yang dipilih?';

  @override
  String get cancelSelection => 'Batalkan pilihan';

  @override
  String get savedMessages => 'Pesan Tersimpan';

  @override
  String get presenceOnline => 'Online';

  @override
  String get activityTyping => 'sedang mengetik…';

  @override
  String get activityRecordingVoiceNote => 'sedang merekam pesan suara…';

  @override
  String get presenceOffline => 'Offline';

  @override
  String get presenceRecently => 'Terakhir dilihat baru-baru ini';

  @override
  String get presenceLastWeek => 'Terakhir dilihat dalam seminggu';

  @override
  String get presenceLastMonth => 'Terakhir dilihat dalam sebulan';

  @override
  String presenceLastSeenAt(String time) {
    return 'Terakhir dilihat $time';
  }

  @override
  String groupMemberCount(int count) {
    return '$count anggota';
  }

  @override
  String get selectCountry => 'Pilih negara';

  @override
  String get searchCountry => 'Cari negara';

  @override
  String get phoneNumberHint => 'Pilih kode negara lalu masukkan nomor Anda';

  @override
  String get phoneNumberHelp =>
      'Pilih negara, lalu masukkan nomor tanpa kode negara. Anda juga dapat menempelkan nomor lengkap yang diawali tanda +.';

  @override
  String get qrScanInstruction =>
      'Pindai kode QR ini dengan Telegram di perangkat yang sudah masuk.';

  @override
  String get usePhoneNumber => 'Gunakan nomor telepon';

  @override
  String get invalidPhoneNumber =>
      'Masukkan nomor telepon yang valid untuk negara yang dipilih.';

  @override
  String get cancelQrLoginTitle => 'Batalkan login QR?';

  @override
  String get cancelQrLoginDescription =>
      'Ini akan membatalkan login QR saat ini. Telegram perlu mengakhiri sesi TDLib untuk beralih ke login nomor telepon, sehingga data Telegram lokal untuk sesi ini akan dihapus. Lanjutkan?';

  @override
  String get chatListLoadFailed => 'Daftar chat tidak dapat dimuat.';

  @override
  String get telegramSessionRecoveryTitle =>
      'Akun Telegram perlu disambungkan kembali';

  @override
  String get telegramSessionRecoveryMessage =>
      'Crossgram tidak dapat membuka sesi Telegram di perangkat ini. Chat cloud tetap tersimpan di akun Telegram Anda. Anda dapat menyiapkan ulang sesi di perangkat ini; salinan chat dan file sementara lokal akan dihapus. Akun Telegram Anda tidak akan dihapus.';

  @override
  String get telegramSessionRecoveryConfirmation =>
      'Crossgram akan menghapus salinan data Telegram di perangkat ini dan menyiapkan sesi baru. Anda perlu masuk kembali ke Telegram. Tindakan ini tidak menghapus akun atau chat cloud Anda.';

  @override
  String get telegramSessionRecoveryFailed =>
      'Crossgram belum dapat menyiapkan ulang sesi. Tutup jendela Crossgram lain yang sedang terbuka, lalu coba lagi.';

  @override
  String get reconnectTelegram => 'Hubungkan kembali Telegram';

  @override
  String get runtimeCouldNotStart =>
      'Aplikasi belum dapat dimulai. Pastikan konfigurasi aplikasi tersedia, lalu coba lagi.';

  @override
  String get archiveChat => 'Arsipkan chat';

  @override
  String get unarchiveChat => 'Keluarkan dari arsip';

  @override
  String get pinChat => 'Sematkan chat';

  @override
  String get unpinChat => 'Lepas sematan chat';

  @override
  String get markChatUnread => 'Tandai belum dibaca';

  @override
  String get markChatRead => 'Tandai sudah dibaca';

  @override
  String get chatActionFailed => 'Chat tidak dapat diperbarui. Coba lagi.';

  @override
  String get muteChat => 'Bisukan chat';

  @override
  String get unmuteChat => 'Aktifkan suara chat';

  @override
  String get clearChatHistory => 'Hapus riwayat chat';

  @override
  String get clearChatHistoryExplanation =>
      'Riwayat chat ini akan dihapus dari akun Telegram Anda. Tindakan ini tidak dapat dibatalkan.';

  @override
  String get leaveChat => 'Keluar dari chat';

  @override
  String get leaveChatTitle => 'Keluar dari chat ini?';

  @override
  String get leaveChatExplanation =>
      'Anda akan keluar dari grup atau channel ini dan mungkin memerlukan undangan untuk kembali.';

  @override
  String get joinChat => 'Gabung ke chat';

  @override
  String get uploadingMedia => 'Mengunggah media';

  @override
  String get playAudio => 'Putar audio';

  @override
  String get pauseAudio => 'Jeda audio';

  @override
  String get mediaPlaybackUnavailable => 'Media tidak dapat diputar';

  @override
  String get createChatFolder => 'Buat folder chat';

  @override
  String get chatFolderName => 'Nama folder';

  @override
  String get deleteChatFolder => 'Hapus folder chat';

  @override
  String get deleteChatFolderExplanation =>
      'Folder ini akan dihapus. Chat di akun Anda tetap tersimpan.';

  @override
  String get addToChatFolder => 'Tambahkan ke folder';

  @override
  String get removeFromChatFolder => 'Hapus dari folder';

  @override
  String get camera => 'Kamera';

  @override
  String get cameraUnavailable => 'Kamera tidak tersedia di perangkat ini.';

  @override
  String get cameraCaptureFailed =>
      'Pengambilan media gagal. Periksa izin kamera dan mikrofon.';

  @override
  String get capturePhoto => 'Ambil foto';

  @override
  String get recordVideoNote => 'Rekam video-note';

  @override
  String get stopRecording => 'Berhenti merekam';

  @override
  String get recordingVideoNote => 'Sedang merekam';

  @override
  String sendingMediaQueueItem(int current, int total) {
    return 'Mengirim media $current dari $total';
  }

  @override
  String get mediaAlbumSent => 'Album media terkirim';

  @override
  String get searchChatsSection => 'Chat';

  @override
  String get searchContactsSection => 'Kontak';

  @override
  String get searchMessagesSection => 'Pesan';

  @override
  String get profileMedia => 'Media';

  @override
  String get aboutSection => 'About';

  @override
  String get developedBySanovabase => 'Developed by Sanovabase';

  @override
  String get scheduleMessage => 'Jadwalkan pesan';

  @override
  String get sendWhenOnline => 'Kirim saat online';

  @override
  String get sendWithoutSound => 'Kirim tanpa suara';

  @override
  String get scheduledMessages => 'Pesan terjadwal';

  @override
  String get cancelScheduledMessage => 'Batalkan pesan terjadwal';

  @override
  String get cancelScheduledMessageTitle => 'Batalkan pesan terjadwal?';

  @override
  String get moreChatActions => 'Tindakan chat lainnya';

  @override
  String get telegramFeatures => 'Fitur Telegram';

  @override
  String get forumTopics => 'Topik forum';
}
