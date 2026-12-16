// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTitle => 'Crossgram';

  @override
  String get settings => 'Ayarlar';

  @override
  String get refresh => 'Refresh';

  @override
  String get telegramSettingsTitle => 'Telegram';

  @override
  String get telegramAccount => 'Telegram account';

  @override
  String get telegramUserId => 'Telegram user ID';

  @override
  String get telegramSession => 'Telegram session';

  @override
  String get connectionStatus => 'Connection status';

  @override
  String get connecting => 'Connecting';

  @override
  String get connected => 'Connected';

  @override
  String get disconnected => 'Disconnected';

  @override
  String get telegramDevices => 'Devices';

  @override
  String get currentSession => 'Current session';

  @override
  String get terminateSession => 'Terminate session';

  @override
  String get terminateSessionTitle => 'Terminate this session?';

  @override
  String terminateSessionBody(String applicationName) {
    return 'Sign out $applicationName from Telegram?';
  }

  @override
  String get sessionLoadFailed => 'Could not load active sessions.';

  @override
  String get sessionActionFailed => 'Could not update this session.';

  @override
  String get noActiveSessions => 'No active sessions found.';

  @override
  String get sessionUnknownDevice => 'Unknown device';

  @override
  String get telegramSettingsOwnership =>
      'These settings belong to Telegram and TDLib. Crossgram and backend settings are kept separately.';

  @override
  String get languageSection => 'Dil';

  @override
  String get appLanguage => 'Uygulama dili';

  @override
  String get appearanceSection => 'Appearance';

  @override
  String get themeModeLabel => 'Theme';

  @override
  String get themeModeSystem => 'Use system setting';

  @override
  String get themeModeLight => 'Light';

  @override
  String get themeModeDark => 'Dark';

  @override
  String get chatListTitle => 'Sohbetler';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileLoadFailed => 'Bu Telegram profili yüklenemedi.';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get firstNameLabel => 'First name';

  @override
  String get lastNameLabel => 'Last name';

  @override
  String get profileUpdated => 'Telegram profile updated.';

  @override
  String get profileUpdateFailed => 'Could not update the Telegram profile.';

  @override
  String get members => 'Members';

  @override
  String get membersLoadFailed => 'Could not load members.';

  @override
  String get noMembers => 'No members available.';

  @override
  String get banMember => 'Ban member';

  @override
  String get unbanMember => 'Unban member';

  @override
  String get banMemberTitle => 'Ban this member?';

  @override
  String get unbanMemberTitle => 'Unban this member?';

  @override
  String get banMemberExplanation =>
      'This member will no longer be able to access the chat.';

  @override
  String get unbanMemberExplanation =>
      'This member may access the chat again if Telegram permits it.';

  @override
  String get memberActionFailed => 'Could not update this member.';

  @override
  String get restrictMember => 'Restrict member';

  @override
  String get unrestrictMember => 'Remove restrictions';

  @override
  String get restrictMemberTitle => 'Restrict this member?';

  @override
  String get unrestrictMemberTitle => 'Remove this member\'s restrictions?';

  @override
  String get restrictMemberExplanation =>
      'This member will remain in the chat but cannot send messages until restrictions are removed.';

  @override
  String get unrestrictMemberExplanation =>
      'This member will be allowed to send messages again if Telegram permits it.';

  @override
  String get promoteMember => 'Promote to administrator';

  @override
  String get demoteMember => 'Demote administrator';

  @override
  String get promoteMemberTitle => 'Promote this member?';

  @override
  String get demoteMemberTitle => 'Demote this administrator?';

  @override
  String get promoteMemberExplanation =>
      'This grants a conservative set of administrator rights: manage chat, invite users, and restrict members.';

  @override
  String get demoteMemberExplanation =>
      'This removes administrator status and returns the member to a regular member.';

  @override
  String get adminRightManageChat => 'Manage chat';

  @override
  String get adminRightChangeInfo => 'Change chat info';

  @override
  String get adminRightPostMessages => 'Post messages';

  @override
  String get adminRightEditMessages => 'Edit messages';

  @override
  String get adminRightDeleteMessages => 'Delete messages';

  @override
  String get adminRightInviteUsers => 'Invite users';

  @override
  String get adminRightRestrictMembers => 'Restrict members';

  @override
  String get adminRightPinMessages => 'Pin messages';

  @override
  String get adminRightManageVideoChats => 'Manage video chats';

  @override
  String get adminRightPromoteMembers => 'Add administrators';

  @override
  String get adminRightManageTopics => 'Manage topics';

  @override
  String get inviteLinks => 'Invite links';

  @override
  String get createInviteLink => 'Create invite link';

  @override
  String get inviteLinkName => 'Link name';

  @override
  String get createJoinRequest => 'Approve new members';

  @override
  String get noInviteLinks => 'No invite links available.';

  @override
  String get inviteLinkCopied => 'Invite link copied.';

  @override
  String get inviteLinkCreated => 'Invite link created.';

  @override
  String get revokeInviteLink => 'Revoke invite link';

  @override
  String get revokeInviteLinkTitle => 'Revoke this invite link?';

  @override
  String get revokeInviteLinkExplanation =>
      'People using this link will no longer be able to join with it.';

  @override
  String get inviteLinkActionFailed => 'Could not update invite links.';

  @override
  String get joinRequests => 'Join requests';

  @override
  String get noJoinRequests => 'No pending join requests.';

  @override
  String get joinRequestsLoadFailed => 'Could not load join requests.';

  @override
  String get approveJoinRequest => 'Approve request';

  @override
  String get rejectJoinRequest => 'Reject request';

  @override
  String get joinRequestActionFailed => 'Could not update the join request.';

  @override
  String get usernameLabel => 'Kullanıcı adı';

  @override
  String get bioLabel => 'Biyografi';

  @override
  String get descriptionLabel => 'Açıklama';

  @override
  String get loadingChats => 'Telegram sohbetleri yükleniyor…';

  @override
  String get telegramNotConnected => 'Telegram bağlı değil';

  @override
  String get connectTelegram => 'Telegram\'ı bağla';

  @override
  String get connectService => 'Sanovabase hizmetlerine bağlan';

  @override
  String get backendConnectDescription =>
      'Telegram bu cihaza yerel olarak bağlandı. Bu cihazı Sanovabase yapay zekâ ve hesap hizmetlerine bağlamak için Telegram ile giriş yapın. Sohbet oturumunuz bu cihazda kalır.';

  @override
  String get backendAwaitingApproval =>
      'Kurulumu tamamlamak için Telegram’da Sanovabase girişini onaylayın.';

  @override
  String get invoiceHistory => 'Faturalar ve ödemeler';

  @override
  String get unlinkAccount => 'Hesabın bağlantısını kes';

  @override
  String get offline =>
      'Çevrimdışı — yerel sohbetler kullanılabilir. Yeni mesajlar bağlantı kurulana kadar bekler.';

  @override
  String get noChats => 'Henüz sohbet yok';

  @override
  String get loadMoreChats => 'Daha fazla sohbet yükle';

  @override
  String get noMessages => 'Yerel mesaj yok';

  @override
  String get noMessagesHint => 'Bu sohbetteki mesajlar burada görünür.';

  @override
  String get loadingChatHistory => 'Sohbet geçmişi yükleniyor…';

  @override
  String get chatHistoryLoadFailed => 'Sohbet geçmişi yüklenemedi.';

  @override
  String get loadOlderMessages => 'Daha eski mesajları yükle';

  @override
  String get loadingOlderMessages => 'Daha eski mesajlar yükleniyor…';

  @override
  String get chatHistoryLoadFailedRetry =>
      'Daha eski mesajlar yüklenemedi. Yeniden deneyin.';

  @override
  String get archivedChat => 'Arşivlendi';

  @override
  String get archiveFolderTitle => 'Arşivlenmiş sohbetler';

  @override
  String get searchChatsHint => 'Sohbetlerde ara';

  @override
  String get searchFilter => 'Arama filtresi';

  @override
  String get searchFilterAll => 'Tümü';

  @override
  String get searchFilterPhotos => 'Fotoğraflar';

  @override
  String get searchFilterVideos => 'Videolar';

  @override
  String get searchFilterFiles => 'Dosyalar';

  @override
  String get searchFilterLinks => 'Bağlantılar';

  @override
  String get searchChatType => 'Sohbet türü';

  @override
  String get searchChatTypeAll => 'Tüm sohbet türleri';

  @override
  String get openChat => 'Sohbeti aç';

  @override
  String get mediaPhoto => 'Fotoğraf';

  @override
  String get unsupportedTelegramContent =>
      'Bu Telegram mesajı henüz görüntülenemiyor.';

  @override
  String get mediaVideo => 'Video';

  @override
  String get mediaFile => 'Dosya';

  @override
  String get mediaAudio => 'Ses';

  @override
  String get mediaVoiceMessage => 'Sesli mesaj';

  @override
  String get mediaAnimation => 'Animasyon';

  @override
  String get aiInactive => 'Yapay zekâ etkin değil';

  @override
  String get freeTrialLabel => 'Ücretsiz Deneme';

  @override
  String get freeTrialAvailable => '7 günlük ücretsiz deneme kullanılabilir';

  @override
  String get freeTrialExpired => 'Ücretsiz deneme süresi doldu';

  @override
  String get freeTrialExhausted => 'Ücretsiz deneme kotası tükendi';

  @override
  String freeTrialUsage(
    String characters,
    String seconds,
    String textRequests,
    String voiceRequests,
  ) {
    return '$characters karakter • $seconds ses saniyesi • bugün: $textRequests metin / $voiceRequests ses';
  }

  @override
  String get phoneConnectTitle => 'Telegram hesabınızı bağlayın';

  @override
  String get phoneNumber => 'Telefon numarası';

  @override
  String get continueButton => 'Devam et';

  @override
  String get cancel => 'İptal';

  @override
  String get qrLogin => 'Başka bir cihazdan QR kodu kullan';

  @override
  String get firstName => 'Ad';

  @override
  String get lastName => 'Soyad';

  @override
  String get emailAddress => 'E-posta adresi';

  @override
  String get emailCode => 'E-posta kodu';

  @override
  String get loginCode => 'Telegram giriş kodu';

  @override
  String get twoStepPassword => 'İki adımlı doğrulama parolası';

  @override
  String get registrationTitle => 'Kaydı tamamla';

  @override
  String get verifyOtherDevice => 'Başka bir cihazda onayla';

  @override
  String get starting => 'Başlatılıyor…';

  @override
  String get awaitingCode => 'Telegram tarafından gönderilen kodu girin';

  @override
  String get loginGenericError => 'Bir hata oluştu. Lütfen tekrar deneyin.';

  @override
  String get savedLocally => 'Bu cihaza kaydedildi.';

  @override
  String get translationSection => 'Çeviri';

  @override
  String get mediaSection => 'Media';

  @override
  String get targetLanguageLabel => 'Varsayılan hedef dil';

  @override
  String get targetLanguageHint => 'Her sohbet için değiştirilebilir.';

  @override
  String get sendDirectly => 'Çevirileri doğrudan gönder';

  @override
  String get sendDirectlyHint =>
      'Kapalıysa çeviriler gönderilmeden önce incelenmek üzere gösterilir.';

  @override
  String get autoIncoming => 'Gelen mesajları otomatik çevir';

  @override
  String get autoIncomingHint =>
      'Yalnızca bu sohbetteki yeni mesajlara uygulanır.';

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
  String get saveSettings => 'Ayarları kaydet';

  @override
  String get settingsSaved => 'Ayarlar bu cihaza kaydedildi.';

  @override
  String get settingsSaveFailed => 'Ayarlar kaydedilemedi.';

  @override
  String get subscriptionSection => 'Abonelik';

  @override
  String get replyMessage => 'Yanıtla';

  @override
  String get translateMessage => 'Çevir';

  @override
  String get copyMessage => 'Kopyala';

  @override
  String get editMessage => 'Düzenle';

  @override
  String get forwardMessage => 'İlet';

  @override
  String get deleteMessage => 'Sil';

  @override
  String get pinMessage => 'Mesajı sabitle';

  @override
  String get unpinMessage => 'Mesajın sabitlemesini kaldır';

  @override
  String get messageActions => 'Mesaj işlemleri';

  @override
  String get reactMessage => 'Tepki ver';

  @override
  String get sendMessage => 'Mesaj gönder';

  @override
  String get sendMessagesDisabledByAdmins =>
      'Sending messages is disabled by the group administrators.';

  @override
  String get voiceTranslation => 'Sesli çeviri';

  @override
  String get privateChatType => 'Özel sohbet';

  @override
  String get basicGroupType => 'Grup';

  @override
  String get supergroupType => 'Süper grup';

  @override
  String get channelType => 'Kanal';

  @override
  String get buyPackage => 'Bir plan satın al';

  @override
  String get supportRefund => 'Destek ve geri ödemeler';

  @override
  String get refundPolicy =>
      'Geri ödeme talepleri manuel olarak incelenir ve otomatik olarak onaylanmaz.';

  @override
  String get contactTelegram => 'Telegram aracılığıyla iletişim kurun';

  @override
  String get contactEmail => 'E-posta yoluyla iletişim kurun';

  @override
  String get openAppFailed => 'İstenen uygulama açılamadı.';

  @override
  String get subscriptionNotLoaded => 'Abonelik yüklenmedi';

  @override
  String get backendSessionStatus =>
      'Durum, arka uç oturumu etkinleştirildikten sonra görünür.';

  @override
  String get paymentWaitingCapacity => 'Ödeme tamamlandı • kapasite bekleniyor';

  @override
  String activePlan(String plan) {
    return 'Aktif plan: $plan';
  }

  @override
  String get noActiveEntitlement => 'Aktif abonelik yok.';

  @override
  String paymentQueuePosition(Object position) {
    return 'Ödeme kuyruğu konumu: $position';
  }

  @override
  String quotaTypesAvailable(Object count) {
    return '$count kota türleri mevcut';
  }

  @override
  String queuedPlans(Object count) {
    return 'Sıraya alınan planlar: $count';
  }

  @override
  String get refreshStatus => 'Durumu yenile';

  @override
  String get fieldRequired => 'Bu alan gereklidir.';

  @override
  String get paymentOptionsUnavailable =>
      'Ödeme seçenekleri yüklenemedi. Daha sonra tekrar deneyin.';

  @override
  String get paymentRoutesUnavailable =>
      'Doğrulanmış varlık ve ağ kombinasyonu mevcut değil.';

  @override
  String get selectPlan => 'Bir plan seçin';

  @override
  String get plan => 'Planı';

  @override
  String get assetAndNetwork => 'Varlık ve ağ';

  @override
  String get network => 'Ağ';

  @override
  String get asset => 'Varlık';

  @override
  String get verifiedInvoiceOnly =>
      'Nihai kripto tutarı, ücretler, hedef adres ve döviz kuru, doğrulanmış arka uç faturasından gelir.';

  @override
  String get creatingInvoice => 'Fatura oluşturuluyor…';

  @override
  String get createInvoice => 'Fatura oluştur';

  @override
  String get invoiceReady => 'Fatura hazır';

  @override
  String get amountReceived => 'Alınan tutar';

  @override
  String get networkFee => 'Ağ ücreti';

  @override
  String get finalTransferAmount => 'Nihai transfer tutarı';

  @override
  String get destinationAddress => 'Hedef adresi';

  @override
  String get tokenContract => 'Token sözleşmesi/varlık tanımlayıcı';

  @override
  String get invoiceValid30Minutes => 'Fatura 30 dakika süreyle geçerlidir';

  @override
  String remainingTime(String time) {
    return 'Kalan süre: $time';
  }

  @override
  String get expiredInvoiceReconcile =>
      'Faturanın süresi doldu — geçerli ödemelerin mutabakatı hâlâ yapılıyor.';

  @override
  String get sendOnlyListedNetwork =>
      'Listelenen ağda yalnızca listelenen varlığı gönderin. Plan, arka uç son TAMAM durumunu doğruladıktan sonra etkinleştirilir.';

  @override
  String get retry => 'Yeniden dene';

  @override
  String get paymentRequestConflict =>
      'Fatura isteği çakıştı. Tekrar denemeden önce yenileyin.';

  @override
  String get invoiceCreationFailed =>
      'Fatura güvenli bir şekilde oluşturulamadı. Lütfen tekrar deneyin.';

  @override
  String get noInvoices => 'Henüz fatura yok.';

  @override
  String invoiceStatus(String status) {
    return 'Durum: $status';
  }

  @override
  String get invoicePending => 'Ödeme bekleniyor';

  @override
  String get invoiceExpired => 'Faturanın süresi doldu';

  @override
  String get ownerManualReview => 'Kullanıcı el kitabı incelemesi';

  @override
  String get verificationFailed => 'Doğrulama başarısız oldu';

  @override
  String get invoiceCountdownExpired =>
      'Faturanın süresi doldu — geçerli ödemelerin mutabakatı hâlâ yapılıyor.';

  @override
  String waitingPosition(Object position) {
    return 'Ödeme TAMAMLANDI • kapasite bekleniyor ($position konumu)';
  }

  @override
  String transactions(String hashes) {
    return 'İşlemler: $hashes';
  }

  @override
  String planDurationSummary(Object days, Object characters, Object minutes) {
    return '$days günler • $characters karakterler • $minutes STT dakikalar';
  }

  @override
  String get disconnectDeviceTitle =>
      'Bu hesabın bu cihazla bağlantısı kesilsin mi?';

  @override
  String get disconnectDeviceDescription =>
      'Bu, Crossgram oturumunu iptal eder ve yerel Telegram veritabanını, şifreleme anahtarını, önbelleği ve belirteçleri bu cihazdan siler. Fatura ve ödeme geçmişi arka uçta kalır.';

  @override
  String get accountDisconnected => 'Hesabın bağlantısı kesildi.';

  @override
  String disconnectIncomplete(String code) {
    return 'Temizleme tamamlanmadı ($code). Bu cihazın temiz olduğunu varsaymayın.';
  }

  @override
  String get disconnecting => 'Bağlantı kesiliyor…';

  @override
  String get disconnectAndDeleteLocalData =>
      'Yerel verilerin bağlantısını kesin ve silin';

  @override
  String get disconnectBackendFailed =>
      'Crossgram oturum kapatmayı doğrulayamadı. İnternet bağlantınızı kontrol edip yeniden deneyin.';

  @override
  String get disconnectTelegramCleanupFailed =>
      'Bu cihazdaki bazı Telegram verileri kaldırılamadı. Başka bir hesapla giriş yapmadan önce yeniden deneyin.';

  @override
  String get disconnectSecretCleanupFailed =>
      'Bu cihazdaki bazı hesap verileri kaldırılamadı. Yeniden deneyin.';

  @override
  String get disconnectGenericFailed =>
      'Oturum kapatma tamamlanmadı. Yeniden deneyin.';

  @override
  String get deleteMessagePrompt => 'Mesaj silinsin mi?';

  @override
  String get deleteMessageExplanation =>
      'Bu mesajı yalnızca bu hesap için mi yoksa Telegram izin veriyorsa herkes için mi silmek istediğinizi seçin.';

  @override
  String get deleteForMe => 'Benim için sil';

  @override
  String get deleteForEveryone => 'Herkes için sil';

  @override
  String get forwardTo => 'Şuraya ilet:';

  @override
  String get noForwardTargets => 'Başka sohbet mevcut değil.';

  @override
  String get microphoneStartFailed => 'Mikrofon başlatılamadı.';

  @override
  String get recordingActiveNotice =>
      'Kayıt aktif. Ses, işlenene kadar bellekte kalır.';

  @override
  String get voiceNoteRecordingNotice =>
      'Kayıt, Telegram\'a gönderene veya iptal edene kadar bu cihazda kalır.';

  @override
  String get cancelRecording => 'Kaydı iptal et';

  @override
  String get finishRecording => 'Kaydı bitir';

  @override
  String get translationPreview => 'Çeviri önizlemesi';

  @override
  String get textToSend => 'Gönderilecek metin';

  @override
  String get send => 'Göndermek';

  @override
  String get operationFailed => 'İşlem başarısız oldu. Lütfen tekrar deneyin.';

  @override
  String get telegramActionNotAllowed =>
      'Telegram bu sohbette bu işleme izin vermiyor.';

  @override
  String get cancelUnconfirmed => 'İptal onaylanamadı.';

  @override
  String get messageStatusSending => 'Gönderiliyor';

  @override
  String get messageStatusSent => 'Telegram üzerinden gönderildi';

  @override
  String get messageStatusFailed => 'Telegram bu mesajı gönderemedi';

  @override
  String get messageStatusRead => 'Telegram üzerinden okundu';

  @override
  String get messageSent => 'Mesaj gönderildi.';

  @override
  String get messageNotSent => 'Telegram mesajın gönderilmediğini doğruladı.';

  @override
  String get sendStatusUnknown =>
      'Gönderme durumu bilinmiyor. Mesaj otomatik olarak tekrar gönderilmedi.';

  @override
  String get translationSent => 'Çeviri gönderildi.';

  @override
  String get doNotRetryUnknownSend =>
      'Gönderme durumu bilinmiyor. Uzlaşıncaya kadar yeniden denemeyin.';

  @override
  String get translationFailed => 'Çeviri başarısız oldu.';

  @override
  String get voiceSentAsText => 'Sesli çeviri metin olarak gönderilir.';

  @override
  String get voiceSendNotRetried =>
      'Gönderme durumu bilinmiyor. Sesli çeviri tekrar gönderilmedi.';

  @override
  String get voiceSendFailed => 'Sesli çeviri gönderilemedi.';

  @override
  String get telegramConnected => 'Telegram’a bağlandı';

  @override
  String get telegramConnecting => 'Telegram’a bağlanıyor…';

  @override
  String get telegramOffline => 'Telegram çevrimdışı';

  @override
  String get telegramDisconnected => 'Telegram bağlantısı kesildi';

  @override
  String get attachMedia => 'Medya ekle';

  @override
  String get downloadMedia => 'Medyayı indir';

  @override
  String get openMedia => 'Medyayı aç';

  @override
  String get downloadingMedia => 'Medya indiriliyor…';

  @override
  String get selectMessage => 'Mesajı seç';

  @override
  String selectedMessagesCount(int count) {
    return '$count seçildi';
  }

  @override
  String get copySelectedMessages => 'Seçilen mesajları kopyala';

  @override
  String get deleteSelectedMessages => 'Delete selected messages';

  @override
  String get deleteSelectedMessagesPrompt => 'Delete selected messages?';

  @override
  String get cancelSelection => 'Seçimi iptal et';

  @override
  String get savedMessages => 'Kayıtlı Mesajlar';

  @override
  String get presenceOnline => 'Çevrimiçi';

  @override
  String get activityTyping => 'yazıyor…';

  @override
  String get activityRecordingVoiceNote => 'sesli mesaj kaydediyor…';

  @override
  String get presenceOffline => 'Çevrimdışı';

  @override
  String get presenceRecently => 'Yakın zamanda görüldü';

  @override
  String get presenceLastWeek => 'Son bir hafta içinde görüldü';

  @override
  String get presenceLastMonth => 'Son bir ay içinde görüldü';

  @override
  String presenceLastSeenAt(String time) {
    return 'Son görülme: $time';
  }

  @override
  String groupMemberCount(int count) {
    return '$count üye';
  }

  @override
  String get selectCountry => 'Ülke seçin';

  @override
  String get searchCountry => 'Ülke ara';

  @override
  String get phoneNumberHint => 'Ülke kodunu seçip numaranızı girin';

  @override
  String get phoneNumberHelp =>
      'Ülkenizi seçin ve ülke kodu olmadan numaranızı girin. + ile başlayan tam numarayı da yapıştırabilirsiniz.';

  @override
  String get qrScanInstruction =>
      'Bu QR kodunu oturum açılmış bir cihazdaki Telegram ile tarayın.';

  @override
  String get usePhoneNumber => 'Telefon numarası kullan';

  @override
  String get invalidPhoneNumber =>
      'Seçilen ülke için geçerli bir telefon numarası girin.';

  @override
  String get cancelQrLoginTitle => 'QR ile giriş iptal edilsin mi?';

  @override
  String get cancelQrLoginDescription =>
      'Bu işlem mevcut QR ile girişi iptal eder. Telefon numarasıyla girişe geçmek için Telegram TDLib oturumunu sonlandırmalıdır; bu oturumun yerel Telegram verileri silinir. Devam edilsin mi?';

  @override
  String get chatListLoadFailed => 'Sohbet listesi yüklenemedi.';

  @override
  String get telegramSessionRecoveryTitle =>
      'Telegram hesabınızı yeniden bağlayın';

  @override
  String get telegramSessionRecoveryMessage =>
      'Crossgram bu cihazdaki Telegram oturumunu açamıyor. Bulut sohbetleriniz Telegram hesabınızda kalır. Burada yeni bir oturum kurabilirsiniz; bu cihazdaki sohbet kopyası ve geçici dosyalar silinir. Telegram hesabınız silinmez.';

  @override
  String get telegramSessionRecoveryConfirmation =>
      'Crossgram bu cihazda saklanan Telegram kopyasını silip yeni bir oturum hazırlayacak. Telegram\'a yeniden giriş yapmanız gerekir. Hesabınız ve bulut sohbetleriniz silinmez.';

  @override
  String get telegramSessionRecoveryFailed =>
      'Crossgram yeni bir oturum hazırlayamadı. Diğer Crossgram pencerelerini kapatıp yeniden deneyin.';

  @override
  String get reconnectTelegram => 'Telegram\'ı yeniden bağla';

  @override
  String get runtimeCouldNotStart =>
      'Uygulama başlatılamadı. Uygulama ayarlarını kontrol edip yeniden deneyin.';

  @override
  String get archiveChat => 'Sohbeti arşivle';

  @override
  String get unarchiveChat => 'Sohbeti arşivden çıkar';

  @override
  String get pinChat => 'Sohbeti sabitle';

  @override
  String get unpinChat => 'Sohbetin sabitlemesini kaldır';

  @override
  String get markChatUnread => 'Okunmadı olarak işaretle';

  @override
  String get markChatRead => 'Okundu olarak işaretle';

  @override
  String get chatActionFailed => 'Sohbet güncellenemedi. Tekrar deneyin.';

  @override
  String get muteChat => 'Sohbeti sessize al';

  @override
  String get unmuteChat => 'Sohbet sesini aç';

  @override
  String get clearChatHistory => 'Sohbet geçmişini temizle';

  @override
  String get clearChatHistoryExplanation =>
      'Bu sohbetin geçmişi Telegram hesabınızdan silinecek. Bu işlem geri alınamaz.';

  @override
  String get leaveChat => 'Leave chat';

  @override
  String get leaveChatTitle => 'Leave this chat?';

  @override
  String get leaveChatExplanation =>
      'You will leave this group or channel and may need an invite to return.';

  @override
  String get joinChat => 'Join chat';

  @override
  String get uploadingMedia => 'Medya yükleniyor';

  @override
  String get playAudio => 'Sesi oynat';

  @override
  String get pauseAudio => 'Sesi duraklat';

  @override
  String get mediaPlaybackUnavailable => 'Medya oynatılamıyor';

  @override
  String get createChatFolder => 'Sohbet klasörü oluştur';

  @override
  String get chatFolderName => 'Klasör adı';

  @override
  String get deleteChatFolder => 'Sohbet klasörünü sil';

  @override
  String get deleteChatFolderExplanation =>
      'Klasör silinir. Hesabınızdaki sohbetler kalır.';

  @override
  String get addToChatFolder => 'Klasöre ekle';

  @override
  String get removeFromChatFolder => 'Klasörden kaldır';

  @override
  String get camera => 'Kamera';

  @override
  String get cameraUnavailable => 'Bu cihazda kamera kullanılamıyor.';

  @override
  String get cameraCaptureFailed =>
      'Medya çekilemedi. Kamera ve mikrofon izinlerini kontrol edin.';

  @override
  String get capturePhoto => 'Fotoğraf çek';

  @override
  String get recordVideoNote => 'Video notu kaydet';

  @override
  String get stopRecording => 'Kaydı durdur';

  @override
  String get recordingVideoNote => 'Kaydediliyor';

  @override
  String sendingMediaQueueItem(int current, int total) {
    return 'Medya gönderiliyor: $current/$total';
  }

  @override
  String get mediaAlbumSent => 'Medya albümü gönderildi';

  @override
  String get searchChatsSection => 'Sohbetler';

  @override
  String get searchContactsSection => 'Kişiler';

  @override
  String get searchMessagesSection => 'Mesajlar';

  @override
  String get profileMedia => 'Medya';

  @override
  String get aboutSection => 'About';

  @override
  String get developedBySanovabase => 'Developed by Sanovabase';

  @override
  String get scheduleMessage => 'Schedule message';

  @override
  String get sendWhenOnline => 'Send when online';

  @override
  String get sendWithoutSound => 'Send without sound';

  @override
  String get scheduledMessages => 'Scheduled messages';

  @override
  String get cancelScheduledMessage => 'Cancel scheduled message';

  @override
  String get cancelScheduledMessageTitle => 'Cancel scheduled message?';

  @override
  String get moreChatActions => 'More chat actions';

  @override
  String get telegramFeatures => 'Telegram features';

  @override
  String get forumTopics => 'Forum topics';
}
