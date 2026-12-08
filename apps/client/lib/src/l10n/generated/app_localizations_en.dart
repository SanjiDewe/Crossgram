// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Sanovabase';

  @override
  String get settings => 'Settings';

  @override
  String get languageSection => 'Language';

  @override
  String get appLanguage => 'App language';

  @override
  String get chatListTitle => 'Chats';

  @override
  String get loadingChats => 'Loading Telegram chats…';

  @override
  String get telegramNotConnected => 'Telegram is not connected';

  @override
  String get connectTelegram => 'Connect Telegram';

  @override
  String get connectService => 'Connect Sanovabase services';

  @override
  String get invoiceHistory => 'Invoices and payments';

  @override
  String get unlinkAccount => 'Disconnect account';

  @override
  String get offline =>
      'Offline — local chats remain available. New messages will wait for connection.';

  @override
  String get noChats => 'No chats yet';

  @override
  String get loadMoreChats => 'Load more chats';

  @override
  String get noMessages => 'No local messages';

  @override
  String get noMessagesHint => 'Messages from this chat will appear here.';

  @override
  String get loadingChatHistory => 'Loading chat history…';

  @override
  String get chatHistoryLoadFailed => 'Could not load chat history.';

  @override
  String get loadOlderMessages => 'Load older messages';

  @override
  String get loadingOlderMessages => 'Loading older messages…';

  @override
  String get chatHistoryLoadFailedRetry =>
      'Could not load older messages. Try again.';

  @override
  String get archivedChat => 'Archived';

  @override
  String get archiveFolderTitle => 'Archived Chats';

  @override
  String get searchChatsHint => 'Search chats';

  @override
  String get openChat => 'Open chat';

  @override
  String get mediaPhoto => 'Photo';

  @override
  String get unsupportedTelegramContent =>
      'This Telegram message cannot be displayed yet.';

  @override
  String get mediaVideo => 'Video';

  @override
  String get mediaFile => 'File';

  @override
  String get mediaAudio => 'Audio';

  @override
  String get mediaVoiceMessage => 'Voice message';

  @override
  String get mediaAnimation => 'Animation';

  @override
  String get aiInactive => 'AI inactive';

  @override
  String get freeTrialLabel => 'Free Trial';

  @override
  String get freeTrialAvailable => '7-day free trial available';

  @override
  String get freeTrialExpired => 'Free trial expired';

  @override
  String get freeTrialExhausted => 'Free trial quota exhausted';

  @override
  String freeTrialUsage(
    String characters,
    String seconds,
    String textRequests,
    String voiceRequests,
  ) {
    return '$characters characters • $seconds voice seconds • today: $textRequests text / $voiceRequests voice';
  }

  @override
  String get phoneConnectTitle => 'Connect your Telegram account';

  @override
  String get phoneNumber => 'Phone number';

  @override
  String get continueButton => 'Continue';

  @override
  String get cancel => 'Cancel';

  @override
  String get qrLogin => 'Use QR code from another device';

  @override
  String get firstName => 'First name';

  @override
  String get lastName => 'Last name';

  @override
  String get emailAddress => 'Email address';

  @override
  String get emailCode => 'Email code';

  @override
  String get loginCode => 'Telegram login code';

  @override
  String get twoStepPassword => 'Two-step verification password';

  @override
  String get registrationTitle => 'Complete registration';

  @override
  String get verifyOtherDevice => 'Confirm on another device';

  @override
  String get starting => 'Starting…';

  @override
  String get awaitingCode => 'Enter the code sent by Telegram';

  @override
  String get loginGenericError => 'Something went wrong. Please try again.';

  @override
  String get savedLocally => 'Saved on this device.';

  @override
  String get translationSection => 'Translation';

  @override
  String get targetLanguageLabel => 'Default target language';

  @override
  String get targetLanguageHint => 'Can be changed for each chat.';

  @override
  String get sendDirectly => 'Send translations directly';

  @override
  String get sendDirectlyHint =>
      'When off, translations are shown for review before sending.';

  @override
  String get autoIncoming => 'Automatically translate incoming messages';

  @override
  String get autoIncomingHint => 'Applies only to new messages in this chat.';

  @override
  String get saveSettings => 'Save settings';

  @override
  String get settingsSaved => 'Settings saved on this device.';

  @override
  String get settingsSaveFailed => 'Could not save settings.';

  @override
  String get subscriptionSection => 'Subscription';

  @override
  String get replyMessage => 'Reply';

  @override
  String get translateMessage => 'Translate';

  @override
  String get copyMessage => 'Copy';

  @override
  String get editMessage => 'Edit';

  @override
  String get forwardMessage => 'Forward';

  @override
  String get deleteMessage => 'Delete';

  @override
  String get messageActions => 'Message actions';

  @override
  String get sendMessage => 'Send message';

  @override
  String get voiceTranslation => 'Voice translation';

  @override
  String get privateChatType => 'Private chat';

  @override
  String get basicGroupType => 'Group';

  @override
  String get supergroupType => 'Supergroup';

  @override
  String get channelType => 'Channel';

  @override
  String get buyPackage => 'Buy a plan';

  @override
  String get supportRefund => 'Support and refunds';

  @override
  String get refundPolicy =>
      'Refund requests are reviewed manually and are not automatically approved.';

  @override
  String get contactTelegram => 'Contact via Telegram';

  @override
  String get contactEmail => 'Contact via email';

  @override
  String get openAppFailed => 'Could not open the requested app.';

  @override
  String get subscriptionNotLoaded => 'Subscription not loaded';

  @override
  String get backendSessionStatus =>
      'Status appears after the backend session is active.';

  @override
  String get paymentWaitingCapacity =>
      'Payment complete • waiting for capacity';

  @override
  String activePlan(String plan) {
    return 'Active plan: $plan';
  }

  @override
  String get noActiveEntitlement => 'No active subscription.';

  @override
  String paymentQueuePosition(Object position) {
    return 'Payment queue position: $position';
  }

  @override
  String quotaTypesAvailable(Object count) {
    return '$count quota types available';
  }

  @override
  String queuedPlans(Object count) {
    return 'Queued plans: $count';
  }

  @override
  String get refreshStatus => 'Refresh status';

  @override
  String get fieldRequired => 'This field is required.';

  @override
  String get paymentOptionsUnavailable =>
      'Payment options could not be loaded. Try again later.';

  @override
  String get paymentRoutesUnavailable =>
      'No verified asset and network combinations are available.';

  @override
  String get selectPlan => 'Select a plan';

  @override
  String get plan => 'Plan';

  @override
  String get assetAndNetwork => 'Asset and network';

  @override
  String get network => 'Network';

  @override
  String get asset => 'Asset';

  @override
  String get verifiedInvoiceOnly =>
      'Final crypto amount, fees, destination address, and exchange rate come from the verified backend invoice.';

  @override
  String get creatingInvoice => 'Creating invoice…';

  @override
  String get createInvoice => 'Create invoice';

  @override
  String get invoiceReady => 'Invoice ready';

  @override
  String get amountReceived => 'Amount received';

  @override
  String get networkFee => 'Network fee';

  @override
  String get finalTransferAmount => 'Final transfer amount';

  @override
  String get destinationAddress => 'Destination address';

  @override
  String get tokenContract => 'Token contract / asset identifier';

  @override
  String get invoiceValid30Minutes => 'Invoice is valid for 30 minutes';

  @override
  String remainingTime(String time) {
    return 'Time remaining: $time';
  }

  @override
  String get expiredInvoiceReconcile =>
      'Invoice expired — valid payments are still reconciled.';

  @override
  String get sendOnlyListedNetwork =>
      'Send only the listed asset on the listed network. The plan activates after the backend verifies the final COMPLETE status.';

  @override
  String get retry => 'Retry';

  @override
  String get paymentRequestConflict =>
      'Invoice request conflicted. Refresh before trying again.';

  @override
  String get invoiceCreationFailed =>
      'Invoice could not be created safely. Please try again.';

  @override
  String get noInvoices => 'No invoices yet.';

  @override
  String invoiceStatus(String status) {
    return 'Status: $status';
  }

  @override
  String get invoicePending => 'Awaiting payment';

  @override
  String get invoiceExpired => 'Invoice expired';

  @override
  String get ownerManualReview => 'Owner manual review';

  @override
  String get verificationFailed => 'Verification failed';

  @override
  String get invoiceCountdownExpired =>
      'Invoice expired — valid payments are still reconciled.';

  @override
  String waitingPosition(Object position) {
    return 'Payment COMPLETE • waiting for capacity (position $position)';
  }

  @override
  String transactions(String hashes) {
    return 'Transactions: $hashes';
  }

  @override
  String planDurationSummary(Object days, Object characters, Object minutes) {
    return '$days days • $characters characters • $minutes STT minutes';
  }

  @override
  String get disconnectDeviceTitle =>
      'Disconnect this account from this device?';

  @override
  String get disconnectDeviceDescription =>
      'This revokes the Sanovabase session and deletes the local Telegram database, encryption key, cache, and tokens from this device. Invoice and payment history remains on the backend.';

  @override
  String get accountDisconnected => 'Account disconnected.';

  @override
  String disconnectIncomplete(String code) {
    return 'Cleanup is incomplete ($code). Do not assume this device is clean.';
  }

  @override
  String get disconnecting => 'Disconnecting…';

  @override
  String get disconnectAndDeleteLocalData => 'Disconnect and delete local data';

  @override
  String get deleteMessagePrompt => 'Delete message?';

  @override
  String get deleteMessageExplanation =>
      'Choose whether to delete this message only for this account or for everyone if Telegram allows it.';

  @override
  String get deleteForMe => 'Delete for me';

  @override
  String get deleteForEveryone => 'Delete for everyone';

  @override
  String get forwardTo => 'Forward to';

  @override
  String get noForwardTargets => 'No other chats are available.';

  @override
  String get microphoneStartFailed => 'Could not start the microphone.';

  @override
  String get recordingActiveNotice =>
      'Recording is active. Audio stays in memory until it is processed.';

  @override
  String get voiceNoteRecordingNotice =>
      'The recording stays on this device until you send it to Telegram or cancel.';

  @override
  String get cancelRecording => 'Cancel recording';

  @override
  String get finishRecording => 'Finish recording';

  @override
  String get translationPreview => 'Translation preview';

  @override
  String get textToSend => 'Text to send';

  @override
  String get send => 'Send';

  @override
  String get operationFailed => 'The operation failed. Please try again.';

  @override
  String get telegramActionNotAllowed =>
      'Telegram does not allow this action in this chat.';

  @override
  String get cancelUnconfirmed => 'Cancellation could not be confirmed.';

  @override
  String get messageSent => 'Message sent.';

  @override
  String get messageNotSent => 'Telegram confirmed the message was not sent.';

  @override
  String get sendStatusUnknown =>
      'Send status is unknown. The message was not sent again automatically.';

  @override
  String get translationSent => 'Translation sent.';

  @override
  String get doNotRetryUnknownSend =>
      'Send status is unknown. Do not retry until it is reconciled.';

  @override
  String get translationFailed => 'Translation failed.';

  @override
  String get voiceSentAsText => 'Voice translation sent as text.';

  @override
  String get voiceSendNotRetried =>
      'Send status is unknown. The voice translation was not sent again.';

  @override
  String get voiceSendFailed => 'Voice translation could not be sent.';

  @override
  String get telegramConnected => 'Connected to Telegram';

  @override
  String get telegramConnecting => 'Connecting to Telegram…';

  @override
  String get telegramOffline => 'Telegram offline';

  @override
  String get telegramDisconnected => 'Telegram disconnected';

  @override
  String get attachMedia => 'Attach media';

  @override
  String get downloadMedia => 'Download media';

  @override
  String get openMedia => 'Open media';

  @override
  String get downloadingMedia => 'Downloading media…';
}
