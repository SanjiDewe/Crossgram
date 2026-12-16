// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'Crossgram';

  @override
  String get settings => 'الإعدادات';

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
  String get languageSection => 'اللغة';

  @override
  String get appLanguage => 'لغة التطبيق';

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
  String get chatListTitle => 'المحادثات';

  @override
  String get profileTitle => 'الملف الشخصي';

  @override
  String get profileLoadFailed => 'تعذر تحميل ملف Telegram الشخصي.';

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
  String get usernameLabel => 'اسم المستخدم';

  @override
  String get bioLabel => 'النبذة';

  @override
  String get descriptionLabel => 'الوصف';

  @override
  String get loadingChats => 'جارٍ تحميل محادثات تيليجرام…';

  @override
  String get telegramNotConnected => 'تيليجرام غير متصل';

  @override
  String get connectTelegram => 'اتصال بتيليجرام';

  @override
  String get connectService => 'اتصال بخدمات سانوفابيز';

  @override
  String get backendConnectDescription =>
      'تم توصيل Telegram محليًا. سجّل الدخول باستخدام Telegram لربط هذا الجهاز بميزات الذكاء الاصطناعي وخدمات الحساب في Sanovabase. تظل جلسة المحادثة على هذا الجهاز.';

  @override
  String get backendAwaitingApproval =>
      'وافق على تسجيل الدخول إلى Sanovabase في Telegram لإكمال الإعداد.';

  @override
  String get invoiceHistory => 'الفواتير والمدفوعات';

  @override
  String get unlinkAccount => 'فصل الحساب';

  @override
  String get offline =>
      'غير متصل — ما تزال المحادثات المحلية متاحة. ستنتظر الرسائل الجديدة عودة الاتصال.';

  @override
  String get noChats => 'لا توجد محادثات بعد';

  @override
  String get loadMoreChats => 'تحميل المزيد من المحادثات';

  @override
  String get noMessages => 'لا توجد رسائل محلية';

  @override
  String get noMessagesHint => 'ستظهر رسائل هذه المحادثة هنا.';

  @override
  String get loadingChatHistory => 'جارٍ تحميل سجل المحادثة…';

  @override
  String get chatHistoryLoadFailed => 'تعذّر تحميل سجل المحادثة.';

  @override
  String get loadOlderMessages => 'تحميل رسائل أقدم';

  @override
  String get loadingOlderMessages => 'جارٍ تحميل رسائل أقدم…';

  @override
  String get chatHistoryLoadFailedRetry =>
      'تعذّر تحميل الرسائل الأقدم. أعد المحاولة.';

  @override
  String get archivedChat => 'مؤرشفة';

  @override
  String get archiveFolderTitle => 'المحادثات المؤرشفة';

  @override
  String get searchChatsHint => 'ابحث في المحادثات';

  @override
  String get searchFilter => 'فلتر البحث';

  @override
  String get searchFilterAll => 'الكل';

  @override
  String get searchFilterPhotos => 'الصور';

  @override
  String get searchFilterVideos => 'الفيديوهات';

  @override
  String get searchFilterFiles => 'الملفات';

  @override
  String get searchFilterLinks => 'الروابط';

  @override
  String get searchChatType => 'نوع المحادثة';

  @override
  String get searchChatTypeAll => 'كل أنواع المحادثات';

  @override
  String get openChat => 'فتح المحادثة';

  @override
  String get mediaPhoto => 'صورة';

  @override
  String get unsupportedTelegramContent =>
      'لا يمكن عرض رسالة تيليجرام هذه بعد.';

  @override
  String get mediaVideo => 'فيديو';

  @override
  String get mediaFile => 'ملف';

  @override
  String get mediaAudio => 'صوت';

  @override
  String get mediaVoiceMessage => 'رسالة صوتية';

  @override
  String get mediaAnimation => 'رسوم متحركة';

  @override
  String get aiInactive => 'الذكاء الاصطناعي غير نشط';

  @override
  String get freeTrialLabel => 'فترة تجريبية مجانية';

  @override
  String get freeTrialAvailable => 'فترة تجريبية مجانية لمدة 7 أيام متاحة';

  @override
  String get freeTrialExpired => 'انتهت الفترة التجريبية';

  @override
  String get freeTrialExhausted => 'تم استنفاد حصة الفترة التجريبية';

  @override
  String freeTrialUsage(
    String characters,
    String seconds,
    String textRequests,
    String voiceRequests,
  ) {
    return '$characters حرفًا • $seconds ثانية صوتية • اليوم: $textRequests نص / $voiceRequests صوت';
  }

  @override
  String get phoneConnectTitle => 'اربط حساب تيليجرام';

  @override
  String get phoneNumber => 'رقم الهاتف';

  @override
  String get continueButton => 'متابعة';

  @override
  String get cancel => 'إلغاء';

  @override
  String get qrLogin => 'استخدم رمز QR من جهاز آخر';

  @override
  String get firstName => 'الاسم الأول';

  @override
  String get lastName => 'اسم العائلة';

  @override
  String get emailAddress => 'عنوان البريد الإلكتروني';

  @override
  String get emailCode => 'رمز البريد الإلكتروني';

  @override
  String get loginCode => 'رمز تسجيل دخول تيليجرام';

  @override
  String get twoStepPassword => 'كلمة مرور التحقق بخطوتين';

  @override
  String get registrationTitle => 'إكمال التسجيل';

  @override
  String get verifyOtherDevice => 'تأكيد على جهاز آخر';

  @override
  String get starting => 'جارٍ البدء…';

  @override
  String get awaitingCode => 'أدخل الرمز الذي أرسله تيليجرام';

  @override
  String get loginGenericError => 'حدث خطأ. يُرجى المحاولة مرة أخرى.';

  @override
  String get savedLocally => 'تم الحفظ على هذا الجهاز.';

  @override
  String get translationSection => 'الترجمة';

  @override
  String get mediaSection => 'Media';

  @override
  String get targetLanguageLabel => 'اللغة المستهدفة الافتراضية';

  @override
  String get targetLanguageHint => 'يمكن تغييرها لكل محادثة.';

  @override
  String get sendDirectly => 'إرسال الترجمات مباشرة';

  @override
  String get sendDirectlyHint =>
      'عند إيقاف هذا الخيار، تظهر الترجمات للمراجعة قبل الإرسال.';

  @override
  String get autoIncoming => 'ترجمة الرسائل الواردة تلقائيًا';

  @override
  String get autoIncomingHint =>
      'ينطبق على الرسائل الجديدة في هذه المحادثة فقط.';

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
  String get saveSettings => 'حفظ الإعدادات';

  @override
  String get settingsSaved => 'تم حفظ الإعدادات على هذا الجهاز.';

  @override
  String get settingsSaveFailed => 'تعذر حفظ الإعدادات.';

  @override
  String get subscriptionSection => 'الاشتراك';

  @override
  String get replyMessage => 'رد';

  @override
  String get translateMessage => 'ترجمة';

  @override
  String get copyMessage => 'نسخ';

  @override
  String get editMessage => 'تعديل';

  @override
  String get forwardMessage => 'إعادة توجيه';

  @override
  String get deleteMessage => 'حذف';

  @override
  String get pinMessage => 'تثبيت الرسالة';

  @override
  String get unpinMessage => 'إلغاء تثبيت الرسالة';

  @override
  String get messageActions => 'إجراءات الرسالة';

  @override
  String get reactMessage => 'تفاعل';

  @override
  String get sendMessage => 'إرسال رسالة';

  @override
  String get sendMessagesDisabledByAdmins =>
      'Sending messages is disabled by the group administrators.';

  @override
  String get voiceTranslation => 'ترجمة صوتية';

  @override
  String get privateChatType => 'دردشة خاصة';

  @override
  String get basicGroupType => 'مجموعة';

  @override
  String get supergroupType => 'المجموعة الفائقة';

  @override
  String get channelType => 'قناة';

  @override
  String get buyPackage => 'شراء خطة';

  @override
  String get supportRefund => 'الدعم والمبالغ المستردة';

  @override
  String get refundPolicy =>
      'تتم مراجعة طلبات استرداد الأموال يدويًا ولا تتم الموافقة عليها تلقائيًا.';

  @override
  String get contactTelegram => 'التواصل عبر التليجرام';

  @override
  String get contactEmail => 'الاتصال عبر البريد الإلكتروني';

  @override
  String get openAppFailed => 'تعذر فتح التطبيق المطلوب.';

  @override
  String get subscriptionNotLoaded => 'لم يتم تحميل الاشتراك';

  @override
  String get backendSessionStatus =>
      'تظهر الحالة بعد أن تكون جلسة الواجهة الخلفية نشطة.';

  @override
  String get paymentWaitingCapacity => 'اكتمل الدفع • في انتظار السعة';

  @override
  String activePlan(String plan) {
    return 'الخطة النشطة: $plan';
  }

  @override
  String get noActiveEntitlement => 'لا يوجد اشتراك نشط.';

  @override
  String paymentQueuePosition(Object position) {
    return 'موضع قائمة انتظار الدفع: $position';
  }

  @override
  String quotaTypesAvailable(Object count) {
    return 'تتوفر أنواع الحصص $count';
  }

  @override
  String queuedPlans(Object count) {
    return 'الخطط في قائمة الانتظار: $count';
  }

  @override
  String get refreshStatus => 'تحديث الحالة';

  @override
  String get fieldRequired => 'هذه الخانة مطلوبه.';

  @override
  String get paymentOptionsUnavailable =>
      'لا يمكن تحميل خيارات الدفع. حاول مرة أخرى لاحقًا.';

  @override
  String get paymentRoutesUnavailable =>
      'لا تتوفر مجموعات أصول وشبكات تم التحقق منها.';

  @override
  String get selectPlan => 'حدد خطة';

  @override
  String get plan => 'يخطط';

  @override
  String get assetAndNetwork => 'الأصول والشبكة';

  @override
  String get network => 'شبكة';

  @override
  String get asset => 'أصل';

  @override
  String get verifiedInvoiceOnly =>
      'يأتي مبلغ التشفير النهائي والرسوم وعنوان الوجهة وسعر الصرف من الفاتورة الخلفية التي تم التحقق منها.';

  @override
  String get creatingInvoice => 'جارٍ إنشاء الفاتورة…';

  @override
  String get createInvoice => 'إنشاء فاتورة';

  @override
  String get invoiceReady => 'الفاتورة جاهزة';

  @override
  String get amountReceived => 'المبلغ المستلم';

  @override
  String get networkFee => 'رسوم الشبكة';

  @override
  String get finalTransferAmount => 'مبلغ التحويل النهائي';

  @override
  String get destinationAddress => 'عنوان الوجهة';

  @override
  String get tokenContract => 'عقد الرمز المميز / معرف الأصول';

  @override
  String get invoiceValid30Minutes => 'الفاتورة صالحة لمدة 30 دقيقة';

  @override
  String remainingTime(String time) {
    return 'الوقت المتبقي: $time';
  }

  @override
  String get expiredInvoiceReconcile =>
      'انتهت صلاحية الفاتورة — لا تزال تتم تسوية الدفعات الصالحة.';

  @override
  String get sendOnlyListedNetwork =>
      'قم بإرسال الأصول المدرجة فقط على الشبكة المدرجة. يتم تنشيط الخطة بعد أن تتحقق الواجهة الخلفية من حالة الاكتمال النهائية.';

  @override
  String get retry => 'أعد المحاولة';

  @override
  String get paymentRequestConflict =>
      'تعارض طلب الفاتورة. قم بالتحديث قبل المحاولة مرة أخرى.';

  @override
  String get invoiceCreationFailed =>
      'لا يمكن إنشاء الفاتورة بشكل آمن. يرجى المحاولة مرة أخرى.';

  @override
  String get noInvoices => 'لا توجد فواتير بعد.';

  @override
  String invoiceStatus(String status) {
    return 'الحالة: $status';
  }

  @override
  String get invoicePending => 'في انتظار الدفع';

  @override
  String get invoiceExpired => 'انتهت الفاتورة';

  @override
  String get ownerManualReview => 'مراجعة دليل المالك';

  @override
  String get verificationFailed => 'فشل التحقق';

  @override
  String get invoiceCountdownExpired =>
      'انتهت صلاحية الفاتورة — لا تزال تتم تسوية الدفعات الصالحة.';

  @override
  String waitingPosition(Object position) {
    return 'اكتمل الدفع • في انتظار السعة (الموضع $position)';
  }

  @override
  String transactions(String hashes) {
    return 'المعاملات: $hashes';
  }

  @override
  String planDurationSummary(Object days, Object characters, Object minutes) {
    return 'أيام $days • أحرف $characters • دقائق $minutes STT';
  }

  @override
  String get disconnectDeviceTitle =>
      'هل تريد إلغاء ربط هذا الحساب بهذا الجهاز؟';

  @override
  String get disconnectDeviceDescription =>
      'يؤدي هذا إلى إلغاء جلسة Crossgram وحذف قاعدة بيانات Telegram المحلية ومفتاح التشفير وذاكرة التخزين المؤقت والرموز المميزة من هذا الجهاز. يظل سجل الفاتورة والدفع في الواجهة الخلفية.';

  @override
  String get accountDisconnected => 'تم قطع الاتصال بالحساب.';

  @override
  String disconnectIncomplete(String code) {
    return 'عملية التنظيف غير كاملة ($code). لا تفترض أن هذا الجهاز نظيف.';
  }

  @override
  String get disconnecting => 'جارٍ قطع الاتصال…';

  @override
  String get disconnectAndDeleteLocalData =>
      'قطع الاتصال وحذف البيانات المحلية';

  @override
  String get disconnectBackendFailed =>
      'تعذر على Crossgram تأكيد تسجيل الخروج. تحقق من اتصال الإنترنت وحاول مرة أخرى.';

  @override
  String get disconnectTelegramCleanupFailed =>
      'تعذر حذف بعض بيانات Telegram من هذا الجهاز. حاول مرة أخرى قبل تسجيل الدخول بحساب آخر.';

  @override
  String get disconnectSecretCleanupFailed =>
      'تعذر حذف بعض بيانات الحساب من هذا الجهاز. حاول مرة أخرى.';

  @override
  String get disconnectGenericFailed => 'لم يكتمل تسجيل الخروج. حاول مرة أخرى.';

  @override
  String get deleteMessagePrompt => 'هل تريد حذف الرسالة؟';

  @override
  String get deleteMessageExplanation =>
      'اختر ما إذا كنت تريد حذف هذه الرسالة لهذا الحساب فقط أو للجميع إذا سمح Telegram بذلك.';

  @override
  String get deleteForMe => 'حذف بالنسبة لي';

  @override
  String get deleteForEveryone => 'الحذف للجميع';

  @override
  String get forwardTo => 'إلى الأمام ل';

  @override
  String get noForwardTargets => 'لا توجد محادثات أخرى متاحة.';

  @override
  String get microphoneStartFailed => 'تعذر تشغيل الميكروفون.';

  @override
  String get recordingActiveNotice =>
      'التسجيل نشط. يبقى الصوت في الذاكرة حتى تتم معالجته.';

  @override
  String get voiceNoteRecordingNotice =>
      'يبقى التسجيل على هذا الجهاز حتى ترسله إلى تيليجرام أو تلغيه.';

  @override
  String get cancelRecording => 'إلغاء التسجيل';

  @override
  String get finishRecording => 'إنهاء التسجيل';

  @override
  String get translationPreview => 'معاينة الترجمة';

  @override
  String get textToSend => 'إرسال رسالة نصية';

  @override
  String get send => 'يرسل';

  @override
  String get operationFailed => 'فشلت العملية. يرجى المحاولة مرة أخرى.';

  @override
  String get telegramActionNotAllowed =>
      'لا يسمح تيليجرام بهذا الإجراء في هذه المحادثة.';

  @override
  String get cancelUnconfirmed => 'لا يمكن تأكيد الإلغاء.';

  @override
  String get messageStatusSending => 'جارٍ الإرسال';

  @override
  String get messageStatusSent => 'أُرسلت عبر تيليجرام';

  @override
  String get messageStatusFailed => 'تعذر على تيليجرام إرسال هذه الرسالة';

  @override
  String get messageStatusRead => 'قُرئت عبر تيليجرام';

  @override
  String get messageSent => 'تم إرسال الرسالة.';

  @override
  String get messageNotSent => 'وأكدت Telegram أن الرسالة لم يتم إرسالها.';

  @override
  String get sendStatusUnknown =>
      'حالة الإرسال غير معروفة. ولم يتم إرسال الرسالة مرة أخرى تلقائيًا.';

  @override
  String get translationSent => 'تم إرسال الترجمة.';

  @override
  String get doNotRetryUnknownSend =>
      'حالة الإرسال غير معروفة. لا تقم بإعادة المحاولة حتى يتم التوفيق.';

  @override
  String get translationFailed => 'فشلت الترجمة.';

  @override
  String get voiceSentAsText => 'الترجمة الصوتية أرسلت كنص.';

  @override
  String get voiceSendNotRetried =>
      'حالة الإرسال غير معروفة. ولم يتم إرسال الترجمة الصوتية مرة أخرى.';

  @override
  String get voiceSendFailed => 'لا يمكن إرسال الترجمة الصوتية.';

  @override
  String get telegramConnected => 'متصل بتيليجرام';

  @override
  String get telegramConnecting => 'جارٍ الاتصال بتيليجرام…';

  @override
  String get telegramOffline => 'تيليجرام غير متصل';

  @override
  String get telegramDisconnected => 'انقطع اتصال تيليجرام';

  @override
  String get attachMedia => 'إرفاق ملف';

  @override
  String get downloadMedia => 'تنزيل الوسائط';

  @override
  String get openMedia => 'فتح الوسائط';

  @override
  String get downloadingMedia => 'يتم تنزيل الوسائط…';

  @override
  String get selectMessage => 'تحديد الرسالة';

  @override
  String selectedMessagesCount(int count) {
    return 'تم تحديد $count';
  }

  @override
  String get copySelectedMessages => 'نسخ الرسائل المحددة';

  @override
  String get deleteSelectedMessages => 'Delete selected messages';

  @override
  String get deleteSelectedMessagesPrompt => 'Delete selected messages?';

  @override
  String get cancelSelection => 'إلغاء التحديد';

  @override
  String get savedMessages => 'الرسائل المحفوظة';

  @override
  String get presenceOnline => 'متصل الآن';

  @override
  String get activityTyping => 'يكتب…';

  @override
  String get activityRecordingVoiceNote => 'يسجل رسالة صوتية…';

  @override
  String get presenceOffline => 'غير متصل';

  @override
  String get presenceRecently => 'آخر ظهور مؤخرًا';

  @override
  String get presenceLastWeek => 'آخر ظهور خلال الأسبوع الماضي';

  @override
  String get presenceLastMonth => 'آخر ظهور خلال الشهر الماضي';

  @override
  String presenceLastSeenAt(String time) {
    return 'آخر ظهور $time';
  }

  @override
  String groupMemberCount(int count) {
    return '$count أعضاء';
  }

  @override
  String get selectCountry => 'اختر الدولة';

  @override
  String get searchCountry => 'ابحث عن دولة';

  @override
  String get phoneNumberHint => 'اختر رمز الدولة وأدخل رقمك';

  @override
  String get phoneNumberHelp =>
      'اختر دولتك، ثم أدخل رقمك دون رمز الدولة. يمكنك أيضًا لصق رقم كامل يبدأ بـ +.';

  @override
  String get qrScanInstruction =>
      'امسح رمز QR باستخدام تيليجرام على جهاز مسجّل الدخول بالفعل.';

  @override
  String get usePhoneNumber => 'استخدم رقم الهاتف';

  @override
  String get invalidPhoneNumber => 'أدخل رقم هاتف صحيحًا للدولة المحددة.';

  @override
  String get cancelQrLoginTitle => 'إلغاء تسجيل الدخول عبر QR؟';

  @override
  String get cancelQrLoginDescription =>
      'سيؤدي ذلك إلى إلغاء تسجيل الدخول الحالي عبر QR. يتطلب تيليجرام إنهاء جلسة TDLib للتبديل إلى تسجيل الدخول برقم الهاتف، وسيؤدي ذلك إلى مسح بيانات تيليجرام المحلية لهذه الجلسة. هل تريد المتابعة؟';

  @override
  String get chatListLoadFailed => 'تعذر تحميل قائمة المحادثات.';

  @override
  String get telegramSessionRecoveryTitle => 'أعِد ربط حساب Telegram';

  @override
  String get telegramSessionRecoveryMessage =>
      'يتعذر على Crossgram فتح جلسة Telegram على هذا الجهاز. ستبقى محادثاتك السحابية محفوظة في حساب Telegram. يمكنك إعداد جلسة جديدة هنا؛ وستُحذف نسخة المحادثات والملفات المؤقتة من هذا الجهاز. لن يُحذف حساب Telegram.';

  @override
  String get telegramSessionRecoveryConfirmation =>
      'سيحذف Crossgram نسخة Telegram المحفوظة على هذا الجهاز ويُعد جلسة جديدة. ستحتاج إلى تسجيل الدخول إلى Telegram مرة أخرى. لن يُحذف حسابك أو محادثاتك السحابية.';

  @override
  String get telegramSessionRecoveryFailed =>
      'تعذر على Crossgram إعداد جلسة جديدة. أغلق نوافذ Crossgram الأخرى ثم حاول مرة أخرى.';

  @override
  String get reconnectTelegram => 'أعِد ربط Telegram';

  @override
  String get runtimeCouldNotStart =>
      'تعذر بدء التطبيق. تحقق من إعداداته ثم حاول مرة أخرى.';

  @override
  String get archiveChat => 'أرشفة المحادثة';

  @override
  String get unarchiveChat => 'إلغاء أرشفة المحادثة';

  @override
  String get pinChat => 'تثبيت المحادثة';

  @override
  String get unpinChat => 'إلغاء تثبيت المحادثة';

  @override
  String get markChatUnread => 'تحديد كمقروءة لاحقًا';

  @override
  String get markChatRead => 'تحديد كمقروءة';

  @override
  String get chatActionFailed => 'تعذر تحديث المحادثة. حاول مرة أخرى.';

  @override
  String get muteChat => 'كتم المحادثة';

  @override
  String get unmuteChat => 'إلغاء كتم المحادثة';

  @override
  String get clearChatHistory => 'مسح سجل المحادثة';

  @override
  String get clearChatHistoryExplanation =>
      'سيُحذف سجل هذه المحادثة من حسابك على Telegram. لا يمكن التراجع عن هذا الإجراء.';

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
  String get uploadingMedia => 'جارٍ رفع الوسائط';

  @override
  String get playAudio => 'تشغيل الصوت';

  @override
  String get pauseAudio => 'إيقاف الصوت';

  @override
  String get mediaPlaybackUnavailable => 'تعذر تشغيل الوسائط';

  @override
  String get createChatFolder => 'إنشاء مجلد محادثات';

  @override
  String get chatFolderName => 'اسم المجلد';

  @override
  String get deleteChatFolder => 'حذف مجلد المحادثات';

  @override
  String get deleteChatFolderExplanation =>
      'سيتم حذف المجلد، وستبقى المحادثات في حسابك.';

  @override
  String get addToChatFolder => 'إضافة إلى مجلد';

  @override
  String get removeFromChatFolder => 'إزالة من المجلد';

  @override
  String get camera => 'الكاميرا';

  @override
  String get cameraUnavailable => 'لا توجد كاميرا متاحة على هذا الجهاز.';

  @override
  String get cameraCaptureFailed =>
      'تعذر التقاط الوسائط. تحقق من أذونات الكاميرا والميكروفون.';

  @override
  String get capturePhoto => 'التقاط صورة';

  @override
  String get recordVideoNote => 'تسجيل فيديو دائري';

  @override
  String get stopRecording => 'إيقاف التسجيل';

  @override
  String get recordingVideoNote => 'جارٍ التسجيل';

  @override
  String sendingMediaQueueItem(int current, int total) {
    return 'إرسال الوسائط $current من $total';
  }

  @override
  String get mediaAlbumSent => 'تم إرسال الألبوم';

  @override
  String get searchChatsSection => 'المحادثات';

  @override
  String get searchContactsSection => 'جهات الاتصال';

  @override
  String get searchMessagesSection => 'الرسائل';

  @override
  String get profileMedia => 'الوسائط';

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
