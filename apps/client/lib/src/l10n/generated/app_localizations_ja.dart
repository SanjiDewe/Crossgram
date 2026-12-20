// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => 'Crossgram';

  @override
  String get settings => '設定';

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
  String get languageSection => '言語';

  @override
  String get appLanguage => 'アプリの言語';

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
  String get chatListTitle => 'チャット';

  @override
  String get profileTitle => 'プロフィール';

  @override
  String get profileLoadFailed => 'この Telegram プロフィールを読み込めませんでした。';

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
  String get usernameLabel => 'ユーザー名';

  @override
  String get bioLabel => '自己紹介';

  @override
  String get descriptionLabel => '説明';

  @override
  String get loadingChats => 'Telegram のチャットを読み込み中…';

  @override
  String get telegramNotConnected => 'Telegram に接続されていません';

  @override
  String get connectTelegram => 'Telegram に接続';

  @override
  String get connectService => 'Sanovabase サービスに接続';

  @override
  String get backendConnectDescription =>
      'Telegram はこの端末に接続済みです。Telegram でサインインして、この端末を Sanovabase の AI とアカウントサービスに接続してください。チャットセッションはこの端末に保持されます。';

  @override
  String get backendAwaitingApproval =>
      'Telegram で Sanovabase へのサインインを承認して設定を完了してください。';

  @override
  String get invoiceHistory => '請求と支払い';

  @override
  String get unlinkAccount => 'アカウントを切断';

  @override
  String get offline => 'オフライン — ローカルのチャットは引き続き利用できます。新しいメッセージは接続を待ちます。';

  @override
  String get noChats => 'チャットはありません';

  @override
  String get loadMoreChats => 'さらにチャットを読み込む';

  @override
  String get noMessages => 'ローカルメッセージはありません';

  @override
  String get noMessagesHint => 'このチャットのメッセージがここに表示されます。';

  @override
  String get loadingChatHistory => 'チャット履歴を読み込み中…';

  @override
  String get chatHistoryLoadFailed => 'チャット履歴を読み込めませんでした。';

  @override
  String get loadOlderMessages => '古いメッセージを読み込む';

  @override
  String get loadingOlderMessages => '古いメッセージを読み込み中…';

  @override
  String get chatHistoryLoadFailedRetry => '古いメッセージを読み込めませんでした。再試行してください。';

  @override
  String get archivedChat => 'アーカイブ済み';

  @override
  String get archiveFolderTitle => 'アーカイブ済みチャット';

  @override
  String get searchChatsHint => 'チャットを検索';

  @override
  String get searchFilter => '検索フィルター';

  @override
  String get searchFilterAll => 'すべて';

  @override
  String get searchFilterPhotos => '写真';

  @override
  String get searchFilterVideos => '動画';

  @override
  String get searchFilterFiles => 'ファイル';

  @override
  String get searchFilterLinks => 'リンク';

  @override
  String get searchChatType => 'チャットの種類';

  @override
  String get searchChatTypeAll => 'すべてのチャット';

  @override
  String get openChat => 'チャットを開く';

  @override
  String get mediaPhoto => '写真';

  @override
  String get unsupportedTelegramContent => 'このTelegramメッセージはまだ表示できません。';

  @override
  String get mediaVideo => '動画';

  @override
  String get mediaFile => 'ファイル';

  @override
  String get mediaAudio => '音声';

  @override
  String get mediaVoiceMessage => 'ボイスメッセージ';

  @override
  String get mediaAnimation => 'アニメーション';

  @override
  String get aiInactive => 'AI は無効です';

  @override
  String get freeTrialLabel => '無料トライアル';

  @override
  String get freeTrialAvailable => '7日間の無料トライアルを利用できます';

  @override
  String get freeTrialExpired => '無料トライアルの期限切れ';

  @override
  String get freeTrialExhausted => '無料トライアルの上限に達しました';

  @override
  String freeTrialUsage(
    String characters,
    String seconds,
    String textRequests,
    String voiceRequests,
  ) {
    return '$characters 文字 • 音声 $seconds 秒 • 本日: テキスト $textRequests / 音声 $voiceRequests';
  }

  @override
  String get phoneConnectTitle => 'Telegram アカウントを接続';

  @override
  String get phoneNumber => '電話番号';

  @override
  String get continueButton => '続行';

  @override
  String get cancel => 'キャンセル';

  @override
  String get qrLogin => '別の端末の QR コードを使用';

  @override
  String get firstName => '名';

  @override
  String get lastName => '姓';

  @override
  String get emailAddress => 'メールアドレス';

  @override
  String get emailCode => 'メールコード';

  @override
  String get loginCode => 'Telegram ログインコード';

  @override
  String get twoStepPassword => '2 段階認証パスワード';

  @override
  String get registrationTitle => '登録を完了';

  @override
  String get verifyOtherDevice => '別の端末で確認';

  @override
  String get starting => '開始中…';

  @override
  String get awaitingCode => 'Telegram から届いたコードを入力';

  @override
  String get loginGenericError => 'エラーが発生しました。もう一度お試しください。';

  @override
  String get savedLocally => 'この端末に保存しました。';

  @override
  String get translationSection => '翻訳';

  @override
  String get mediaSection => 'Media';

  @override
  String get targetLanguageLabel => '既定の翻訳先言語';

  @override
  String get targetLanguageHint => 'チャットごとに変更できます。';

  @override
  String get sendDirectly => '翻訳を直接送信';

  @override
  String get sendDirectlyHint => 'オフの場合、送信前に翻訳を確認できます。';

  @override
  String get autoIncoming => '受信メッセージを自動翻訳';

  @override
  String get autoIncomingHint => 'このチャットの新しいメッセージのみ対象です。';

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
  String get saveSettings => '設定を保存';

  @override
  String get settingsSaved => '設定をこの端末に保存しました。';

  @override
  String get settingsSaveFailed => '設定を保存できませんでした。';

  @override
  String get subscriptionSection => 'サブスクリプション';

  @override
  String get replyMessage => '返信';

  @override
  String get translateMessage => '翻訳';

  @override
  String get copyMessage => 'コピー';

  @override
  String get editMessage => '編集';

  @override
  String get forwardMessage => '転送';

  @override
  String get deleteMessage => '削除';

  @override
  String get pinMessage => 'メッセージをピン留め';

  @override
  String get unpinMessage => 'メッセージのピン留めを解除';

  @override
  String get messageActions => 'メッセージの操作';

  @override
  String get reactMessage => 'リアクション';

  @override
  String get sendMessage => 'メッセージを送信';

  @override
  String get sendMessagesDisabledByAdmins =>
      'Sending messages is disabled by the group administrators.';

  @override
  String get voiceTranslation => '音声翻訳';

  @override
  String get privateChatType => 'プライベートチャット';

  @override
  String get basicGroupType => 'グループ';

  @override
  String get supergroupType => 'スーパーグループ';

  @override
  String get channelType => 'チャネル';

  @override
  String get buyPackage => 'プランを購入する';

  @override
  String get supportRefund => 'サポートと返金';

  @override
  String get refundPolicy => '払い戻しリクエストは手動で確認され、自動的には承認されません。';

  @override
  String get contactTelegram => '電報でのお問い合わせ';

  @override
  String get contactEmail => 'メールでのお問い合わせ';

  @override
  String get openAppFailed => '要求されたアプリを開けませんでした。';

  @override
  String get subscriptionNotLoaded => 'サブスクリプションがロードされていません';

  @override
  String get backendSessionStatus => 'バックエンド セッションがアクティブになると、ステータスが表示されます。';

  @override
  String get paymentWaitingCapacity => '支払い完了、定員待ち';

  @override
  String activePlan(String plan) {
    return 'アクティブなプラン: $plan';
  }

  @override
  String get noActiveEntitlement => 'アクティブなサブスクリプションはありません。';

  @override
  String paymentQueuePosition(Object position) {
    return '支払いキューの位置: $position';
  }

  @override
  String quotaTypesAvailable(Object count) {
    return '利用可能な $count クォータ タイプ';
  }

  @override
  String queuedPlans(Object count) {
    return 'キューに入れられたプラン: $count';
  }

  @override
  String get refreshStatus => 'ステータスの更新';

  @override
  String get fieldRequired => 'この項目は必須です。';

  @override
  String get paymentOptionsUnavailable => '支払いオプションを読み込めませんでした。後でもう一度試してください。';

  @override
  String get paymentRoutesUnavailable => '利用できる検証済みのアセットとネットワークの組み合わせはありません。';

  @override
  String get selectPlan => 'プランを選択してください';

  @override
  String get plan => 'プラン';

  @override
  String get assetAndNetwork => '資産とネットワーク';

  @override
  String get network => 'ネットワーク';

  @override
  String get asset => '資産';

  @override
  String get verifiedInvoiceOnly =>
      '最終的な暗号通貨の金額、手数料、宛先アドレス、および為替レートは、検証されたバックエンドの請求書から取得されます。';

  @override
  String get creatingInvoice => '請求書を作成中…';

  @override
  String get createInvoice => '請求書の作成';

  @override
  String get invoiceReady => '請求書の準備ができました';

  @override
  String get amountReceived => '受取金​​額';

  @override
  String get networkFee => 'ネットワーク料金';

  @override
  String get finalTransferAmount => '最終送金額';

  @override
  String get destinationAddress => '宛先アドレス';

  @override
  String get tokenContract => 'トークンコントラクト/資産識別子';

  @override
  String get invoiceValid30Minutes => '請求書の有効期限は 30 分間です';

  @override
  String remainingTime(String time) {
    return '残り時間: $time';
  }

  @override
  String get expiredInvoiceReconcile => '請求書の有効期限が切れました - 有効な支払いはまだ調整されています。';

  @override
  String get sendOnlyListedNetwork =>
      'リストされたネットワーク上でリストされたアセットのみを送信します。プランは、バックエンドが最終的な COMPLETE ステータスを確認した後にアクティブ化されます。';

  @override
  String get retry => 'リトライ';

  @override
  String get paymentRequestConflict => '請求書のリクエストが競合しました。再試行する前に更新してください。';

  @override
  String get invoiceCreationFailed => '請求書を安全に作成できませんでした。もう一度試してください。';

  @override
  String get noInvoices => 'まだ請求書はありません。';

  @override
  String invoiceStatus(String status) {
    return 'ステータス: $status';
  }

  @override
  String get invoicePending => '支払い待ち';

  @override
  String get invoiceExpired => '請求書の有効期限が切れました';

  @override
  String get ownerManualReview => 'オーナーマニュアルのレビュー';

  @override
  String get verificationFailed => '検証に失敗しました';

  @override
  String get invoiceCountdownExpired => '請求書の有効期限が切れました - 有効な支払いはまだ調整されています。';

  @override
  String waitingPosition(Object position) {
    return '支払い完了 • キャパシティ待ち (ポジション $position)';
  }

  @override
  String transactions(String hashes) {
    return 'トランザクション: $hashes';
  }

  @override
  String planDurationSummary(Object days, Object characters, Object minutes) {
    return '$days 日 • $characters 文字数 • $minutes STT 分';
  }

  @override
  String get disconnectDeviceTitle => 'このアカウントをこのデバイスから切断しますか?';

  @override
  String get disconnectDeviceDescription =>
      'これにより、Crossgram セッションが取り消され、ローカル Telegram データベース、暗号化キー、キャッシュ、およびトークンがこのデバイスから削除されます。請求書と支払いの履歴はバックエンドに残ります。';

  @override
  String get accountDisconnected => 'アカウントが切断されました。';

  @override
  String disconnectIncomplete(String code) {
    return 'クリーンアップが不完全です ($code)。このデバイスがきれいであるとは考えないでください。';
  }

  @override
  String get disconnecting => '切断中…';

  @override
  String get disconnectAndDeleteLocalData => 'ローカルデータの切断と削除';

  @override
  String get disconnectBackendFailed =>
      'Crossgramでログアウトを確認できませんでした。インターネット接続を確認して、もう一度お試しください。';

  @override
  String get disconnectTelegramCleanupFailed =>
      'このデバイスから一部のTelegramデータを削除できませんでした。別のアカウントでログインする前に、もう一度お試しください。';

  @override
  String get disconnectSecretCleanupFailed =>
      'このデバイスから一部のアカウントデータを削除できませんでした。もう一度お試しください。';

  @override
  String get disconnectGenericFailed => 'ログアウトを完了できませんでした。もう一度お試しください。';

  @override
  String get deleteMessagePrompt => 'メッセージを削除しますか?';

  @override
  String get deleteMessageExplanation =>
      'このメッセージをこのアカウントのみ削除するか、Telegram で許可されている場合は全員に対して削除するかを選択します。';

  @override
  String get deleteForMe => '私のために削除してください';

  @override
  String get deleteForEveryone => '全員に削除';

  @override
  String get forwardTo => 'に転送';

  @override
  String get noForwardTargets => '他のチャットは利用できません。';

  @override
  String get microphoneStartFailed => 'マイクを開始できませんでした。';

  @override
  String get recordingActiveNotice => '録音はアクティブです。オーディオは処理されるまでメモリ内に残ります。';

  @override
  String get voiceNoteRecordingNotice =>
      '録音はTelegramに送信するかキャンセルするまで、このデバイスに保存されます。';

  @override
  String get cancelRecording => '録音をキャンセルする';

  @override
  String get finishRecording => '録音を終了する';

  @override
  String get translationPreview => '翻訳プレビュー';

  @override
  String get textToSend => '送信するテキスト';

  @override
  String get send => '送信';

  @override
  String get operationFailed => '操作は失敗しました。もう一度試してください。';

  @override
  String get telegramActionNotAllowed => 'Telegram はこのチャットでこの操作を許可していません。';

  @override
  String get cancelUnconfirmed => 'キャンセルは確認できませんでした。';

  @override
  String get messageStatusSending => '送信中';

  @override
  String get messageStatusSent => 'Telegramで送信済み';

  @override
  String get messageStatusFailed => 'Telegramでメッセージを送信できませんでした';

  @override
  String get messageStatusRead => 'Telegramで既読';

  @override
  String get messageSent => 'メッセージが送信されました。';

  @override
  String get messageNotSent => '電報はメッセージが送信されていないことを確認した。';

  @override
  String get sendStatusUnknown => '送信ステータスが不明です。メッセージは自動的に再送信されませんでした。';

  @override
  String get translationSent => '翻訳を送信しました。';

  @override
  String get doNotRetryUnknownSend => '送信ステータスが不明です。調整されるまで再試行しないでください。';

  @override
  String get translationFailed => '翻訳に失敗しました。';

  @override
  String get voiceSentAsText => '音声翻訳をテキストとして送信します。';

  @override
  String get voiceSendNotRetried => '送信ステータスが不明です。音声翻訳は再送信されませんでした。';

  @override
  String get voiceSendFailed => '音声翻訳を送信できませんでした。';

  @override
  String get telegramConnected => 'Telegramに接続済み';

  @override
  String get telegramConnecting => 'Telegramに接続中…';

  @override
  String get telegramOffline => 'Telegramはオフラインです';

  @override
  String get telegramDisconnected => 'Telegramから切断されました';

  @override
  String get attachMedia => 'メディアを添付';

  @override
  String get downloadMedia => 'メディアをダウンロード';

  @override
  String get openMedia => 'メディアを開く';

  @override
  String get downloadingMedia => 'メディアをダウンロード中…';

  @override
  String get selectMessage => 'メッセージを選択';

  @override
  String selectedMessagesCount(int count) {
    return '$count 件選択中';
  }

  @override
  String get copySelectedMessages => '選択したメッセージをコピー';

  @override
  String get deleteSelectedMessages => 'Delete selected messages';

  @override
  String get deleteSelectedMessagesPrompt => 'Delete selected messages?';

  @override
  String get cancelSelection => '選択を解除';

  @override
  String get savedMessages => '保存したメッセージ';

  @override
  String get presenceOnline => 'オンライン';

  @override
  String get activityTyping => '入力中…';

  @override
  String get activityRecordingVoiceNote => '音声メッセージを録音中…';

  @override
  String get presenceOffline => 'オフライン';

  @override
  String get presenceRecently => '最近オンライン';

  @override
  String get presenceLastWeek => '1週間以内にオンライン';

  @override
  String get presenceLastMonth => '1か月以内にオンライン';

  @override
  String presenceLastSeenAt(String time) {
    return '最終オンライン $time';
  }

  @override
  String groupMemberCount(int count) {
    return 'メンバー $count 人';
  }

  @override
  String get selectCountry => '国を選択';

  @override
  String get searchCountry => '国を検索';

  @override
  String get phoneNumberHint => '国番号を選択して電話番号を入力してください';

  @override
  String get phoneNumberHelp =>
      '国を選択し、国番号を除いた電話番号を入力してください。「+」から始まる国際電話番号を貼り付けることもできます。';

  @override
  String get qrScanInstruction =>
      'すでにログイン済みの端末の Telegram でこの QR コードをスキャンしてください。';

  @override
  String get usePhoneNumber => '電話番号を使用';

  @override
  String get invalidPhoneNumber => '選択した国の有効な電話番号を入力してください。';

  @override
  String get cancelQrLoginTitle => 'QR ログインをキャンセルしますか？';

  @override
  String get cancelQrLoginDescription =>
      '現在の QR ログインをキャンセルします。電話番号ログインに切り替えるには TDLib セッションを終了する必要があり、このセッションの Telegram ローカルデータが削除されます。続行しますか？';

  @override
  String get chatListLoadFailed => 'チャット一覧を読み込めませんでした。';

  @override
  String get telegramSessionRecoveryTitle => 'Telegramアカウントを再接続';

  @override
  String get telegramSessionRecoveryMessage =>
      'このデバイスでTelegramセッションを開けません。クラウドチャットはTelegramアカウントに保存されています。ここで新しいセッションを設定できます。このデバイスにあるチャットのコピーと一時ファイルは削除されます。Telegramアカウントは削除されません。';

  @override
  String get telegramSessionRecoveryConfirmation =>
      'このデバイスに保存されたTelegramのコピーを削除し、新しいセッションを準備します。Telegramに再度ログインする必要があります。アカウントやクラウドチャットは削除されません。';

  @override
  String get telegramSessionRecoveryFailed =>
      '新しいセッションを準備できませんでした。ほかのCrossgramウィンドウを閉じて、もう一度お試しください。';

  @override
  String get reconnectTelegram => 'Telegramを再接続';

  @override
  String get runtimeCouldNotStart => 'アプリを起動できませんでした。アプリの設定を確認して、もう一度お試しください。';

  @override
  String get archiveChat => 'チャットをアーカイブ';

  @override
  String get unarchiveChat => 'チャットをアーカイブ解除';

  @override
  String get pinChat => 'チャットをピン留め';

  @override
  String get unpinChat => 'チャットのピン留めを解除';

  @override
  String get markChatUnread => '未読にする';

  @override
  String get markChatRead => '既読にする';

  @override
  String get chatActionFailed => 'チャットを更新できませんでした。もう一度お試しください。';

  @override
  String get muteChat => 'チャットをミュート';

  @override
  String get unmuteChat => 'ミュートを解除';

  @override
  String get clearChatHistory => 'チャット履歴を削除';

  @override
  String get clearChatHistoryExplanation =>
      'このチャットの履歴をTelegramアカウントから削除します。この操作は元に戻せません。';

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
  String get uploadingMedia => 'メディアをアップロード中';

  @override
  String get playAudio => '音声を再生';

  @override
  String get pauseAudio => '音声を一時停止';

  @override
  String get mediaPlaybackUnavailable => 'メディアを再生できません';

  @override
  String get createChatFolder => 'チャットフォルダーを作成';

  @override
  String get chatFolderName => 'フォルダー名';

  @override
  String get deleteChatFolder => 'チャットフォルダーを削除';

  @override
  String get deleteChatFolderExplanation => 'フォルダーを削除します。アカウント内のチャットは残ります。';

  @override
  String get addToChatFolder => 'フォルダーに追加';

  @override
  String get removeFromChatFolder => 'フォルダーから削除';

  @override
  String get camera => 'カメラ';

  @override
  String get cameraUnavailable => 'このデバイスではカメラを利用できません。';

  @override
  String get cameraCaptureFailed => 'メディアを撮影できませんでした。カメラとマイクの権限を確認してください。';

  @override
  String get capturePhoto => '写真を撮影';

  @override
  String get recordVideoNote => 'ビデオノートを録画';

  @override
  String get stopRecording => '録画を停止';

  @override
  String get recordingVideoNote => '録画中';

  @override
  String sendingMediaQueueItem(int current, int total) {
    return 'メディアを送信中 $current/$total';
  }

  @override
  String get mediaAlbumSent => 'メディアアルバムを送信しました';

  @override
  String get searchChatsSection => 'チャット';

  @override
  String get searchContactsSection => '連絡先';

  @override
  String get searchMessagesSection => 'メッセージ';

  @override
  String get profileMedia => 'メディア';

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
