// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Crossgram';

  @override
  String get settings => 'Настройки';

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
  String get languageSection => 'Язык';

  @override
  String get appLanguage => 'Язык приложения';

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
  String get chatListTitle => 'Чаты';

  @override
  String get profileTitle => 'Профиль';

  @override
  String get profileLoadFailed => 'Не удалось загрузить этот профиль Telegram.';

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
  String get usernameLabel => 'Имя пользователя';

  @override
  String get bioLabel => 'О себе';

  @override
  String get descriptionLabel => 'Описание';

  @override
  String get loadingChats => 'Загрузка чатов Telegram…';

  @override
  String get telegramNotConnected => 'Telegram не подключён';

  @override
  String get connectTelegram => 'Подключить Telegram';

  @override
  String get connectService => 'Подключить сервисы Sanovabase';

  @override
  String get backendConnectDescription =>
      'Telegram подключён локально. Войдите через Telegram, чтобы связать это устройство с ИИ и службами учётной записи Sanovabase. Сеанс чатов остаётся на этом устройстве.';

  @override
  String get backendAwaitingApproval =>
      'Подтвердите вход в Sanovabase в Telegram, чтобы завершить настройку.';

  @override
  String get invoiceHistory => 'Счета и платежи';

  @override
  String get unlinkAccount => 'Отключить аккаунт';

  @override
  String get offline =>
      'Нет подключения — локальные чаты доступны. Новые сообщения будут ждать подключения.';

  @override
  String get noChats => 'Пока нет чатов';

  @override
  String get loadMoreChats => 'Загрузить ещё чаты';

  @override
  String get noMessages => 'Нет локальных сообщений';

  @override
  String get noMessagesHint => 'Сообщения этого чата появятся здесь.';

  @override
  String get loadingChatHistory => 'Загрузка истории чата…';

  @override
  String get chatHistoryLoadFailed => 'Не удалось загрузить историю чата.';

  @override
  String get loadOlderMessages => 'Загрузить более ранние сообщения';

  @override
  String get loadingOlderMessages => 'Загрузка более ранних сообщений…';

  @override
  String get chatHistoryLoadFailedRetry =>
      'Не удалось загрузить более ранние сообщения. Повторите попытку.';

  @override
  String get archivedChat => 'В архиве';

  @override
  String get archiveFolderTitle => 'Архивированные чаты';

  @override
  String get searchChatsHint => 'Поиск по чатам';

  @override
  String get searchFilter => 'Фильтр поиска';

  @override
  String get searchFilterAll => 'Все';

  @override
  String get searchFilterPhotos => 'Фото';

  @override
  String get searchFilterVideos => 'Видео';

  @override
  String get searchFilterFiles => 'Файлы';

  @override
  String get searchFilterLinks => 'Ссылки';

  @override
  String get searchChatType => 'Тип чата';

  @override
  String get searchChatTypeAll => 'Все типы чатов';

  @override
  String get openChat => 'Открыть чат';

  @override
  String get mediaPhoto => 'Фото';

  @override
  String get unsupportedTelegramContent =>
      'Это сообщение Telegram пока нельзя отобразить.';

  @override
  String get mediaVideo => 'Видео';

  @override
  String get mediaFile => 'Файл';

  @override
  String get mediaAudio => 'Аудио';

  @override
  String get mediaVoiceMessage => 'Голосовое сообщение';

  @override
  String get mediaAnimation => 'Анимация';

  @override
  String get aiInactive => 'ИИ не активен';

  @override
  String get freeTrialLabel => 'Бесплатный пробный период';

  @override
  String get freeTrialAvailable =>
      'Доступен бесплатный пробный период на 7 дней';

  @override
  String get freeTrialExpired => 'Пробный период истёк';

  @override
  String get freeTrialExhausted => 'Лимит пробного периода исчерпан';

  @override
  String freeTrialUsage(
    String characters,
    String seconds,
    String textRequests,
    String voiceRequests,
  ) {
    return '$characters символов • $seconds секунд аудио • сегодня: текст $textRequests / голос $voiceRequests';
  }

  @override
  String get phoneConnectTitle => 'Подключите аккаунт Telegram';

  @override
  String get phoneNumber => 'Номер телефона';

  @override
  String get continueButton => 'Продолжить';

  @override
  String get cancel => 'Отмена';

  @override
  String get qrLogin => 'Использовать QR-код с другого устройства';

  @override
  String get firstName => 'Имя';

  @override
  String get lastName => 'Фамилия';

  @override
  String get emailAddress => 'Адрес электронной почты';

  @override
  String get emailCode => 'Код из письма';

  @override
  String get loginCode => 'Код входа Telegram';

  @override
  String get twoStepPassword => 'Пароль двухэтапной проверки';

  @override
  String get registrationTitle => 'Завершить регистрацию';

  @override
  String get verifyOtherDevice => 'Подтвердить на другом устройстве';

  @override
  String get starting => 'Запуск…';

  @override
  String get awaitingCode => 'Введите код, отправленный Telegram';

  @override
  String get loginGenericError => 'Произошла ошибка. Попробуйте ещё раз.';

  @override
  String get savedLocally => 'Сохранено на этом устройстве.';

  @override
  String get translationSection => 'Перевод';

  @override
  String get mediaSection => 'Media';

  @override
  String get targetLanguageLabel => 'Язык перевода по умолчанию';

  @override
  String get targetLanguageHint => 'Можно изменить для каждого чата.';

  @override
  String get sendDirectly => 'Отправлять переводы сразу';

  @override
  String get sendDirectlyHint =>
      'Если выключено, перевод можно проверить перед отправкой.';

  @override
  String get autoIncoming => 'Автоматически переводить входящие сообщения';

  @override
  String get autoIncomingHint =>
      'Применяется только к новым сообщениям в этом чате.';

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
  String get saveSettings => 'Сохранить настройки';

  @override
  String get settingsSaved => 'Настройки сохранены на этом устройстве.';

  @override
  String get settingsSaveFailed => 'Не удалось сохранить настройки.';

  @override
  String get subscriptionSection => 'Подписка';

  @override
  String get replyMessage => 'Ответить';

  @override
  String get translateMessage => 'Перевести';

  @override
  String get copyMessage => 'Копировать';

  @override
  String get editMessage => 'Изменить';

  @override
  String get forwardMessage => 'Переслать';

  @override
  String get deleteMessage => 'Удалить';

  @override
  String get pinMessage => 'Закрепить сообщение';

  @override
  String get unpinMessage => 'Открепить сообщение';

  @override
  String get messageActions => 'Действия с сообщением';

  @override
  String get reactMessage => 'Реакция';

  @override
  String get sendMessage => 'Отправить сообщение';

  @override
  String get sendMessagesDisabledByAdmins =>
      'Sending messages is disabled by the group administrators.';

  @override
  String get voiceTranslation => 'Голосовой перевод';

  @override
  String get privateChatType => 'Приватный чат';

  @override
  String get basicGroupType => 'Группа';

  @override
  String get supergroupType => 'Супергруппа';

  @override
  String get channelType => 'Канал';

  @override
  String get buyPackage => 'Купить план';

  @override
  String get supportRefund => 'Поддержка и возврат средств';

  @override
  String get refundPolicy =>
      'Запросы на возврат средств рассматриваются вручную и не одобряются автоматически.';

  @override
  String get contactTelegram => 'Связаться через Telegram';

  @override
  String get contactEmail => 'Контакт по электронной почте';

  @override
  String get openAppFailed => 'Не удалось открыть запрошенное приложение.';

  @override
  String get subscriptionNotLoaded => 'Подписка не загружена';

  @override
  String get backendSessionStatus =>
      'Статус появляется после того, как серверная сессия активна.';

  @override
  String get paymentWaitingCapacity =>
      'Оплата завершена • ожидается наличие свободных мест';

  @override
  String activePlan(String plan) {
    return 'Активный план: $plan';
  }

  @override
  String get noActiveEntitlement => 'Нет активной подписки.';

  @override
  String paymentQueuePosition(Object position) {
    return 'Позиция в очереди платежей: $position';
  }

  @override
  String quotaTypesAvailable(Object count) {
    return 'Доступные типы квот $count';
  }

  @override
  String queuedPlans(Object count) {
    return 'Планы в очереди: $count';
  }

  @override
  String get refreshStatus => 'Обновить статус';

  @override
  String get fieldRequired => 'Это поле обязательно к заполнению.';

  @override
  String get paymentOptionsUnavailable =>
      'Не удалось загрузить варианты оплаты. Повторите попытку позже.';

  @override
  String get paymentRoutesUnavailable =>
      'Нет проверенных комбинаций активов и сетей.';

  @override
  String get selectPlan => 'Выберите план';

  @override
  String get plan => 'План';

  @override
  String get assetAndNetwork => 'Актив и сеть';

  @override
  String get network => 'Сеть';

  @override
  String get asset => 'Объект';

  @override
  String get verifiedInvoiceOnly =>
      'Окончательная сумма криптовалюты, комиссии, адрес назначения и обменный курс берутся из проверенного внутреннего счета.';

  @override
  String get creatingInvoice => 'Создание счета…';

  @override
  String get createInvoice => 'Создать счет';

  @override
  String get invoiceReady => 'Счет готов';

  @override
  String get amountReceived => 'Полученная сумма';

  @override
  String get networkFee => 'Сетевая плата';

  @override
  String get finalTransferAmount => 'Окончательная сумма перевода';

  @override
  String get destinationAddress => 'Адрес назначения';

  @override
  String get tokenContract => 'Контракт токена/идентификатор актива';

  @override
  String get invoiceValid30Minutes => 'Счет действителен в течение 30 минут.';

  @override
  String remainingTime(String time) {
    return 'Оставшееся время: $time';
  }

  @override
  String get expiredInvoiceReconcile =>
      'Срок действия счета истек — действительные платежи все еще сверяются.';

  @override
  String get sendOnlyListedNetwork =>
      'Отправляйте только указанный актив в указанной сети. План активируется после того, как серверная часть проверит окончательный статус ЗАВЕРШЕНО.';

  @override
  String get retry => 'Повторить попытку';

  @override
  String get paymentRequestConflict =>
      'Запрос на выставление счета противоречит. Обновите перед повторной попыткой.';

  @override
  String get invoiceCreationFailed =>
      'Не удалось безопасно создать счет-фактуру. Пожалуйста, попробуйте еще раз.';

  @override
  String get noInvoices => 'Счетов-фактур пока нет.';

  @override
  String invoiceStatus(String status) {
    return 'Статус: $status';
  }

  @override
  String get invoicePending => 'Ожидание оплаты';

  @override
  String get invoiceExpired => 'Срок действия счета истек';

  @override
  String get ownerManualReview => 'Обзор руководства пользователя';

  @override
  String get verificationFailed => 'Проверка не удалась';

  @override
  String get invoiceCountdownExpired =>
      'Срок действия счета истек — действительные платежи все еще сверяются.';

  @override
  String waitingPosition(Object position) {
    return 'Платеж ЗАВЕРШЕН • ожидание мощности (позиция $position)';
  }

  @override
  String transactions(String hashes) {
    return 'Транзакции: $hashes';
  }

  @override
  String planDurationSummary(Object days, Object characters, Object minutes) {
    return '$days дни • символы $characters • минуты $minutes STT';
  }

  @override
  String get disconnectDeviceTitle =>
      'Отключить этот аккаунт от этого устройства?';

  @override
  String get disconnectDeviceDescription =>
      'Это отменяет сеанс Crossgram и удаляет локальную базу данных Telegram, ключ шифрования, кеш и токены с этого устройства. История счетов и платежей остается на сервере.';

  @override
  String get accountDisconnected => 'Аккаунт отключен.';

  @override
  String disconnectIncomplete(String code) {
    return 'Очистка не завершена ($code). Не думайте, что это устройство чистое.';
  }

  @override
  String get disconnecting => 'Отключение…';

  @override
  String get disconnectAndDeleteLocalData =>
      'Отключите и удалите локальные данные';

  @override
  String get disconnectBackendFailed =>
      'Crossgram не удалось подтвердить выход. Проверьте подключение к интернету и попробуйте снова.';

  @override
  String get disconnectTelegramCleanupFailed =>
      'Не удалось удалить некоторые данные Telegram с этого устройства. Повторите попытку, прежде чем входить в другой аккаунт.';

  @override
  String get disconnectSecretCleanupFailed =>
      'Не удалось удалить некоторые данные аккаунта с этого устройства. Попробуйте снова.';

  @override
  String get disconnectGenericFailed =>
      'Не удалось завершить выход. Попробуйте ещё раз.';

  @override
  String get deleteMessagePrompt => 'Удалить сообщение?';

  @override
  String get deleteMessageExplanation =>
      'Выберите, удалить ли это сообщение только для этой учетной записи или для всех, если Telegram это позволяет.';

  @override
  String get deleteForMe => 'Удалить для меня';

  @override
  String get deleteForEveryone => 'Удалить для всех';

  @override
  String get forwardTo => 'Переслать на';

  @override
  String get noForwardTargets => 'Других чатов нет.';

  @override
  String get microphoneStartFailed => 'Не удалось запустить микрофон.';

  @override
  String get recordingActiveNotice =>
      'Запись активна. Аудио остается в памяти до тех пор, пока не будет обработано.';

  @override
  String get voiceNoteRecordingNotice =>
      'Запись хранится на этом устройстве, пока вы не отправите её в Telegram или не отмените.';

  @override
  String get cancelRecording => 'Отменить запись';

  @override
  String get finishRecording => 'Завершить запись';

  @override
  String get translationPreview => 'Предварительный просмотр перевода';

  @override
  String get textToSend => 'Текст для отправки';

  @override
  String get send => 'Отправлять';

  @override
  String get operationFailed =>
      'Операция провалилась. Пожалуйста, попробуйте еще раз.';

  @override
  String get telegramActionNotAllowed =>
      'Telegram не разрешает это действие в этом чате.';

  @override
  String get cancelUnconfirmed => 'Отмена не может быть подтверждена.';

  @override
  String get messageStatusSending => 'Отправка';

  @override
  String get messageStatusSent => 'Отправлено через Telegram';

  @override
  String get messageStatusFailed =>
      'Telegram не удалось отправить это сообщение';

  @override
  String get messageStatusRead => 'Прочитано в Telegram';

  @override
  String get messageSent => 'Сообщение отправлено.';

  @override
  String get messageNotSent =>
      'Telegram подтвердил, что сообщение не было отправлено.';

  @override
  String get sendStatusUnknown =>
      'Статус отправки неизвестен. Сообщение не было отправлено повторно автоматически.';

  @override
  String get translationSent => 'Перевод отправлен.';

  @override
  String get doNotRetryUnknownSend =>
      'Статус отправки неизвестен. Не повторяйте попытку, пока все не будет согласовано.';

  @override
  String get translationFailed => 'Перевод не удался.';

  @override
  String get voiceSentAsText => 'Голосовой перевод отправляется в виде текста.';

  @override
  String get voiceSendNotRetried =>
      'Статус отправки неизвестен. Голосовой перевод повторно не был отправлен.';

  @override
  String get voiceSendFailed => 'Голосовой перевод не удалось отправить.';

  @override
  String get telegramConnected => 'Подключено к Telegram';

  @override
  String get telegramConnecting => 'Подключение к Telegram…';

  @override
  String get telegramOffline => 'Telegram не в сети';

  @override
  String get telegramDisconnected => 'Telegram отключён';

  @override
  String get attachMedia => 'Прикрепить файл';

  @override
  String get downloadMedia => 'Скачать медиа';

  @override
  String get openMedia => 'Открыть медиа';

  @override
  String get downloadingMedia => 'Загрузка медиа…';

  @override
  String get selectMessage => 'Выбрать сообщение';

  @override
  String selectedMessagesCount(int count) {
    return 'Выбрано: $count';
  }

  @override
  String get copySelectedMessages => 'Копировать выбранные сообщения';

  @override
  String get deleteSelectedMessages => 'Delete selected messages';

  @override
  String get deleteSelectedMessagesPrompt => 'Delete selected messages?';

  @override
  String get cancelSelection => 'Отменить выбор';

  @override
  String get savedMessages => 'Избранное';

  @override
  String get presenceOnline => 'В сети';

  @override
  String get activityTyping => 'печатает…';

  @override
  String get activityRecordingVoiceNote => 'записывает голосовое сообщение…';

  @override
  String get presenceOffline => 'Не в сети';

  @override
  String get presenceRecently => 'Был(а) недавно';

  @override
  String get presenceLastWeek => 'Был(а) в течение недели';

  @override
  String get presenceLastMonth => 'Был(а) в течение месяца';

  @override
  String presenceLastSeenAt(String time) {
    return 'Был(а) $time';
  }

  @override
  String groupMemberCount(int count) {
    return 'Участники: $count';
  }

  @override
  String get selectCountry => 'Выберите страну';

  @override
  String get searchCountry => 'Поиск страны';

  @override
  String get phoneNumberHint => 'Выберите код страны и введите номер';

  @override
  String get phoneNumberHelp =>
      'Выберите страну и введите номер без кода страны. Также можно вставить полный номер, начинающийся с +.';

  @override
  String get qrScanInstruction =>
      'Отсканируйте этот QR-код в Telegram на устройстве, где уже выполнен вход.';

  @override
  String get usePhoneNumber => 'Использовать номер телефона';

  @override
  String get invalidPhoneNumber =>
      'Введите действительный номер телефона для выбранной страны.';

  @override
  String get cancelQrLoginTitle => 'Отменить вход по QR-коду?';

  @override
  String get cancelQrLoginDescription =>
      'Текущий вход по QR-коду будет отменён. Для перехода к входу по номеру телефона Telegram должен завершить сеанс TDLib, что удалит локальные данные Telegram этого сеанса. Продолжить?';

  @override
  String get chatListLoadFailed => 'Не удалось загрузить список чатов.';

  @override
  String get telegramSessionRecoveryTitle =>
      'Повторно подключите аккаунт Telegram';

  @override
  String get telegramSessionRecoveryMessage =>
      'Crossgram не удаётся открыть сеанс Telegram на этом устройстве. Облачные чаты останутся в вашем аккаунте Telegram. Здесь можно настроить новый сеанс; локальная копия чатов и временные файлы на этом устройстве будут удалены. Аккаунт Telegram не будет удалён.';

  @override
  String get telegramSessionRecoveryConfirmation =>
      'Crossgram удалит копию Telegram с этого устройства и подготовит новый сеанс. Вам потребуется снова войти в Telegram. Аккаунт и облачные чаты не будут удалены.';

  @override
  String get telegramSessionRecoveryFailed =>
      'Не удалось подготовить новый сеанс. Закройте другие окна Crossgram и попробуйте снова.';

  @override
  String get reconnectTelegram => 'Подключить Telegram повторно';

  @override
  String get runtimeCouldNotStart =>
      'Не удалось запустить приложение. Проверьте настройки и попробуйте снова.';

  @override
  String get archiveChat => 'В архив';

  @override
  String get unarchiveChat => 'Вернуть из архива';

  @override
  String get pinChat => 'Закрепить чат';

  @override
  String get unpinChat => 'Открепить чат';

  @override
  String get markChatUnread => 'Отметить как непрочитанное';

  @override
  String get markChatRead => 'Отметить как прочитанное';

  @override
  String get chatActionFailed => 'Не удалось обновить чат. Попробуйте ещё раз.';

  @override
  String get muteChat => 'Отключить уведомления';

  @override
  String get unmuteChat => 'Включить уведомления';

  @override
  String get clearChatHistory => 'Очистить историю чата';

  @override
  String get clearChatHistoryExplanation =>
      'История этого чата будет удалена из вашего аккаунта Telegram. Это действие нельзя отменить.';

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
  String get uploadingMedia => 'Отправка медиа';

  @override
  String get playAudio => 'Воспроизвести аудио';

  @override
  String get pauseAudio => 'Приостановить аудио';

  @override
  String get mediaPlaybackUnavailable => 'Воспроизведение недоступно';

  @override
  String get createChatFolder => 'Создать папку чатов';

  @override
  String get chatFolderName => 'Название папки';

  @override
  String get deleteChatFolder => 'Удалить папку чатов';

  @override
  String get deleteChatFolderExplanation =>
      'Папка будет удалена. Чаты в аккаунте сохранятся.';

  @override
  String get addToChatFolder => 'Добавить в папку';

  @override
  String get removeFromChatFolder => 'Удалить из папки';

  @override
  String get camera => 'Камера';

  @override
  String get cameraUnavailable => 'На этом устройстве камера недоступна.';

  @override
  String get cameraCaptureFailed =>
      'Не удалось записать медиа. Проверьте разрешения камеры и микрофона.';

  @override
  String get capturePhoto => 'Сделать фото';

  @override
  String get recordVideoNote => 'Записать видеосообщение';

  @override
  String get stopRecording => 'Остановить запись';

  @override
  String get recordingVideoNote => 'Идёт запись';

  @override
  String sendingMediaQueueItem(int current, int total) {
    return 'Отправка медиа: $current из $total';
  }

  @override
  String get mediaAlbumSent => 'Медиаальбом отправлен';

  @override
  String get searchChatsSection => 'Чаты';

  @override
  String get searchContactsSection => 'Контакты';

  @override
  String get searchMessagesSection => 'Сообщения';

  @override
  String get profileMedia => 'Медиа';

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
