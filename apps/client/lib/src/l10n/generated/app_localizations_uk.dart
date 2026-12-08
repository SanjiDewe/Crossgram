// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Ukrainian (`uk`).
class AppLocalizationsUk extends AppLocalizations {
  AppLocalizationsUk([String locale = 'uk']) : super(locale);

  @override
  String get appTitle => 'Sanovabase';

  @override
  String get settings => 'Налаштування';

  @override
  String get languageSection => 'Мова';

  @override
  String get appLanguage => 'Мова застосунку';

  @override
  String get chatListTitle => 'Чати';

  @override
  String get loadingChats => 'Завантаження чатів Telegram…';

  @override
  String get telegramNotConnected => 'Telegram не підключено';

  @override
  String get connectTelegram => 'Підключити Telegram';

  @override
  String get connectService => 'Підключити служби Sanovabase';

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
  String get messageActions => 'Дії з повідомленням';

  @override
  String get sendMessage => 'Надіслати повідомлення';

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
      'Це скасовує сеанс Sanovabase і видаляє локальну базу даних Telegram, ключ шифрування, кеш і токени з цього пристрою. Історія рахунків-фактур і платежів залишається на сервері.';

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
}
