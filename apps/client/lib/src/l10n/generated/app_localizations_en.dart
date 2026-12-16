// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Crossgram';

  @override
  String get settings => 'Settings';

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
  String get languageSection => 'Language';

  @override
  String get appLanguage => 'App language';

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
  String get chatListTitle => 'Chats';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileLoadFailed => 'Could not load this Telegram profile.';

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
  String get usernameLabel => 'Username';

  @override
  String get bioLabel => 'Bio';

  @override
  String get descriptionLabel => 'Description';

  @override
  String get loadingChats => 'Loading Telegram chats…';

  @override
  String get telegramNotConnected => 'Telegram is not connected';

  @override
  String get connectTelegram => 'Connect Telegram';

  @override
  String get connectService => 'Connect Sanovabase services';

  @override
  String get backendConnectDescription =>
      'Telegram is connected locally. Sign in with Telegram to link this device to Sanovabase AI and account services. Your chat session stays on this device.';

  @override
  String get backendAwaitingApproval =>
      'Approve the Sanovabase sign-in in Telegram to finish setup.';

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
  String get searchFilter => 'Search filter';

  @override
  String get searchFilterAll => 'All';

  @override
  String get searchFilterPhotos => 'Photos';

  @override
  String get searchFilterVideos => 'Videos';

  @override
  String get searchFilterFiles => 'Files';

  @override
  String get searchFilterLinks => 'Links';

  @override
  String get searchChatType => 'Chat type';

  @override
  String get searchChatTypeAll => 'All chat types';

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
  String get mediaSection => 'Media';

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
  String get pinMessage => 'Pin message';

  @override
  String get unpinMessage => 'Unpin message';

  @override
  String get messageActions => 'Message actions';

  @override
  String get reactMessage => 'React';

  @override
  String get sendMessage => 'Send message';

  @override
  String get sendMessagesDisabledByAdmins =>
      'Sending messages is disabled by the group administrators.';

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
      'This signs you out of Crossgram and removes the local chat copy and temporary files from this device. Cloud chats, invoices, and payment history remain in your accounts. You will need to sign in again to use the app.';

  @override
  String get accountDisconnected => 'Account disconnected.';

  @override
  String disconnectIncomplete(String code) {
    return 'Sign-out is not finished. $code';
  }

  @override
  String get disconnecting => 'Signing out and cleaning this device…';

  @override
  String get disconnectAndDeleteLocalData => 'Sign out and clear this device';

  @override
  String get disconnectBackendFailed =>
      'Crossgram could not confirm sign-out. Check your internet connection and try again.';

  @override
  String get disconnectTelegramCleanupFailed =>
      'Some Telegram data could not be removed from this device. Try again before signing in with another account.';

  @override
  String get disconnectSecretCleanupFailed =>
      'Some account data could not be removed from this device. Try again.';

  @override
  String get disconnectGenericFailed =>
      'Sign-out did not finish. Please try again.';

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
  String get messageStatusSending => 'Sending';

  @override
  String get messageStatusSent => 'Sent by Telegram';

  @override
  String get messageStatusFailed => 'Telegram could not send this message';

  @override
  String get messageStatusRead => 'Read by Telegram';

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

  @override
  String get selectMessage => 'Select message';

  @override
  String selectedMessagesCount(int count) {
    return '$count selected';
  }

  @override
  String get copySelectedMessages => 'Copy selected messages';

  @override
  String get deleteSelectedMessages => 'Delete selected messages';

  @override
  String get deleteSelectedMessagesPrompt => 'Delete selected messages?';

  @override
  String get cancelSelection => 'Cancel selection';

  @override
  String get savedMessages => 'Saved Messages';

  @override
  String get presenceOnline => 'Online';

  @override
  String get activityTyping => 'typing…';

  @override
  String get activityRecordingVoiceNote => 'recording a voice message…';

  @override
  String get presenceOffline => 'Offline';

  @override
  String get presenceRecently => 'Last seen recently';

  @override
  String get presenceLastWeek => 'Last seen within a week';

  @override
  String get presenceLastMonth => 'Last seen within a month';

  @override
  String presenceLastSeenAt(String time) {
    return 'Last seen $time';
  }

  @override
  String groupMemberCount(int count) {
    return '$count members';
  }

  @override
  String get selectCountry => 'Select country';

  @override
  String get searchCountry => 'Search country';

  @override
  String get phoneNumberHint =>
      'Choose your country code and enter your number';

  @override
  String get phoneNumberHelp =>
      'Select your country, then enter your number without the country code. You can also paste a full number starting with +.';

  @override
  String get qrScanInstruction =>
      'Scan this QR code with Telegram on a device that is already logged in.';

  @override
  String get usePhoneNumber => 'Use phone number';

  @override
  String get invalidPhoneNumber =>
      'Enter a valid phone number for the selected country.';

  @override
  String get cancelQrLoginTitle => 'Cancel QR sign-in?';

  @override
  String get cancelQrLoginDescription =>
      'This cancels the current QR sign-in. Telegram must end the TDLib session to switch to phone login, which clears local Telegram data for this session. Continue?';

  @override
  String get chatListLoadFailed => 'Could not load the chat list.';

  @override
  String get telegramSessionRecoveryTitle => 'Reconnect your Telegram account';

  @override
  String get telegramSessionRecoveryMessage =>
      'Crossgram cannot open the Telegram session on this device. Your cloud chats remain in your Telegram account. You can set up a fresh session here; the local chat copy and temporary files on this device will be removed. Your Telegram account will not be deleted.';

  @override
  String get telegramSessionRecoveryConfirmation =>
      'Crossgram will remove the Telegram copy stored on this device and prepare a new session. You will need to sign in to Telegram again. Your account and cloud chats will not be deleted.';

  @override
  String get telegramSessionRecoveryFailed =>
      'Crossgram could not prepare a new session. Close any other Crossgram windows, then try again.';

  @override
  String get reconnectTelegram => 'Reconnect Telegram';

  @override
  String get runtimeCouldNotStart =>
      'The app could not start. Check the app configuration and try again.';

  @override
  String get archiveChat => 'Archive chat';

  @override
  String get unarchiveChat => 'Move to chats';

  @override
  String get pinChat => 'Pin chat';

  @override
  String get unpinChat => 'Unpin chat';

  @override
  String get markChatUnread => 'Mark as unread';

  @override
  String get markChatRead => 'Mark as read';

  @override
  String get chatActionFailed => 'Couldn\'t update the chat. Try again.';

  @override
  String get muteChat => 'Mute chat';

  @override
  String get unmuteChat => 'Unmute chat';

  @override
  String get clearChatHistory => 'Clear chat history';

  @override
  String get clearChatHistoryExplanation =>
      'Clear this chat\'s history from your Telegram account? This cannot be undone.';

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
  String get uploadingMedia => 'Uploading media';

  @override
  String get playAudio => 'Play audio';

  @override
  String get pauseAudio => 'Pause audio';

  @override
  String get mediaPlaybackUnavailable => 'Media playback unavailable';

  @override
  String get createChatFolder => 'Create chat folder';

  @override
  String get chatFolderName => 'Folder name';

  @override
  String get deleteChatFolder => 'Delete chat folder';

  @override
  String get deleteChatFolderExplanation =>
      'This folder will be deleted. The chats in your account will remain.';

  @override
  String get addToChatFolder => 'Add to folder';

  @override
  String get removeFromChatFolder => 'Remove from folder';

  @override
  String get camera => 'Camera';

  @override
  String get cameraUnavailable => 'No camera is available on this device.';

  @override
  String get cameraCaptureFailed =>
      'Media capture failed. Check camera and microphone permissions.';

  @override
  String get capturePhoto => 'Take photo';

  @override
  String get recordVideoNote => 'Record video note';

  @override
  String get stopRecording => 'Stop recording';

  @override
  String get recordingVideoNote => 'Recording';

  @override
  String sendingMediaQueueItem(int current, int total) {
    return 'Sending media $current of $total';
  }

  @override
  String get mediaAlbumSent => 'Media album sent';

  @override
  String get searchChatsSection => 'Chats';

  @override
  String get searchContactsSection => 'Contacts';

  @override
  String get searchMessagesSection => 'Messages';

  @override
  String get profileMedia => 'Media';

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
