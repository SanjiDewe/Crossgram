// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Ukrainian (`uk`).
class AppLocalizationsUk extends AppLocalizations {
  AppLocalizationsUk([String locale = 'uk']) : super(locale);

  @override
  String get appTitle => 'Crossgram';

  @override
  String get settings => 'Налаштування';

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
  String get languageSection => 'Мова';

  @override
  String get appLanguage => 'Мова застосунку';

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
  String get chatListTitle => 'Чати';

  @override
  String get profileTitle => 'Профіль';

  @override
  String get profileLoadFailed =>
      'Не вдалося завантажити цей профіль Telegram.';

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
  String get usernameLabel => 'Ім’я користувача';

  @override
  String get bioLabel => 'Біографія';

  @override
  String get descriptionLabel => 'Опис';

  @override
  String get loadingChats => 'Завантаження чатів Telegram…';

  @override
  String get telegramNotConnected => 'Telegram не підключено';

  @override
  String get connectTelegram => 'Підключити Telegram';

  @override
  String get connectService => 'Підключити служби Sanovabase';

  @override
  String get backendConnectDescription =>
      'Telegram підключено локально. Увійдіть через Telegram, щоб зв’язати цей пристрій зі службами ШІ та облікового запису Sanovabase. Сеанс чатів залишається на цьому пристрої.';

  @override
  String get backendAwaitingApproval =>
      'Підтвердьте вхід до Sanovabase у Telegram, щоб завершити налаштування.';

  @override
  String get invoiceHistory => 'Рахунки й платежі';

  @override
  String get unlinkAccount => 'Від’єднати обліковий запис';

  @override
  String get offline =>
      'Офлайн — локальні чати доступні. Нові повідомлення чекатимуть на з’єднання.';

  @override
  String get noChats => 'Чатів поки немає';

  @override
  String get loadMoreChats => 'Завантажити більше чатів';

  @override
  String get noMessages => 'Немає локальних повідомлень';

  @override
  String get noMessagesHint => 'Повідомлення цього чату з’являться тут.';

  @override
  String get loadingChatHistory => 'Завантаження історії чату…';

  @override
  String get chatHistoryLoadFailed => 'Не вдалося завантажити історію чату.';

  @override
  String get loadOlderMessages => 'Завантажити старіші повідомлення';

  @override
  String get loadingOlderMessages => 'Завантаження старіших повідомлень…';

  @override
  String get chatHistoryLoadFailedRetry =>
      'Не вдалося завантажити старіші повідомлення. Повторіть спробу.';

  @override
  String get archivedChat => 'В архіві';

  @override
  String get archiveFolderTitle => 'Архівовані чати';

  @override
  String get searchChatsHint => 'Пошук чатів';

  @override
  String get searchFilter => 'Фільтр пошуку';

  @override
  String get searchFilterAll => 'Усі';

  @override
  String get searchFilterPhotos => 'Фото';

  @override
  String get searchFilterVideos => 'Відео';

  @override
  String get searchFilterFiles => 'Файли';

  @override
  String get searchFilterLinks => 'Посилання';

  @override
  String get searchChatType => 'Тип чату';

  @override
  String get searchChatTypeAll => 'Усі типи чатів';

  @override
  String get openChat => 'Відкрити чат';

  @override
  String get mediaPhoto => 'Фото';

  @override
  String get unsupportedTelegramContent =>
      'Це повідомлення Telegram поки не можна відобразити.';

  @override
  String get mediaVideo => 'Відео';

  @override
  String get mediaFile => 'Файл';

  @override
  String get mediaAudio => 'Аудіо';

  @override
  String get mediaVoiceMessage => 'Голосове повідомлення';

  @override
  String get mediaAnimation => 'Анімація';

  @override
  String get aiInactive => 'ШІ неактивний';

  @override
  String get freeTrialLabel => 'Безкоштовний пробний період';

  @override
  String get freeTrialAvailable =>
      'Доступний безкоштовний пробний період на 7 днів';

  @override
  String get freeTrialExpired => 'Пробний період завершився';

  @override
  String get freeTrialExhausted => 'Ліміт пробного періоду вичерпано';

  @override
  String freeTrialUsage(
    String characters,
    String seconds,
    String textRequests,
    String voiceRequests,
  ) {
    return '$characters символів • $seconds секунд аудіо • сьогодні: текст $textRequests / голос $voiceRequests';
  }

  @override
  String get phoneConnectTitle => 'Підключіть обліковий запис Telegram';

  @override
  String get phoneNumber => 'Номер телефону';

  @override
  String get continueButton => 'Продовжити';

  @override
  String get cancel => 'Скасувати';

  @override
  String get qrLogin => 'Використати QR-код з іншого пристрою';

  @override
  String get firstName => 'Ім’я';

  @override
  String get lastName => 'Прізвище';

  @override
  String get emailAddress => 'Електронна адреса';

  @override
  String get emailCode => 'Код з електронної пошти';

  @override
  String get loginCode => 'Код входу Telegram';

  @override
  String get twoStepPassword => 'Пароль двоетапної перевірки';

  @override
  String get registrationTitle => 'Завершити реєстрацію';

  @override
  String get verifyOtherDevice => 'Підтвердити на іншому пристрої';

  @override
  String get starting => 'Запуск…';

  @override
  String get awaitingCode => 'Введіть код, надісланий Telegram';

  @override
  String get loginGenericError => 'Сталася помилка. Спробуйте ще раз.';

  @override
  String get savedLocally => 'Збережено на цьому пристрої.';

  @override
  String get translationSection => 'Переклад';

  @override
  String get mediaSection => 'Media';

  @override
  String get targetLanguageLabel => 'Мова перекладу за замовчуванням';

  @override
  String get targetLanguageHint => 'Можна змінити для кожного чату.';

  @override
  String get sendDirectly => 'Надсилати переклади одразу';

  @override
  String get sendDirectlyHint =>
      'Якщо вимкнено, переклад можна перевірити перед надсиланням.';

  @override
  String get autoIncoming => 'Автоматично перекладати вхідні повідомлення';

  @override
  String get autoIncomingHint => 'Діє лише для нових повідомлень у цьому чаті.';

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
  String get saveSettings => 'Зберегти налаштування';

  @override
  String get settingsSaved => 'Налаштування збережено на цьому пристрої.';

  @override
  String get settingsSaveFailed => 'Не вдалося зберегти налаштування.';

  @override
  String get subscriptionSection => 'Підписка';

  @override
  String get replyMessage => 'Відповісти';

  @override
  String get translateMessage => 'Перекласти';

  @override
  String get copyMessage => 'Копіювати';

  @override
  String get editMessage => 'Редагувати';

  @override
  String get forwardMessage => 'Переслати';

  @override
  String get deleteMessage => 'Видалити';

  @override
  String get pinMessage => 'Закріпити повідомлення';

  @override
  String get unpinMessage => 'Відкріпити повідомлення';

  @override
  String get messageActions => 'Дії з повідомленням';

  @override
  String get reactMessage => 'Реакція';

  @override
  String get sendMessage => 'Надіслати повідомлення';

  @override
  String get sendMessagesDisabledByAdmins =>
      'Sending messages is disabled by the group administrators.';

  @override
  String get voiceTranslation => 'Голосовий переклад';

  @override
  String get privateChatType => 'Приватний чат';

  @override
  String get basicGroupType => 'Група';

  @override
  String get supergroupType => 'Супергрупа';

  @override
  String get channelType => 'Канал';

  @override
  String get buyPackage => 'Купити план';

  @override
  String get supportRefund => 'Підтримка та відшкодування';

  @override
  String get refundPolicy =>
      'Запити на відшкодування розглядаються вручну й не затверджуються автоматично.';

  @override
  String get contactTelegram => 'Зв\'язок через Telegram';

  @override
  String get contactEmail => 'Зв\'яжіться через електронну пошту';

  @override
  String get openAppFailed => 'Не вдалося відкрити потрібну програму.';

  @override
  String get subscriptionNotLoaded => 'Підписка не завантажена';

  @override
  String get backendSessionStatus =>
      'Статус з’являється після того, як серверний сеанс активний.';

  @override
  String get paymentWaitingCapacity =>
      'Оплата завершена • очікуємо на потужність';

  @override
  String activePlan(String plan) {
    return 'Активний план: $plan';
  }

  @override
  String get noActiveEntitlement => 'Немає активної підписки.';

  @override
  String paymentQueuePosition(Object position) {
    return 'Позиція в черзі оплати: $position';
  }

  @override
  String quotaTypesAvailable(Object count) {
    return 'Доступні типи квот $count';
  }

  @override
  String queuedPlans(Object count) {
    return 'Плани в черзі: $count';
  }

  @override
  String get refreshStatus => 'Оновити статус';

  @override
  String get fieldRequired => 'Це поле є обов\'язковим для заповнення.';

  @override
  String get paymentOptionsUnavailable =>
      'Не вдалося завантажити варіанти оплати. Повторіть спробу пізніше.';

  @override
  String get paymentRoutesUnavailable =>
      'Немає доступних перевірених комбінацій активів і мереж.';

  @override
  String get selectPlan => 'Виберіть план';

  @override
  String get plan => 'План';

  @override
  String get assetAndNetwork => 'Актив і мережа';

  @override
  String get network => 'Мережа';

  @override
  String get asset => 'Актив';

  @override
  String get verifiedInvoiceOnly =>
      'Остаточна сума криптовалюти, комісії, адреса призначення та обмінний курс надходять із підтвердженого рахунку-фактури.';

  @override
  String get creatingInvoice => 'Створення рахунку-фактури…';

  @override
  String get createInvoice => 'Створити рахунок-фактуру';

  @override
  String get invoiceReady => 'Рахунок готовий';

  @override
  String get amountReceived => 'Отримана сума';

  @override
  String get networkFee => 'Плата за мережу';

  @override
  String get finalTransferAmount => 'Кінцева сума переказу';

  @override
  String get destinationAddress => 'Адреса призначення';

  @override
  String get tokenContract => 'Контракт токена / ідентифікатор активу';

  @override
  String get invoiceValid30Minutes => 'Рахунок дійсний 30 хвилин';

  @override
  String remainingTime(String time) {
    return 'Залишився час: $time';
  }

  @override
  String get expiredInvoiceReconcile =>
      'Термін дії рахунка минув — дійсні платежі все ще звіряються.';

  @override
  String get sendOnlyListedNetwork =>
      'Надіслати лише вказаний актив у вказаній мережі. План активується після того, як серверна частина перевірить остаточний статус ЗАВЕРШЕНО.';

  @override
  String get retry => 'Повторіть спробу';

  @override
  String get paymentRequestConflict =>
      'Запит на рахунок-фактуру конфліктує. Оновіть перед повторною спробою.';

  @override
  String get invoiceCreationFailed =>
      'Не вдалося безпечно створити рахунок-фактуру. Спробуйте ще раз.';

  @override
  String get noInvoices => 'Ще немає рахунків-фактур.';

  @override
  String invoiceStatus(String status) {
    return 'Статус: $status';
  }

  @override
  String get invoicePending => 'В очікуванні оплати';

  @override
  String get invoiceExpired => 'Термін дії рахунку минув';

  @override
  String get ownerManualReview => 'Огляд керівництва користувача';

  @override
  String get verificationFailed => 'Не вдалося перевірити';

  @override
  String get invoiceCountdownExpired =>
      'Термін дії рахунка минув — дійсні платежі все ще звіряються.';

  @override
  String waitingPosition(Object position) {
    return 'Платіж ЗАВЕРШЕНО • очікується потужність (позиція $position)';
  }

  @override
  String transactions(String hashes) {
    return 'Транзакції: $hashes';
  }

  @override
  String planDurationSummary(Object days, Object characters, Object minutes) {
    return '$days днів • $characters символів • $minutes STT хвилин';
  }

  @override
  String get disconnectDeviceTitle =>
      'Від’єднати обліковий запис від пристрою?';

  @override
  String get disconnectDeviceDescription =>
      'Це скасовує сеанс Crossgram і видаляє локальну базу даних Telegram, ключ шифрування, кеш і токени з цього пристрою. Історія рахунків-фактур і платежів залишається на сервері.';

  @override
  String get accountDisconnected => 'Обліковий запис відключено.';

  @override
  String disconnectIncomplete(String code) {
    return 'Очищення не завершено ($code). Не вважайте, що цей пристрій чистий.';
  }

  @override
  String get disconnecting => 'Відключення…';

  @override
  String get disconnectAndDeleteLocalData =>
      'Від’єднайте та видаліть локальні дані';

  @override
  String get disconnectBackendFailed =>
      'Crossgram не вдалося підтвердити вихід. Перевірте підключення до Інтернету й повторіть спробу.';

  @override
  String get disconnectTelegramCleanupFailed =>
      'Не вдалося видалити деякі дані Telegram із цього пристрою. Спробуйте ще раз, перш ніж входити в інший обліковий запис.';

  @override
  String get disconnectSecretCleanupFailed =>
      'Не вдалося видалити деякі дані облікового запису з цього пристрою. Спробуйте ще раз.';

  @override
  String get disconnectGenericFailed =>
      'Не вдалося завершити вихід. Спробуйте ще раз.';

  @override
  String get deleteMessagePrompt => 'Видалити повідомлення?';

  @override
  String get deleteMessageExplanation =>
      'Виберіть, чи видалити це повідомлення лише для цього облікового запису чи для всіх, якщо Telegram це дозволяє.';

  @override
  String get deleteForMe => 'Видалити для мене';

  @override
  String get deleteForEveryone => 'Видалити для всіх';

  @override
  String get forwardTo => 'Переслати до';

  @override
  String get noForwardTargets => 'Інші чати недоступні.';

  @override
  String get microphoneStartFailed => 'Не вдалося запустити мікрофон.';

  @override
  String get recordingActiveNotice =>
      'Запис активний. Аудіо залишається в пам’яті, доки не буде оброблено.';

  @override
  String get voiceNoteRecordingNotice =>
      'Запис зберігається на цьому пристрої, доки ви не надішлете його в Telegram або не скасуєте.';

  @override
  String get cancelRecording => 'Скасувати запис';

  @override
  String get finishRecording => 'Завершіть запис';

  @override
  String get translationPreview => 'Попередній перегляд перекладу';

  @override
  String get textToSend => 'Текст для надсилання';

  @override
  String get send => 'Надіслати';

  @override
  String get operationFailed => 'Операція не вдалася. Спробуйте ще раз.';

  @override
  String get telegramActionNotAllowed =>
      'Telegram не дозволяє цю дію в цьому чаті.';

  @override
  String get cancelUnconfirmed => 'Не вдалося підтвердити скасування.';

  @override
  String get messageStatusSending => 'Надсилання';

  @override
  String get messageStatusSent => 'Надіслано через Telegram';

  @override
  String get messageStatusFailed =>
      'Telegram не вдалося надіслати це повідомлення';

  @override
  String get messageStatusRead => 'Прочитано в Telegram';

  @override
  String get messageSent => 'Повідомлення надіслано.';

  @override
  String get messageNotSent =>
      'Telegram підтвердив, що повідомлення не було відправлено.';

  @override
  String get sendStatusUnknown =>
      'Статус надсилання невідомий. Повідомлення не було надіслано знову автоматично.';

  @override
  String get translationSent => 'Переклад надіслано.';

  @override
  String get doNotRetryUnknownSend =>
      'Статус надсилання невідомий. Не повторюйте спробу, доки не буде узгоджено.';

  @override
  String get translationFailed => 'Помилка перекладу.';

  @override
  String get voiceSentAsText => 'Голосовий переклад, надісланий як текст.';

  @override
  String get voiceSendNotRetried =>
      'Статус надсилання невідомий. Голосовий переклад знову не надіслано.';

  @override
  String get voiceSendFailed => 'Не вдалося надіслати голосовий переклад.';

  @override
  String get telegramConnected => 'Підключено до Telegram';

  @override
  String get telegramConnecting => 'Підключення до Telegram…';

  @override
  String get telegramOffline => 'Telegram не в мережі';

  @override
  String get telegramDisconnected => 'Telegram від’єднано';

  @override
  String get attachMedia => 'Додати медіафайл';

  @override
  String get downloadMedia => 'Завантажити медіа';

  @override
  String get openMedia => 'Відкрити медіа';

  @override
  String get downloadingMedia => 'Завантаження медіа…';

  @override
  String get selectMessage => 'Вибрати повідомлення';

  @override
  String selectedMessagesCount(int count) {
    return 'Вибрано: $count';
  }

  @override
  String get copySelectedMessages => 'Копіювати вибрані повідомлення';

  @override
  String get deleteSelectedMessages => 'Delete selected messages';

  @override
  String get deleteSelectedMessagesPrompt => 'Delete selected messages?';

  @override
  String get cancelSelection => 'Скасувати вибір';

  @override
  String get savedMessages => 'Збережені повідомлення';

  @override
  String get presenceOnline => 'У мережі';

  @override
  String get activityTyping => 'друкує…';

  @override
  String get activityRecordingVoiceNote => 'записує голосове повідомлення…';

  @override
  String get presenceOffline => 'Не в мережі';

  @override
  String get presenceRecently => 'Був(-ла) нещодавно';

  @override
  String get presenceLastWeek => 'Був(-ла) протягом тижня';

  @override
  String get presenceLastMonth => 'Був(-ла) протягом місяця';

  @override
  String presenceLastSeenAt(String time) {
    return 'Був(-ла) $time';
  }

  @override
  String groupMemberCount(int count) {
    return 'Учасників: $count';
  }

  @override
  String get selectCountry => 'Виберіть країну';

  @override
  String get searchCountry => 'Пошук країни';

  @override
  String get phoneNumberHint => 'Виберіть код країни та введіть номер';

  @override
  String get phoneNumberHelp =>
      'Виберіть країну й введіть номер без коду країни. Також можна вставити повний номер, що починається з +.';

  @override
  String get qrScanInstruction =>
      'Відскануйте цей QR-код у Telegram на пристрої, де вже виконано вхід.';

  @override
  String get usePhoneNumber => 'Використати номер телефону';

  @override
  String get invalidPhoneNumber =>
      'Введіть дійсний номер телефону для вибраної країни.';

  @override
  String get cancelQrLoginTitle => 'Скасувати вхід за QR-кодом?';

  @override
  String get cancelQrLoginDescription =>
      'Поточний вхід за QR-кодом буде скасовано. Щоб перейти до входу за номером телефону, Telegram має завершити сеанс TDLib, що видалить локальні дані Telegram цього сеансу. Продовжити?';

  @override
  String get chatListLoadFailed => 'Не вдалося завантажити список чатів.';

  @override
  String get telegramSessionRecoveryTitle =>
      'Повторно підключіть обліковий запис Telegram';

  @override
  String get telegramSessionRecoveryMessage =>
      'Crossgram не може відкрити сеанс Telegram на цьому пристрої. Хмарні чати залишаться у вашому обліковому записі Telegram. Тут можна налаштувати новий сеанс; локальну копію чатів і тимчасові файли на цьому пристрої буде видалено. Обліковий запис Telegram не буде видалено.';

  @override
  String get telegramSessionRecoveryConfirmation =>
      'Crossgram видалить копію Telegram із цього пристрою та підготує новий сеанс. Вам потрібно буде знову ввійти в Telegram. Обліковий запис і хмарні чати не буде видалено.';

  @override
  String get telegramSessionRecoveryFailed =>
      'Не вдалося підготувати новий сеанс. Закрийте інші вікна Crossgram й повторіть спробу.';

  @override
  String get reconnectTelegram => 'Підключити Telegram знову';

  @override
  String get runtimeCouldNotStart =>
      'Не вдалося запустити програму. Перевірте її налаштування й повторіть спробу.';

  @override
  String get archiveChat => 'Архівувати чат';

  @override
  String get unarchiveChat => 'Вилучити з архіву';

  @override
  String get pinChat => 'Закріпити чат';

  @override
  String get unpinChat => 'Відкріпити чат';

  @override
  String get markChatUnread => 'Позначити як непрочитане';

  @override
  String get markChatRead => 'Позначити як прочитане';

  @override
  String get chatActionFailed => 'Не вдалося оновити чат. Спробуйте ще раз.';

  @override
  String get muteChat => 'Вимкнути сповіщення';

  @override
  String get unmuteChat => 'Увімкнути сповіщення';

  @override
  String get clearChatHistory => 'Очистити історію чату';

  @override
  String get clearChatHistoryExplanation =>
      'Історію цього чату буде видалено з вашого облікового запису Telegram. Цю дію не можна скасувати.';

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
  String get uploadingMedia => 'Завантаження медіа';

  @override
  String get playAudio => 'Відтворити аудіо';

  @override
  String get pauseAudio => 'Призупинити аудіо';

  @override
  String get mediaPlaybackUnavailable => 'Відтворення медіа недоступне';

  @override
  String get createChatFolder => 'Створити папку чатів';

  @override
  String get chatFolderName => 'Назва папки';

  @override
  String get deleteChatFolder => 'Видалити папку чатів';

  @override
  String get deleteChatFolderExplanation =>
      'Папку буде видалено. Чати в обліковому записі залишаться.';

  @override
  String get addToChatFolder => 'Додати до папки';

  @override
  String get removeFromChatFolder => 'Вилучити з папки';

  @override
  String get camera => 'Камера';

  @override
  String get cameraUnavailable => 'На цьому пристрої камера недоступна.';

  @override
  String get cameraCaptureFailed =>
      'Не вдалося записати медіа. Перевірте дозволи камери й мікрофона.';

  @override
  String get capturePhoto => 'Зробити фото';

  @override
  String get recordVideoNote => 'Записати відеонотаток';

  @override
  String get stopRecording => 'Зупинити запис';

  @override
  String get recordingVideoNote => 'Триває запис';

  @override
  String sendingMediaQueueItem(int current, int total) {
    return 'Надсилання медіа: $current із $total';
  }

  @override
  String get mediaAlbumSent => 'Медіаальбом надіслано';

  @override
  String get searchChatsSection => 'Чати';

  @override
  String get searchContactsSection => 'Контакти';

  @override
  String get searchMessagesSection => 'Повідомлення';

  @override
  String get profileMedia => 'Медіа';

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
