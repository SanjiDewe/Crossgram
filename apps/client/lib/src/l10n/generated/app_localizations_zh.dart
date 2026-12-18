// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'Crossgram';

  @override
  String get settings => '设置';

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
  String get languageSection => '语言';

  @override
  String get appLanguage => '应用语言';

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
  String get chatListTitle => '聊天';

  @override
  String get profileTitle => '个人资料';

  @override
  String get profileLoadFailed => '无法加载此 Telegram 个人资料。';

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
  String get usernameLabel => '用户名';

  @override
  String get bioLabel => '简介';

  @override
  String get descriptionLabel => '描述';

  @override
  String get loadingChats => '正在加载 Telegram 聊天…';

  @override
  String get telegramNotConnected => 'Telegram 未连接';

  @override
  String get connectTelegram => '连接 Telegram';

  @override
  String get connectService => '连接 Sanovabase 服务';

  @override
  String get backendConnectDescription =>
      'Telegram 已在本機連線。請使用 Telegram 登入，將此裝置連結至 Sanovabase AI 與帳戶服務。聊天工作階段會保留在此裝置上。';

  @override
  String get backendAwaitingApproval => '請在 Telegram 中核准 Sanovabase 登入以完成設定。';

  @override
  String get invoiceHistory => '账单和付款';

  @override
  String get unlinkAccount => '断开账号';

  @override
  String get offline => '离线 — 本地聊天仍可查看。新消息将在恢复连接后处理。';

  @override
  String get noChats => '暂无聊天';

  @override
  String get loadMoreChats => '加载更多聊天';

  @override
  String get noMessages => '没有本地消息';

  @override
  String get noMessagesHint => '此聊天的消息会显示在这里。';

  @override
  String get loadingChatHistory => '正在加载聊天记录…';

  @override
  String get chatHistoryLoadFailed => '无法加载聊天记录。';

  @override
  String get loadOlderMessages => '加载更早的消息';

  @override
  String get loadingOlderMessages => '正在加载更早的消息…';

  @override
  String get chatHistoryLoadFailedRetry => '无法加载更早的消息。请重试。';

  @override
  String get archivedChat => '已归档';

  @override
  String get archiveFolderTitle => '已归档的聊天';

  @override
  String get searchChatsHint => '搜索聊天';

  @override
  String get searchFilter => '搜索筛选';

  @override
  String get searchFilterAll => '全部';

  @override
  String get searchFilterPhotos => '照片';

  @override
  String get searchFilterVideos => '视频';

  @override
  String get searchFilterFiles => '文件';

  @override
  String get searchFilterLinks => '链接';

  @override
  String get searchChatType => '聊天类型';

  @override
  String get searchChatTypeAll => '所有聊天类型';

  @override
  String get openChat => '打开聊天';

  @override
  String get mediaPhoto => '照片';

  @override
  String get unsupportedTelegramContent => '目前无法显示这条 Telegram 消息。';

  @override
  String get mediaVideo => '视频';

  @override
  String get mediaFile => '文件';

  @override
  String get mediaAudio => '音频';

  @override
  String get mediaVoiceMessage => '语音消息';

  @override
  String get mediaAnimation => '动画';

  @override
  String get aiInactive => 'AI 未启用';

  @override
  String get freeTrialLabel => '免费试用';

  @override
  String get freeTrialAvailable => '可使用 7 天免费试用';

  @override
  String get freeTrialExpired => '免费试用已过期';

  @override
  String get freeTrialExhausted => '免费试用额度已用完';

  @override
  String freeTrialUsage(
    String characters,
    String seconds,
    String textRequests,
    String voiceRequests,
  ) {
    return '$characters 个字符 • $seconds 秒语音 • 今日：文本 $textRequests / 语音 $voiceRequests';
  }

  @override
  String get phoneConnectTitle => '连接你的 Telegram 账号';

  @override
  String get phoneNumber => '电话号码';

  @override
  String get continueButton => '继续';

  @override
  String get cancel => '取消';

  @override
  String get qrLogin => '使用另一台设备上的二维码';

  @override
  String get firstName => '名字';

  @override
  String get lastName => '姓氏';

  @override
  String get emailAddress => '电子邮箱';

  @override
  String get emailCode => '邮箱验证码';

  @override
  String get loginCode => 'Telegram 登录验证码';

  @override
  String get twoStepPassword => '两步验证密码';

  @override
  String get registrationTitle => '完成注册';

  @override
  String get verifyOtherDevice => '在另一台设备上确认';

  @override
  String get starting => '正在启动…';

  @override
  String get awaitingCode => '请输入 Telegram 发送的验证码';

  @override
  String get loginGenericError => '发生错误，请重试。';

  @override
  String get savedLocally => '已保存在此设备。';

  @override
  String get translationSection => '翻译';

  @override
  String get mediaSection => 'Media';

  @override
  String get targetLanguageLabel => '默认目标语言';

  @override
  String get targetLanguageHint => '可针对每个聊天单独更改。';

  @override
  String get sendDirectly => '直接发送译文';

  @override
  String get sendDirectlyHint => '关闭时，译文会先显示供你检查，再发送。';

  @override
  String get autoIncoming => '自动翻译收到的消息';

  @override
  String get autoIncomingHint => '仅适用于此聊天的新消息。';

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
  String get saveSettings => '保存设置';

  @override
  String get settingsSaved => '设置已保存在此设备。';

  @override
  String get settingsSaveFailed => '无法保存设置。';

  @override
  String get subscriptionSection => '订阅';

  @override
  String get replyMessage => '回复';

  @override
  String get translateMessage => '翻译';

  @override
  String get copyMessage => '复制';

  @override
  String get editMessage => '编辑';

  @override
  String get forwardMessage => '转发';

  @override
  String get deleteMessage => '删除';

  @override
  String get pinMessage => '置顶消息';

  @override
  String get unpinMessage => '取消置顶消息';

  @override
  String get messageActions => '消息操作';

  @override
  String get reactMessage => '回应';

  @override
  String get sendMessage => '发送消息';

  @override
  String get sendMessagesDisabledByAdmins =>
      'Sending messages is disabled by the group administrators.';

  @override
  String get voiceTranslation => '语音翻译';

  @override
  String get privateChatType => '私人聊天';

  @override
  String get basicGroupType => '团体';

  @override
  String get supergroupType => '超群';

  @override
  String get channelType => '渠道';

  @override
  String get buyPackage => '购买计划';

  @override
  String get supportRefund => '支持和退款';

  @override
  String get refundPolicy => '退款请求是手动审核的，不会自动批准。';

  @override
  String get contactTelegram => '通过电报联系';

  @override
  String get contactEmail => '通过电子邮件联系';

  @override
  String get openAppFailed => '无法打开请求的应用程序。';

  @override
  String get subscriptionNotLoaded => '订阅未加载';

  @override
  String get backendSessionStatus => '后端会话处于活动状态后会显示状态。';

  @override
  String get paymentWaitingCapacity => '付款完成·等待容量';

  @override
  String activePlan(String plan) {
    return '活动计划：$plan';
  }

  @override
  String get noActiveEntitlement => '没有活跃的订阅。';

  @override
  String paymentQueuePosition(Object position) {
    return '支付队列位置：$position';
  }

  @override
  String quotaTypesAvailable(Object count) {
    return '$count 可用配额类型';
  }

  @override
  String queuedPlans(Object count) {
    return '排队计划：$count';
  }

  @override
  String get refreshStatus => '刷新状态';

  @override
  String get fieldRequired => '此字段是必需的。';

  @override
  String get paymentOptionsUnavailable => '无法加载付款选项。稍后再试。';

  @override
  String get paymentRoutesUnavailable => '没有经过验证的资产和网络组合可用。';

  @override
  String get selectPlan => '选择一个计划';

  @override
  String get plan => '计划';

  @override
  String get assetAndNetwork => '资产与网络';

  @override
  String get network => '网络';

  @override
  String get asset => '资产';

  @override
  String get verifiedInvoiceOnly => '最终的加密金额、费用、目的地地址和汇率来自经过验证的后端发票。';

  @override
  String get creatingInvoice => '创建发票...';

  @override
  String get createInvoice => '创建发票';

  @override
  String get invoiceReady => '发票已准备好';

  @override
  String get amountReceived => '收到金额';

  @override
  String get networkFee => '网络费';

  @override
  String get finalTransferAmount => '最终转账金额';

  @override
  String get destinationAddress => '目的地地址';

  @override
  String get tokenContract => '代币合约/资产标识符';

  @override
  String get invoiceValid30Minutes => '发票有效期为30分钟';

  @override
  String remainingTime(String time) {
    return '剩余时间：$time';
  }

  @override
  String get expiredInvoiceReconcile => '发票已过期 - 有效付款仍可核对。';

  @override
  String get sendOnlyListedNetwork =>
      '仅发送列出的网络上的列出的资产。该计划在后端验证最终的 COMPLETE 状态后激活。';

  @override
  String get retry => '重试';

  @override
  String get paymentRequestConflict => '发票请求有冲突。重试之前先刷新一下。';

  @override
  String get invoiceCreationFailed => '无法安全创建发票。请再试一次。';

  @override
  String get noInvoices => '还没有发票。';

  @override
  String invoiceStatus(String status) {
    return '状态：$status';
  }

  @override
  String get invoicePending => '等待付款';

  @override
  String get invoiceExpired => '发票已过期';

  @override
  String get ownerManualReview => '车主手册审核';

  @override
  String get verificationFailed => '验证失败';

  @override
  String get invoiceCountdownExpired => '发票已过期 - 有效付款仍可核对。';

  @override
  String waitingPosition(Object position) {
    return '付款完成 • 等待容量（位置 $position）';
  }

  @override
  String transactions(String hashes) {
    return '交易：$hashes';
  }

  @override
  String planDurationSummary(Object days, Object characters, Object minutes) {
    return '$days 天 • $characters 字符 • $minutes STT 分钟';
  }

  @override
  String get disconnectDeviceTitle => '断开此帐户与该设备的连接吗？';

  @override
  String get disconnectDeviceDescription =>
      '这将撤销 Crossgram 会话并从该设备中删除本地 Telegram 数据库、加密密钥、缓存和令牌。发票和付款历史记录保留在后端。';

  @override
  String get accountDisconnected => '帐户已断开连接。';

  @override
  String disconnectIncomplete(String code) {
    return '清理不完整 ($code)。不要假设该设备是干净的。';
  }

  @override
  String get disconnecting => '正在断开连接...';

  @override
  String get disconnectAndDeleteLocalData => '断开连接并删除本地数据';

  @override
  String get disconnectBackendFailed => 'Crossgram 无法确认已退出登录。请检查网络连接后重试。';

  @override
  String get disconnectTelegramCleanupFailed =>
      '无法从此设备删除部分 Telegram 数据。请在使用其他账号登录前重试。';

  @override
  String get disconnectSecretCleanupFailed => '无法从此设备删除部分账号数据。请重试。';

  @override
  String get disconnectGenericFailed => '退出登录未完成，请重试。';

  @override
  String get deleteMessagePrompt => '删除消息？';

  @override
  String get deleteMessageExplanation =>
      '选择是仅为该帐户删除该消息，还是为所有人（如果 Telegram 允许）删除该消息。';

  @override
  String get deleteForMe => '为我删除';

  @override
  String get deleteForEveryone => '为大家删除';

  @override
  String get forwardTo => '转发至';

  @override
  String get noForwardTargets => '没有其他聊天可用。';

  @override
  String get microphoneStartFailed => '无法启动麦克风。';

  @override
  String get recordingActiveNotice => '录音处于活动状态。音频在被处理之前一直保留在内存中。';

  @override
  String get voiceNoteRecordingNotice => '录音会保留在此设备上，直到你发送到 Telegram 或取消。';

  @override
  String get cancelRecording => '取消录音';

  @override
  String get finishRecording => '完成录音';

  @override
  String get translationPreview => '翻译预览';

  @override
  String get textToSend => '要发送的文本';

  @override
  String get send => '发送';

  @override
  String get operationFailed => '操作失败。请再试一次。';

  @override
  String get telegramActionNotAllowed => 'Telegram 不允许在此聊天中执行此操作。';

  @override
  String get cancelUnconfirmed => '无法确认取消。';

  @override
  String get messageStatusSending => '发送中';

  @override
  String get messageStatusSent => '已通过 Telegram 发送';

  @override
  String get messageStatusFailed => 'Telegram 无法发送此消息';

  @override
  String get messageStatusRead => '已在 Telegram 中读过';

  @override
  String get messageSent => '消息已发送。';

  @override
  String get messageNotSent => 'Telegram 确认消息未发送。';

  @override
  String get sendStatusUnknown => '发送状态未知。该消息不会自动再次发送。';

  @override
  String get translationSent => '翻译已发送。';

  @override
  String get doNotRetryUnknownSend => '发送状态未知。在协调之前请勿重试。';

  @override
  String get translationFailed => '翻译失败。';

  @override
  String get voiceSentAsText => '语音翻译以文本形式发送。';

  @override
  String get voiceSendNotRetried => '发送状态未知。语音翻译没有再次发送。';

  @override
  String get voiceSendFailed => '无法发送语音翻译。';

  @override
  String get telegramConnected => '已连接到 Telegram';

  @override
  String get telegramConnecting => '正在连接 Telegram…';

  @override
  String get telegramOffline => 'Telegram 离线';

  @override
  String get telegramDisconnected => 'Telegram 已断开连接';

  @override
  String get attachMedia => '附加媒体';

  @override
  String get downloadMedia => '下载媒体';

  @override
  String get openMedia => '打开媒体';

  @override
  String get downloadingMedia => '正在下载媒体…';

  @override
  String get selectMessage => '选择消息';

  @override
  String selectedMessagesCount(int count) {
    return '已选择 $count 条';
  }

  @override
  String get copySelectedMessages => '复制所选消息';

  @override
  String get deleteSelectedMessages => 'Delete selected messages';

  @override
  String get deleteSelectedMessagesPrompt => 'Delete selected messages?';

  @override
  String get cancelSelection => '取消选择';

  @override
  String get savedMessages => '收藏的消息';

  @override
  String get presenceOnline => '在线';

  @override
  String get activityTyping => '正在输入…';

  @override
  String get activityRecordingVoiceNote => '正在录制语音消息…';

  @override
  String get presenceOffline => '离线';

  @override
  String get presenceRecently => '最近上线';

  @override
  String get presenceLastWeek => '一周内上线';

  @override
  String get presenceLastMonth => '一个月内上线';

  @override
  String presenceLastSeenAt(String time) {
    return '最后上线时间：$time';
  }

  @override
  String groupMemberCount(int count) {
    return '$count 位成员';
  }

  @override
  String get selectCountry => '选择国家/地区';

  @override
  String get searchCountry => '搜索国家/地区';

  @override
  String get phoneNumberHint => '选择国家/地区代码并输入号码';

  @override
  String get phoneNumberHelp => '选择国家/地区，然后输入不含国家/地区代码的号码。也可以粘贴以 + 开头的完整号码。';

  @override
  String get qrScanInstruction => '请使用已登录设备上的 Telegram 扫描此二维码。';

  @override
  String get usePhoneNumber => '使用电话号码';

  @override
  String get invalidPhoneNumber => '请输入所选国家/地区的有效电话号码。';

  @override
  String get cancelQrLoginTitle => '取消二维码登录？';

  @override
  String get cancelQrLoginDescription =>
      '这会取消当前二维码登录。切换到手机号登录需要 Telegram 结束 TDLib 会话，这会清除此会话的本地 Telegram 数据。要继续吗？';

  @override
  String get chatListLoadFailed => '无法加载聊天列表。';

  @override
  String get telegramSessionRecoveryTitle => '重新连接 Telegram 账号';

  @override
  String get telegramSessionRecoveryMessage =>
      'Crossgram 无法打开此设备上的 Telegram 会话。云端聊天仍保存在你的 Telegram 账号中。你可以在此设置新会话；此设备上的聊天副本和临时文件将被删除。你的 Telegram 账号不会被删除。';

  @override
  String get telegramSessionRecoveryConfirmation =>
      'Crossgram 将删除此设备上保存的 Telegram 副本并准备新会话。你需要重新登录 Telegram。账号和云端聊天不会被删除。';

  @override
  String get telegramSessionRecoveryFailed =>
      'Crossgram 无法准备新会话。请关闭其他 Crossgram 窗口后重试。';

  @override
  String get reconnectTelegram => '重新连接 Telegram';

  @override
  String get runtimeCouldNotStart => '应用无法启动。请检查应用配置后重试。';

  @override
  String get archiveChat => '归档聊天';

  @override
  String get unarchiveChat => '取消归档';

  @override
  String get pinChat => '置顶聊天';

  @override
  String get unpinChat => '取消置顶';

  @override
  String get markChatUnread => '标记为未读';

  @override
  String get markChatRead => '标记为已读';

  @override
  String get chatActionFailed => '无法更新聊天，请重试。';

  @override
  String get muteChat => '静音聊天';

  @override
  String get unmuteChat => '取消静音';

  @override
  String get clearChatHistory => '清除聊天记录';

  @override
  String get clearChatHistoryExplanation => '此聊天记录将从你的 Telegram 账户中删除。此操作无法撤销。';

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
  String get uploadingMedia => '正在上传媒体';

  @override
  String get playAudio => '播放音频';

  @override
  String get pauseAudio => '暂停音频';

  @override
  String get mediaPlaybackUnavailable => '无法播放媒体';

  @override
  String get createChatFolder => '创建聊天文件夹';

  @override
  String get chatFolderName => '文件夹名称';

  @override
  String get deleteChatFolder => '删除聊天文件夹';

  @override
  String get deleteChatFolderExplanation => '此文件夹将被删除，帐户中的聊天会保留。';

  @override
  String get addToChatFolder => '添加到文件夹';

  @override
  String get removeFromChatFolder => '从文件夹移除';

  @override
  String get camera => '相机';

  @override
  String get cameraUnavailable => '此设备没有可用的相机。';

  @override
  String get cameraCaptureFailed => '媒体拍摄失败。请检查相机和麦克风权限。';

  @override
  String get capturePhoto => '拍照';

  @override
  String get recordVideoNote => '录制视频留言';

  @override
  String get stopRecording => '停止录制';

  @override
  String get recordingVideoNote => '正在录制';

  @override
  String sendingMediaQueueItem(int current, int total) {
    return '正在发送媒体 $current/$total';
  }

  @override
  String get mediaAlbumSent => '媒体相册已发送';

  @override
  String get searchChatsSection => '聊天';

  @override
  String get searchContactsSection => '联系人';

  @override
  String get searchMessagesSection => '消息';

  @override
  String get profileMedia => '媒体';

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

/// The translations for Chinese, as used in China (`zh_CN`).
class AppLocalizationsZhCn extends AppLocalizationsZh {
  AppLocalizationsZhCn() : super('zh_CN');

  @override
  String get appTitle => 'Crossgram';

  @override
  String get settings => '设置';

  @override
  String get languageSection => '语言';

  @override
  String get appLanguage => '应用语言';

  @override
  String get chatListTitle => '聊天';

  @override
  String get profileTitle => '个人资料';

  @override
  String get profileLoadFailed => '无法加载此 Telegram 个人资料。';

  @override
  String get usernameLabel => '用户名';

  @override
  String get bioLabel => '简介';

  @override
  String get descriptionLabel => '描述';

  @override
  String get loadingChats => '正在加载 Telegram 聊天…';

  @override
  String get telegramNotConnected => 'Telegram 未连接';

  @override
  String get connectTelegram => '连接 Telegram';

  @override
  String get connectService => '连接 Sanovabase 服务';

  @override
  String get backendConnectDescription =>
      'Telegram 已在本机连接。请使用 Telegram 登录，将此设备关联到 Sanovabase AI 和账户服务。聊天会话会保留在此设备上。';

  @override
  String get backendAwaitingApproval => '请在 Telegram 中批准 Sanovabase 登录以完成设置。';

  @override
  String get invoiceHistory => '账单和付款';

  @override
  String get unlinkAccount => '断开账号';

  @override
  String get offline => '离线 — 本地聊天仍可查看。新消息将在恢复连接后处理。';

  @override
  String get noChats => '暂无聊天';

  @override
  String get loadMoreChats => '加载更多聊天';

  @override
  String get noMessages => '没有本地消息';

  @override
  String get noMessagesHint => '此聊天的消息会显示在这里。';

  @override
  String get loadingChatHistory => '正在加载聊天记录…';

  @override
  String get chatHistoryLoadFailed => '无法加载聊天记录。';

  @override
  String get loadOlderMessages => '加载更早的消息';

  @override
  String get loadingOlderMessages => '正在加载更早的消息…';

  @override
  String get chatHistoryLoadFailedRetry => '无法加载更早的消息。请重试。';

  @override
  String get archivedChat => '已归档';

  @override
  String get archiveFolderTitle => '已归档的聊天';

  @override
  String get searchChatsHint => '搜索聊天';

  @override
  String get searchFilter => '搜索筛选';

  @override
  String get searchFilterAll => '全部';

  @override
  String get searchFilterPhotos => '照片';

  @override
  String get searchFilterVideos => '视频';

  @override
  String get searchFilterFiles => '文件';

  @override
  String get searchFilterLinks => '链接';

  @override
  String get searchChatType => '聊天类型';

  @override
  String get searchChatTypeAll => '所有聊天类型';

  @override
  String get openChat => '打开聊天';

  @override
  String get mediaPhoto => '照片';

  @override
  String get unsupportedTelegramContent => '目前无法显示这条 Telegram 消息。';

  @override
  String get mediaVideo => '视频';

  @override
  String get mediaFile => '文件';

  @override
  String get mediaAudio => '音频';

  @override
  String get mediaVoiceMessage => '语音消息';

  @override
  String get mediaAnimation => '动画';

  @override
  String get aiInactive => 'AI 未启用';

  @override
  String get freeTrialLabel => '免费试用';

  @override
  String get freeTrialAvailable => '可使用 7 天免费试用';

  @override
  String get freeTrialExpired => '免费试用已过期';

  @override
  String get freeTrialExhausted => '免费试用额度已用完';

  @override
  String freeTrialUsage(
    String characters,
    String seconds,
    String textRequests,
    String voiceRequests,
  ) {
    return '$characters 个字符 • $seconds 秒语音 • 今日：文本 $textRequests / 语音 $voiceRequests';
  }

  @override
  String get phoneConnectTitle => '连接你的 Telegram 账号';

  @override
  String get phoneNumber => '电话号码';

  @override
  String get continueButton => '继续';

  @override
  String get cancel => '取消';

  @override
  String get qrLogin => '使用另一台设备上的二维码';

  @override
  String get firstName => '名字';

  @override
  String get lastName => '姓氏';

  @override
  String get emailAddress => '电子邮箱';

  @override
  String get emailCode => '邮箱验证码';

  @override
  String get loginCode => 'Telegram 登录验证码';

  @override
  String get twoStepPassword => '两步验证密码';

  @override
  String get registrationTitle => '完成注册';

  @override
  String get verifyOtherDevice => '在另一台设备上确认';

  @override
  String get starting => '正在启动…';

  @override
  String get awaitingCode => '请输入 Telegram 发送的验证码';

  @override
  String get loginGenericError => '发生错误，请重试。';

  @override
  String get savedLocally => '已保存在此设备。';

  @override
  String get translationSection => '翻译';

  @override
  String get targetLanguageLabel => '默认目标语言';

  @override
  String get targetLanguageHint => '可针对每个聊天单独更改。';

  @override
  String get sendDirectly => '直接发送译文';

  @override
  String get sendDirectlyHint => '关闭时，译文会先显示供你检查，再发送。';

  @override
  String get autoIncoming => '自动翻译收到的消息';

  @override
  String get autoIncomingHint => '仅适用于此聊天的新消息。';

  @override
  String get saveSettings => '保存设置';

  @override
  String get settingsSaved => '设置已保存在此设备。';

  @override
  String get settingsSaveFailed => '无法保存设置。';

  @override
  String get subscriptionSection => '订阅';

  @override
  String get replyMessage => '回复';

  @override
  String get translateMessage => '翻译';

  @override
  String get copyMessage => '复制';

  @override
  String get editMessage => '编辑';

  @override
  String get forwardMessage => '转发';

  @override
  String get deleteMessage => '删除';

  @override
  String get pinMessage => '置顶消息';

  @override
  String get unpinMessage => '取消置顶消息';

  @override
  String get messageActions => '消息操作';

  @override
  String get reactMessage => '回应';

  @override
  String get sendMessage => '发送消息';

  @override
  String get voiceTranslation => '语音翻译';

  @override
  String get privateChatType => '私人聊天';

  @override
  String get basicGroupType => '团体';

  @override
  String get supergroupType => '超群';

  @override
  String get channelType => '渠道';

  @override
  String get buyPackage => '购买计划';

  @override
  String get supportRefund => '支持和退款';

  @override
  String get refundPolicy => '退款请求是手动审核的，不会自动批准。';

  @override
  String get contactTelegram => '通过电报联系';

  @override
  String get contactEmail => '通过电子邮件联系';

  @override
  String get openAppFailed => '无法打开请求的应用程序。';

  @override
  String get subscriptionNotLoaded => '订阅未加载';

  @override
  String get backendSessionStatus => '后端会话处于活动状态后会显示状态。';

  @override
  String get paymentWaitingCapacity => '付款完成·等待容量';

  @override
  String activePlan(String plan) {
    return '活动计划：$plan';
  }

  @override
  String get noActiveEntitlement => '没有活跃的订阅。';

  @override
  String paymentQueuePosition(Object position) {
    return '支付队列位置：$position';
  }

  @override
  String quotaTypesAvailable(Object count) {
    return '$count 可用配额类型';
  }

  @override
  String queuedPlans(Object count) {
    return '排队计划：$count';
  }

  @override
  String get refreshStatus => '刷新状态';

  @override
  String get fieldRequired => '此字段是必需的。';

  @override
  String get paymentOptionsUnavailable => '无法加载付款选项。稍后再试。';

  @override
  String get paymentRoutesUnavailable => '没有经过验证的资产和网络组合可用。';

  @override
  String get selectPlan => '选择一个计划';

  @override
  String get plan => '计划';

  @override
  String get assetAndNetwork => '资产与网络';

  @override
  String get network => '网络';

  @override
  String get asset => '资产';

  @override
  String get verifiedInvoiceOnly => '最终的加密金额、费用、目的地地址和汇率来自经过验证的后端发票。';

  @override
  String get creatingInvoice => '创建发票...';

  @override
  String get createInvoice => '创建发票';

  @override
  String get invoiceReady => '发票已准备好';

  @override
  String get amountReceived => '收到金额';

  @override
  String get networkFee => '网络费';

  @override
  String get finalTransferAmount => '最终转账金额';

  @override
  String get destinationAddress => '目的地地址';

  @override
  String get tokenContract => '代币合约/资产标识符';

  @override
  String get invoiceValid30Minutes => '发票有效期为30分钟';

  @override
  String remainingTime(String time) {
    return '剩余时间：$time';
  }

  @override
  String get expiredInvoiceReconcile => '发票已过期 - 有效付款仍可核对。';

  @override
  String get sendOnlyListedNetwork =>
      '仅发送列出的网络上的列出的资产。该计划在后端验证最终的 COMPLETE 状态后激活。';

  @override
  String get retry => '重试';

  @override
  String get paymentRequestConflict => '发票请求有冲突。重试之前先刷新一下。';

  @override
  String get invoiceCreationFailed => '无法安全创建发票。请再试一次。';

  @override
  String get noInvoices => '还没有发票。';

  @override
  String invoiceStatus(String status) {
    return '状态：$status';
  }

  @override
  String get invoicePending => '等待付款';

  @override
  String get invoiceExpired => '发票已过期';

  @override
  String get ownerManualReview => '车主手册审核';

  @override
  String get verificationFailed => '验证失败';

  @override
  String get invoiceCountdownExpired => '发票已过期 - 有效付款仍可核对。';

  @override
  String waitingPosition(Object position) {
    return '付款完成 • 等待容量（位置 $position）';
  }

  @override
  String transactions(String hashes) {
    return '交易：$hashes';
  }

  @override
  String planDurationSummary(Object days, Object characters, Object minutes) {
    return '$days 天 • $characters 字符 • $minutes STT 分钟';
  }

  @override
  String get disconnectDeviceTitle => '断开此帐户与该设备的连接吗？';

  @override
  String get disconnectDeviceDescription =>
      '这将撤销 Crossgram 会话并从该设备中删除本地 Telegram 数据库、加密密钥、缓存和令牌。发票和付款历史记录保留在后端。';

  @override
  String get accountDisconnected => '帐户已断开连接。';

  @override
  String disconnectIncomplete(String code) {
    return '清理不完整 ($code)。不要假设该设备是干净的。';
  }

  @override
  String get disconnecting => '正在断开连接...';

  @override
  String get disconnectAndDeleteLocalData => '断开连接并删除本地数据';

  @override
  String get disconnectBackendFailed => 'Crossgram 无法确认已退出登录。请检查网络连接后重试。';

  @override
  String get disconnectTelegramCleanupFailed =>
      '无法从此设备删除部分 Telegram 数据。请在使用其他账号登录前重试。';

  @override
  String get disconnectSecretCleanupFailed => '无法从此设备删除部分账号数据。请重试。';

  @override
  String get disconnectGenericFailed => '退出登录未完成，请重试。';

  @override
  String get deleteMessagePrompt => '删除消息？';

  @override
  String get deleteMessageExplanation =>
      '选择是仅为该帐户删除该消息，还是为所有人（如果 Telegram 允许）删除该消息。';

  @override
  String get deleteForMe => '为我删除';

  @override
  String get deleteForEveryone => '为大家删除';

  @override
  String get forwardTo => '转发至';

  @override
  String get noForwardTargets => '没有其他聊天可用。';

  @override
  String get microphoneStartFailed => '无法启动麦克风。';

  @override
  String get recordingActiveNotice => '录音处于活动状态。音频在被处理之前一直保留在内存中。';

  @override
  String get voiceNoteRecordingNotice => '录音会保留在此设备上，直到你发送到 Telegram 或取消。';

  @override
  String get cancelRecording => '取消录音';

  @override
  String get finishRecording => '完成录音';

  @override
  String get translationPreview => '翻译预览';

  @override
  String get textToSend => '要发送的文本';

  @override
  String get send => '发送';

  @override
  String get operationFailed => '操作失败。请再试一次。';

  @override
  String get telegramActionNotAllowed => 'Telegram 不允许在此聊天中执行此操作。';

  @override
  String get cancelUnconfirmed => '无法确认取消。';

  @override
  String get messageStatusSending => '发送中';

  @override
  String get messageStatusSent => '已通过 Telegram 发送';

  @override
  String get messageStatusFailed => 'Telegram 无法发送此消息';

  @override
  String get messageStatusRead => '已在 Telegram 中读过';

  @override
  String get messageSent => '消息已发送。';

  @override
  String get messageNotSent => 'Telegram 确认消息未发送。';

  @override
  String get sendStatusUnknown => '发送状态未知。该消息不会自动再次发送。';

  @override
  String get translationSent => '翻译已发送。';

  @override
  String get doNotRetryUnknownSend => '发送状态未知。在协调之前请勿重试。';

  @override
  String get translationFailed => '翻译失败。';

  @override
  String get voiceSentAsText => '语音翻译以文本形式发送。';

  @override
  String get voiceSendNotRetried => '发送状态未知。语音翻译没有再次发送。';

  @override
  String get voiceSendFailed => '无法发送语音翻译。';

  @override
  String get telegramConnected => '已连接到 Telegram';

  @override
  String get telegramConnecting => '正在连接 Telegram…';

  @override
  String get telegramOffline => 'Telegram 离线';

  @override
  String get telegramDisconnected => 'Telegram 已断开连接';

  @override
  String get attachMedia => '附加媒体';

  @override
  String get downloadMedia => '下载媒体';

  @override
  String get openMedia => '打开媒体';

  @override
  String get downloadingMedia => '正在下载媒体…';

  @override
  String get selectMessage => '选择消息';

  @override
  String selectedMessagesCount(int count) {
    return '已选择 $count 条';
  }

  @override
  String get copySelectedMessages => '复制所选消息';

  @override
  String get cancelSelection => '取消选择';

  @override
  String get savedMessages => '收藏的消息';

  @override
  String get presenceOnline => '在线';

  @override
  String get activityTyping => '正在输入…';

  @override
  String get activityRecordingVoiceNote => '正在录制语音消息…';

  @override
  String get presenceOffline => '离线';

  @override
  String get presenceRecently => '最近上线';

  @override
  String get presenceLastWeek => '一周内上线';

  @override
  String get presenceLastMonth => '一个月内上线';

  @override
  String presenceLastSeenAt(String time) {
    return '最后上线时间：$time';
  }

  @override
  String groupMemberCount(int count) {
    return '$count 位成员';
  }

  @override
  String get selectCountry => '选择国家/地区';

  @override
  String get searchCountry => '搜索国家/地区';

  @override
  String get phoneNumberHint => '选择国家/地区代码并输入号码';

  @override
  String get phoneNumberHelp => '选择国家/地区，然后输入不含国家/地区代码的号码。也可以粘贴以 + 开头的完整号码。';

  @override
  String get qrScanInstruction => '请使用已登录设备上的 Telegram 扫描此二维码。';

  @override
  String get usePhoneNumber => '使用电话号码';

  @override
  String get invalidPhoneNumber => '请输入所选国家/地区的有效电话号码。';

  @override
  String get cancelQrLoginTitle => '取消二维码登录？';

  @override
  String get cancelQrLoginDescription =>
      '这会取消当前二维码登录。切换到手机号登录需要 Telegram 结束 TDLib 会话，这会清除此会话的本地 Telegram 数据。要继续吗？';

  @override
  String get chatListLoadFailed => '无法加载聊天列表。';

  @override
  String get telegramSessionRecoveryTitle => '重新连接 Telegram 账号';

  @override
  String get telegramSessionRecoveryMessage =>
      'Crossgram 无法打开此设备上的 Telegram 会话。云端聊天仍保存在你的 Telegram 账号中。你可以在此设置新会话；此设备上的聊天副本和临时文件将被删除。你的 Telegram 账号不会被删除。';

  @override
  String get telegramSessionRecoveryConfirmation =>
      'Crossgram 将删除此设备上保存的 Telegram 副本并准备新会话。你需要重新登录 Telegram。账号和云端聊天不会被删除。';

  @override
  String get telegramSessionRecoveryFailed =>
      'Crossgram 无法准备新会话。请关闭其他 Crossgram 窗口后重试。';

  @override
  String get reconnectTelegram => '重新连接 Telegram';

  @override
  String get runtimeCouldNotStart => '应用无法启动。请检查应用配置后重试。';

  @override
  String get archiveChat => '归档聊天';

  @override
  String get unarchiveChat => '取消归档';

  @override
  String get pinChat => '置顶聊天';

  @override
  String get unpinChat => '取消置顶';

  @override
  String get markChatUnread => '标记为未读';

  @override
  String get markChatRead => '标记为已读';

  @override
  String get chatActionFailed => '无法更新聊天，请重试。';

  @override
  String get muteChat => '静音聊天';

  @override
  String get unmuteChat => '取消静音';

  @override
  String get clearChatHistory => '清除聊天记录';

  @override
  String get clearChatHistoryExplanation => '此聊天记录将从你的 Telegram 账号中删除。此操作无法撤销。';

  @override
  String get uploadingMedia => '正在上传媒体';

  @override
  String get playAudio => '播放音频';

  @override
  String get pauseAudio => '暂停音频';

  @override
  String get mediaPlaybackUnavailable => '无法播放媒体';

  @override
  String get createChatFolder => '创建聊天文件夹';

  @override
  String get chatFolderName => '文件夹名称';

  @override
  String get deleteChatFolder => '删除聊天文件夹';

  @override
  String get deleteChatFolderExplanation => '此文件夹将被删除，帐户中的聊天会保留。';

  @override
  String get addToChatFolder => '添加到文件夹';

  @override
  String get removeFromChatFolder => '从文件夹移除';

  @override
  String get camera => '相机';

  @override
  String get cameraUnavailable => '此设备没有可用的相机。';

  @override
  String get cameraCaptureFailed => '媒体拍摄失败。请检查相机和麦克风权限。';

  @override
  String get capturePhoto => '拍照';

  @override
  String get recordVideoNote => '录制视频留言';

  @override
  String get stopRecording => '停止录制';

  @override
  String get recordingVideoNote => '正在录制';

  @override
  String sendingMediaQueueItem(int current, int total) {
    return '正在发送媒体 $current/$total';
  }

  @override
  String get mediaAlbumSent => '媒体相册已发送';

  @override
  String get searchChatsSection => '聊天';

  @override
  String get searchContactsSection => '联系人';

  @override
  String get searchMessagesSection => '消息';

  @override
  String get profileMedia => '媒体';

  @override
  String get aboutSection => 'About';

  @override
  String get developedBySanovabase => 'Developed by Sanovabase';
}

/// The translations for Chinese, as used in Hong Kong (`zh_HK`).
class AppLocalizationsZhHk extends AppLocalizationsZh {
  AppLocalizationsZhHk() : super('zh_HK');

  @override
  String get appTitle => 'Crossgram';

  @override
  String get settings => '設定';

  @override
  String get languageSection => '語言';

  @override
  String get appLanguage => '應用程式語言';

  @override
  String get chatListTitle => '對話';

  @override
  String get profileTitle => '個人資料';

  @override
  String get profileLoadFailed => '無法載入此 Telegram 個人資料。';

  @override
  String get usernameLabel => '使用者名稱';

  @override
  String get bioLabel => '簡介';

  @override
  String get descriptionLabel => '描述';

  @override
  String get loadingChats => '正在載入 Telegram 對話…';

  @override
  String get telegramNotConnected => 'Telegram 尚未連線';

  @override
  String get connectTelegram => '連接 Telegram';

  @override
  String get connectService => '連接 Sanovabase 服務';

  @override
  String get backendConnectDescription =>
      'Telegram 已在本機連線。請使用 Telegram 登入，將此裝置連結至 Sanovabase AI 與帳戶服務。聊天工作階段會保留在此裝置上。';

  @override
  String get backendAwaitingApproval => '請在 Telegram 中核准 Sanovabase 登入以完成設定。';

  @override
  String get invoiceHistory => '帳單及付款';

  @override
  String get unlinkAccount => '解除帳戶連線';

  @override
  String get offline => '離線 — 本機對話仍可使用。新訊息會等待重新連線。';

  @override
  String get noChats => '暫無對話';

  @override
  String get loadMoreChats => '載入更多對話';

  @override
  String get noMessages => '沒有本機訊息';

  @override
  String get noMessagesHint => '此對話的訊息會顯示在這裡。';

  @override
  String get loadingChatHistory => '正在載入對話記錄…';

  @override
  String get chatHistoryLoadFailed => '無法載入對話記錄。';

  @override
  String get loadOlderMessages => '載入較早的訊息';

  @override
  String get loadingOlderMessages => '正在載入較早的訊息…';

  @override
  String get chatHistoryLoadFailedRetry => '無法載入較早的訊息。請重試。';

  @override
  String get archivedChat => '已封存';

  @override
  String get archiveFolderTitle => '已封存的對話';

  @override
  String get searchChatsHint => '搜尋對話';

  @override
  String get searchFilter => '搜尋篩選';

  @override
  String get searchFilterAll => '全部';

  @override
  String get searchFilterPhotos => '相片';

  @override
  String get searchFilterVideos => '影片';

  @override
  String get searchFilterFiles => '檔案';

  @override
  String get searchFilterLinks => '連結';

  @override
  String get searchChatType => '對話類型';

  @override
  String get searchChatTypeAll => '所有對話類型';

  @override
  String get openChat => '開啟對話';

  @override
  String get mediaPhoto => '相片';

  @override
  String get unsupportedTelegramContent => '目前無法顯示這則 Telegram 訊息。';

  @override
  String get mediaVideo => '影片';

  @override
  String get mediaFile => '檔案';

  @override
  String get mediaAudio => '音訊';

  @override
  String get mediaVoiceMessage => '語音訊息';

  @override
  String get mediaAnimation => '動畫';

  @override
  String get aiInactive => 'AI 未啟用';

  @override
  String get freeTrialLabel => '免費試用';

  @override
  String get freeTrialAvailable => '可使用 7 天免費試用';

  @override
  String get freeTrialExpired => '免費試用已過期';

  @override
  String get freeTrialExhausted => '免費試用額度已用完';

  @override
  String freeTrialUsage(
    String characters,
    String seconds,
    String textRequests,
    String voiceRequests,
  ) {
    return '$characters 個字元 • $seconds 秒語音 • 今日：文字 $textRequests / 語音 $voiceRequests';
  }

  @override
  String get phoneConnectTitle => '連接你的 Telegram 帳戶';

  @override
  String get phoneNumber => '電話號碼';

  @override
  String get continueButton => '繼續';

  @override
  String get cancel => '取消';

  @override
  String get qrLogin => '使用另一部裝置上的 QR 碼';

  @override
  String get firstName => '名字';

  @override
  String get lastName => '姓氏';

  @override
  String get emailAddress => '電郵地址';

  @override
  String get emailCode => '電郵驗證碼';

  @override
  String get loginCode => 'Telegram 登入驗證碼';

  @override
  String get twoStepPassword => '兩步驗證密碼';

  @override
  String get registrationTitle => '完成註冊';

  @override
  String get verifyOtherDevice => '在另一部裝置確認';

  @override
  String get starting => '正在啟動…';

  @override
  String get awaitingCode => '請輸入 Telegram 傳送的驗證碼';

  @override
  String get loginGenericError => '發生錯誤，請再試一次。';

  @override
  String get savedLocally => '已儲存在此裝置。';

  @override
  String get translationSection => '翻譯';

  @override
  String get targetLanguageLabel => '預設目標語言';

  @override
  String get targetLanguageHint => '可為每個對話個別更改。';

  @override
  String get sendDirectly => '直接傳送譯文';

  @override
  String get sendDirectlyHint => '關閉時，譯文會先顯示供你檢查，再傳送。';

  @override
  String get autoIncoming => '自動翻譯收到的訊息';

  @override
  String get autoIncomingHint => '只適用於此對話的新訊息。';

  @override
  String get saveSettings => '儲存設定';

  @override
  String get settingsSaved => '設定已儲存在此裝置。';

  @override
  String get settingsSaveFailed => '無法儲存設定。';

  @override
  String get subscriptionSection => '訂閱';

  @override
  String get replyMessage => '回覆';

  @override
  String get translateMessage => '翻譯';

  @override
  String get copyMessage => '複製';

  @override
  String get editMessage => '編輯';

  @override
  String get forwardMessage => '轉發';

  @override
  String get deleteMessage => '刪除';

  @override
  String get pinMessage => '置頂訊息';

  @override
  String get unpinMessage => '取消置頂訊息';

  @override
  String get messageActions => '訊息操作';

  @override
  String get reactMessage => '回應';

  @override
  String get sendMessage => '傳送訊息';

  @override
  String get voiceTranslation => '語音翻譯';

  @override
  String get privateChatType => '私人聊天';

  @override
  String get basicGroupType => '團體';

  @override
  String get supergroupType => '超群';

  @override
  String get channelType => '頻道';

  @override
  String get buyPackage => '購買計劃';

  @override
  String get supportRefund => '支持和退款';

  @override
  String get refundPolicy => '退款請求是手動審核的，不會自動批准。';

  @override
  String get contactTelegram => '透過電報聯繫';

  @override
  String get contactEmail => '透過電子郵件聯繫';

  @override
  String get openAppFailed => '無法開啟請求的應用程式。';

  @override
  String get subscriptionNotLoaded => '訂閱未載入';

  @override
  String get backendSessionStatus => '後端會話處於活動狀態後會顯示狀態。';

  @override
  String get paymentWaitingCapacity => '付款完成·等待容量';

  @override
  String activePlan(String plan) {
    return '活動計畫：$plan';
  }

  @override
  String get noActiveEntitlement => '沒有活躍的訂閱。';

  @override
  String paymentQueuePosition(Object position) {
    return '支付佇列位置：$position';
  }

  @override
  String quotaTypesAvailable(Object count) {
    return '$count 可用配額類型';
  }

  @override
  String queuedPlans(Object count) {
    return '排隊計劃：$count';
  }

  @override
  String get refreshStatus => '刷新狀態';

  @override
  String get fieldRequired => '此欄位是必需的。';

  @override
  String get paymentOptionsUnavailable => '无法加载付款选项。稍後再試。';

  @override
  String get paymentRoutesUnavailable => '沒有經過驗證的資產和網路組合可用。';

  @override
  String get selectPlan => '選擇一個計劃';

  @override
  String get plan => '計劃';

  @override
  String get assetAndNetwork => '資產與網絡';

  @override
  String get network => '網路';

  @override
  String get asset => '資產';

  @override
  String get verifiedInvoiceOnly => '最終的加密金額、費用、目的地地址和匯率來自經過驗證的後端發票。';

  @override
  String get creatingInvoice => '建立發票...';

  @override
  String get createInvoice => '建立發票';

  @override
  String get invoiceReady => '發票已準備好';

  @override
  String get amountReceived => '收到金額';

  @override
  String get networkFee => '網路費';

  @override
  String get finalTransferAmount => '最終轉帳金額';

  @override
  String get destinationAddress => '目的地地址';

  @override
  String get tokenContract => '代幣合約/資產標識符';

  @override
  String get invoiceValid30Minutes => '發票有效期限為30分鐘';

  @override
  String remainingTime(String time) {
    return '剩餘時間：$time';
  }

  @override
  String get expiredInvoiceReconcile => '發票已過期 - 有效付款仍可核對。';

  @override
  String get sendOnlyListedNetwork =>
      '僅發送列出的網路上的列出的資產。該計劃在後端驗證最終的 COMPLETE 狀態後啟動。';

  @override
  String get retry => '重試';

  @override
  String get paymentRequestConflict => '發票請求有衝突。重試之前先刷新一下。';

  @override
  String get invoiceCreationFailed => '無法安全地建立發票。請再試一次。';

  @override
  String get noInvoices => '還沒有發票。';

  @override
  String invoiceStatus(String status) {
    return '狀態：$status';
  }

  @override
  String get invoicePending => '等待付款';

  @override
  String get invoiceExpired => '發票已過期';

  @override
  String get ownerManualReview => '車主手冊審核';

  @override
  String get verificationFailed => '驗證失敗';

  @override
  String get invoiceCountdownExpired => '發票已過期 - 有效付款仍可核對。';

  @override
  String waitingPosition(Object position) {
    return '付款完成 • 等待容量（位置 $position）';
  }

  @override
  String transactions(String hashes) {
    return '交易：$hashes';
  }

  @override
  String planDurationSummary(Object days, Object characters, Object minutes) {
    return '$days 天 • $characters 字元 • $minutes STT 分鐘';
  }

  @override
  String get disconnectDeviceTitle => '中斷此帳戶與該裝置的連線嗎？';

  @override
  String get disconnectDeviceDescription =>
      '這將撤銷 Crossgram 會話並從該裝置中刪除本機 Telegram 資料庫、加密金鑰、快取和令牌。發票和付款記錄保留在後端。';

  @override
  String get accountDisconnected => '帳戶已中斷連線。';

  @override
  String disconnectIncomplete(String code) {
    return '清理不完整 ($code)。不要假設該設備是乾淨的。';
  }

  @override
  String get disconnecting => '正在斷開連接...';

  @override
  String get disconnectAndDeleteLocalData => '斷開連接並刪除本地數據';

  @override
  String get disconnectBackendFailed => 'Crossgram 無法確認已登出。請檢查網絡連線後再試。';

  @override
  String get disconnectTelegramCleanupFailed =>
      '無法從此裝置移除部分 Telegram 資料。使用其他帳戶登入前請再試一次。';

  @override
  String get disconnectSecretCleanupFailed => '無法從此裝置移除部分帳戶資料。請再試一次。';

  @override
  String get disconnectGenericFailed => '登出未完成，請再試一次。';

  @override
  String get deleteMessagePrompt => '刪除訊息？';

  @override
  String get deleteMessageExplanation =>
      '選擇是僅為該帳戶刪除該訊息，還是為所有人（如果 Telegram 允許）刪除該訊息。';

  @override
  String get deleteForMe => '為我刪除';

  @override
  String get deleteForEveryone => '為大家刪除';

  @override
  String get forwardTo => '轉發至';

  @override
  String get noForwardTargets => '沒有其他聊天可用。';

  @override
  String get microphoneStartFailed => '無法啟動麥克風。';

  @override
  String get recordingActiveNotice => '錄音處於活動狀態。音訊在被處理之前一直保留在記憶體中。';

  @override
  String get voiceNoteRecordingNotice => '錄音會保留在此裝置上，直到你傳送至 Telegram 或取消。';

  @override
  String get cancelRecording => '取消錄音';

  @override
  String get finishRecording => '完成錄音';

  @override
  String get translationPreview => '翻譯預覽';

  @override
  String get textToSend => '要發送的文字';

  @override
  String get send => '傳送';

  @override
  String get operationFailed => '操作失敗。請再試一次。';

  @override
  String get telegramActionNotAllowed => 'Telegram 不允許在此對話中執行此操作。';

  @override
  String get cancelUnconfirmed => '無法確認取消。';

  @override
  String get messageStatusSending => '傳送中';

  @override
  String get messageStatusSent => '已透過 Telegram 傳送';

  @override
  String get messageStatusFailed => 'Telegram 無法傳送此訊息';

  @override
  String get messageStatusRead => '已在 Telegram 中讀取';

  @override
  String get messageSent => '訊息已發送。';

  @override
  String get messageNotSent => 'Telegram 確認訊息未發送。';

  @override
  String get sendStatusUnknown => '發送狀態未知。該訊息不會自動再次發送。';

  @override
  String get translationSent => '翻譯已發送。';

  @override
  String get doNotRetryUnknownSend => '發送狀態未知。在協調之前請勿重試。';

  @override
  String get translationFailed => '翻譯失敗。';

  @override
  String get voiceSentAsText => '語音翻譯以文字形式發送。';

  @override
  String get voiceSendNotRetried => '發送狀態未知。語音翻譯沒有再發送。';

  @override
  String get voiceSendFailed => '無法傳送語音翻譯。';

  @override
  String get telegramConnected => '已連接至 Telegram';

  @override
  String get telegramConnecting => '正在連接 Telegram…';

  @override
  String get telegramOffline => 'Telegram 離線';

  @override
  String get telegramDisconnected => 'Telegram 已中斷連線';

  @override
  String get attachMedia => '附加媒體';

  @override
  String get downloadMedia => '下載媒體';

  @override
  String get openMedia => '開啟媒體';

  @override
  String get downloadingMedia => '正在下載媒體…';

  @override
  String get selectMessage => '選取訊息';

  @override
  String selectedMessagesCount(int count) {
    return '已選取 $count 則';
  }

  @override
  String get copySelectedMessages => '複製已選訊息';

  @override
  String get cancelSelection => '取消選取';

  @override
  String get savedMessages => '已儲存的訊息';

  @override
  String get presenceOnline => '在線';

  @override
  String get activityTyping => '正在輸入…';

  @override
  String get activityRecordingVoiceNote => '正在錄製語音訊息…';

  @override
  String get presenceOffline => '離線';

  @override
  String get presenceRecently => '最近上線';

  @override
  String get presenceLastWeek => '一週內上線';

  @override
  String get presenceLastMonth => '一個月內上線';

  @override
  String presenceLastSeenAt(String time) {
    return '最後上線時間：$time';
  }

  @override
  String groupMemberCount(int count) {
    return '$count 位成員';
  }

  @override
  String get selectCountry => '選擇國家/地區';

  @override
  String get searchCountry => '搜尋國家/地區';

  @override
  String get phoneNumberHint => '選擇國家/地區代碼並輸入號碼';

  @override
  String get phoneNumberHelp => '選擇國家/地區，然後輸入不含國家/地區代碼的號碼。也可以貼上以 + 開頭的完整號碼。';

  @override
  String get qrScanInstruction => '請使用已登入裝置上的 Telegram 掃描此 QR 碼。';

  @override
  String get usePhoneNumber => '使用電話號碼';

  @override
  String get invalidPhoneNumber => '請輸入所選國家/地區的有效電話號碼。';

  @override
  String get cancelQrLoginTitle => '取消 QR 登入？';

  @override
  String get cancelQrLoginDescription =>
      '這會取消目前的 QR 登入。切換至電話號碼登入需要 Telegram 結束 TDLib 工作階段，並清除此工作階段的本機 Telegram 資料。要繼續嗎？';

  @override
  String get chatListLoadFailed => '無法載入聊天清單。';

  @override
  String get telegramSessionRecoveryTitle => '重新連接 Telegram 帳戶';

  @override
  String get telegramSessionRecoveryMessage =>
      'Crossgram 無法在此裝置開啟 Telegram 工作階段。雲端聊天仍會保留在你的 Telegram 帳戶。你可以在此設定新工作階段；此裝置上的聊天副本及暫存檔案會被移除。你的 Telegram 帳戶不會被刪除。';

  @override
  String get telegramSessionRecoveryConfirmation =>
      'Crossgram 會移除此裝置上儲存的 Telegram 副本，並準備新的工作階段。你需要重新登入 Telegram。帳戶及雲端聊天不會被刪除。';

  @override
  String get telegramSessionRecoveryFailed =>
      'Crossgram 無法準備新工作階段。請關閉其他 Crossgram 視窗後再試。';

  @override
  String get reconnectTelegram => '重新連接 Telegram';

  @override
  String get runtimeCouldNotStart => '應用程式無法啟動。請檢查應用程式設定後再試。';

  @override
  String get archiveChat => '封存對話';

  @override
  String get unarchiveChat => '取消封存';

  @override
  String get pinChat => '置頂對話';

  @override
  String get unpinChat => '取消置頂';

  @override
  String get markChatUnread => '標記為未讀';

  @override
  String get markChatRead => '標記為已讀';

  @override
  String get chatActionFailed => '無法更新對話，請再試一次。';

  @override
  String get muteChat => '靜音對話';

  @override
  String get unmuteChat => '取消靜音';

  @override
  String get clearChatHistory => '清除對話記錄';

  @override
  String get clearChatHistoryExplanation => '此對話記錄將從你的 Telegram 帳戶中刪除。此操作無法還原。';

  @override
  String get uploadingMedia => '正在上傳媒體';

  @override
  String get playAudio => '播放音訊';

  @override
  String get pauseAudio => '暫停音訊';

  @override
  String get mediaPlaybackUnavailable => '無法播放媒體';

  @override
  String get createChatFolder => '建立聊天資料夾';

  @override
  String get chatFolderName => '資料夾名稱';

  @override
  String get deleteChatFolder => '刪除聊天資料夾';

  @override
  String get deleteChatFolderExplanation => '此資料夾會被刪除，帳戶中的聊天會保留。';

  @override
  String get addToChatFolder => '加入資料夾';

  @override
  String get removeFromChatFolder => '從資料夾移除';

  @override
  String get camera => '相機';

  @override
  String get cameraUnavailable => '此裝置沒有可用的相機。';

  @override
  String get cameraCaptureFailed => '媒體拍攝失敗。請檢查相機和麥克風權限。';

  @override
  String get capturePhoto => '拍照';

  @override
  String get recordVideoNote => '錄製影片訊息';

  @override
  String get stopRecording => '停止錄製';

  @override
  String get recordingVideoNote => '正在錄製';

  @override
  String sendingMediaQueueItem(int current, int total) {
    return '正在傳送媒體 $current/$total';
  }

  @override
  String get mediaAlbumSent => '媒體相簿已傳送';

  @override
  String get searchChatsSection => '聊天';

  @override
  String get searchContactsSection => '聯絡人';

  @override
  String get searchMessagesSection => '訊息';

  @override
  String get profileMedia => '媒體';

  @override
  String get aboutSection => 'About';

  @override
  String get developedBySanovabase => 'Developed by Sanovabase';
}

/// The translations for Chinese, as used in Taiwan (`zh_TW`).
class AppLocalizationsZhTw extends AppLocalizationsZh {
  AppLocalizationsZhTw() : super('zh_TW');

  @override
  String get appTitle => 'Crossgram';

  @override
  String get settings => '設定';

  @override
  String get languageSection => '語言';

  @override
  String get appLanguage => '應用程式語言';

  @override
  String get chatListTitle => '聊天';

  @override
  String get profileTitle => '個人資料';

  @override
  String get profileLoadFailed => '無法載入此 Telegram 個人資料。';

  @override
  String get usernameLabel => '使用者名稱';

  @override
  String get bioLabel => '簡介';

  @override
  String get descriptionLabel => '描述';

  @override
  String get loadingChats => '正在載入 Telegram 聊天…';

  @override
  String get telegramNotConnected => 'Telegram 尚未連線';

  @override
  String get connectTelegram => '連結 Telegram';

  @override
  String get connectService => '連結 Sanovabase 服務';

  @override
  String get backendConnectDescription =>
      'Telegram 已在本機連線。請使用 Telegram 登入，將此裝置連結至 Sanovabase AI 與帳戶服務。聊天工作階段會保留在此裝置上。';

  @override
  String get backendAwaitingApproval => '請在 Telegram 中核准 Sanovabase 登入以完成設定。';

  @override
  String get invoiceHistory => '帳單與付款';

  @override
  String get unlinkAccount => '解除帳戶連結';

  @override
  String get offline => '離線 — 本機聊天仍可使用。新訊息會等待重新連線。';

  @override
  String get noChats => '目前沒有聊天';

  @override
  String get loadMoreChats => '載入更多聊天';

  @override
  String get noMessages => '沒有本機訊息';

  @override
  String get noMessagesHint => '此聊天的訊息會顯示在這裡。';

  @override
  String get loadingChatHistory => '正在載入聊天記錄…';

  @override
  String get chatHistoryLoadFailed => '無法載入聊天記錄。';

  @override
  String get loadOlderMessages => '載入較早的訊息';

  @override
  String get loadingOlderMessages => '正在載入較早的訊息…';

  @override
  String get chatHistoryLoadFailedRetry => '無法載入較早的訊息。請重試。';

  @override
  String get archivedChat => '已封存';

  @override
  String get archiveFolderTitle => '已封存的聊天';

  @override
  String get searchChatsHint => '搜尋聊天';

  @override
  String get searchFilter => '搜尋篩選';

  @override
  String get searchFilterAll => '全部';

  @override
  String get searchFilterPhotos => '照片';

  @override
  String get searchFilterVideos => '影片';

  @override
  String get searchFilterFiles => '檔案';

  @override
  String get searchFilterLinks => '連結';

  @override
  String get searchChatType => '聊天類型';

  @override
  String get searchChatTypeAll => '所有聊天類型';

  @override
  String get openChat => '開啟聊天';

  @override
  String get mediaPhoto => '照片';

  @override
  String get unsupportedTelegramContent => '目前無法顯示這則 Telegram 訊息。';

  @override
  String get mediaVideo => '影片';

  @override
  String get mediaFile => '檔案';

  @override
  String get mediaAudio => '音訊';

  @override
  String get mediaVoiceMessage => '語音訊息';

  @override
  String get mediaAnimation => '動畫';

  @override
  String get aiInactive => 'AI 未啟用';

  @override
  String get freeTrialLabel => '免費試用';

  @override
  String get freeTrialAvailable => '可使用 7 天免費試用';

  @override
  String get freeTrialExpired => '免費試用已過期';

  @override
  String get freeTrialExhausted => '免費試用額度已用完';

  @override
  String freeTrialUsage(
    String characters,
    String seconds,
    String textRequests,
    String voiceRequests,
  ) {
    return '$characters 個字元 • $seconds 秒語音 • 今日：文字 $textRequests / 語音 $voiceRequests';
  }

  @override
  String get phoneConnectTitle => '連結你的 Telegram 帳戶';

  @override
  String get phoneNumber => '電話號碼';

  @override
  String get continueButton => '繼續';

  @override
  String get cancel => '取消';

  @override
  String get qrLogin => '使用其他裝置上的 QR 碼';

  @override
  String get firstName => '名字';

  @override
  String get lastName => '姓氏';

  @override
  String get emailAddress => '電子郵件地址';

  @override
  String get emailCode => '電子郵件驗證碼';

  @override
  String get loginCode => 'Telegram 登入驗證碼';

  @override
  String get twoStepPassword => '兩步驟驗證密碼';

  @override
  String get registrationTitle => '完成註冊';

  @override
  String get verifyOtherDevice => '在其他裝置上確認';

  @override
  String get starting => '正在啟動…';

  @override
  String get awaitingCode => '請輸入 Telegram 傳送的驗證碼';

  @override
  String get loginGenericError => '發生錯誤，請再試一次。';

  @override
  String get savedLocally => '已儲存在此裝置。';

  @override
  String get translationSection => '翻譯';

  @override
  String get targetLanguageLabel => '預設目標語言';

  @override
  String get targetLanguageHint => '可針對每個聊天個別更改。';

  @override
  String get sendDirectly => '直接傳送譯文';

  @override
  String get sendDirectlyHint => '關閉時，譯文會先顯示供你檢查，再傳送。';

  @override
  String get autoIncoming => '自動翻譯收到的訊息';

  @override
  String get autoIncomingHint => '僅適用於此聊天的新訊息。';

  @override
  String get saveSettings => '儲存設定';

  @override
  String get settingsSaved => '設定已儲存在此裝置。';

  @override
  String get settingsSaveFailed => '無法儲存設定。';

  @override
  String get subscriptionSection => '訂閱';

  @override
  String get replyMessage => '回覆';

  @override
  String get translateMessage => '翻譯';

  @override
  String get copyMessage => '複製';

  @override
  String get editMessage => '編輯';

  @override
  String get forwardMessage => '轉傳';

  @override
  String get deleteMessage => '刪除';

  @override
  String get pinMessage => '置頂訊息';

  @override
  String get unpinMessage => '取消置頂訊息';

  @override
  String get messageActions => '訊息操作';

  @override
  String get reactMessage => '回應';

  @override
  String get sendMessage => '傳送訊息';

  @override
  String get voiceTranslation => '語音翻譯';

  @override
  String get privateChatType => '私人聊天';

  @override
  String get basicGroupType => '團體';

  @override
  String get supergroupType => '超群';

  @override
  String get channelType => '頻道';

  @override
  String get buyPackage => '購買計劃';

  @override
  String get supportRefund => '支持和退款';

  @override
  String get refundPolicy => '退款請求是手動審核的，不會自動批准。';

  @override
  String get contactTelegram => '透過電報聯繫';

  @override
  String get contactEmail => '透過電子郵件聯繫';

  @override
  String get openAppFailed => '無法開啟請求的應用程式。';

  @override
  String get subscriptionNotLoaded => '訂閱未載入';

  @override
  String get backendSessionStatus => '後端會話處於活動狀態後會顯示狀態。';

  @override
  String get paymentWaitingCapacity => '付款完成·等待容量';

  @override
  String activePlan(String plan) {
    return '活動計畫：$plan';
  }

  @override
  String get noActiveEntitlement => '沒有活躍的訂閱。';

  @override
  String paymentQueuePosition(Object position) {
    return '支付佇列位置：$position';
  }

  @override
  String quotaTypesAvailable(Object count) {
    return '$count 可用配額類型';
  }

  @override
  String queuedPlans(Object count) {
    return '排隊計劃：$count';
  }

  @override
  String get refreshStatus => '刷新狀態';

  @override
  String get fieldRequired => '此欄位是必需的。';

  @override
  String get paymentOptionsUnavailable => '無法載入付款選項。稍後再試。';

  @override
  String get paymentRoutesUnavailable => '沒有經過驗證的資產和網路組合可用。';

  @override
  String get selectPlan => '選擇一個計劃';

  @override
  String get plan => '計劃';

  @override
  String get assetAndNetwork => '資產與網絡';

  @override
  String get network => '網路';

  @override
  String get asset => '資產';

  @override
  String get verifiedInvoiceOnly => '最終的加密金額、費用、目的地地址和匯率來自經過驗證的後端發票。';

  @override
  String get creatingInvoice => '建立發票...';

  @override
  String get createInvoice => '建立發票';

  @override
  String get invoiceReady => '發票已準備好';

  @override
  String get amountReceived => '收到金額';

  @override
  String get networkFee => '網路費';

  @override
  String get finalTransferAmount => '最終轉帳金額';

  @override
  String get destinationAddress => '目的地地址';

  @override
  String get tokenContract => '代幣合約/資產標識符';

  @override
  String get invoiceValid30Minutes => '發票有效期限為30分鐘';

  @override
  String remainingTime(String time) {
    return '剩餘時間：$time';
  }

  @override
  String get expiredInvoiceReconcile => '發票已過期 - 有效付款仍可核對。';

  @override
  String get sendOnlyListedNetwork =>
      '僅發送列出的網路上的列出的資產。該計劃在後端驗證最終的 COMPLETE 狀態後啟動。';

  @override
  String get retry => '重試';

  @override
  String get paymentRequestConflict => '發票請求有衝突。重試之前先刷新一下。';

  @override
  String get invoiceCreationFailed => '無法安全地建立發票。請再試一次。';

  @override
  String get noInvoices => '還沒有發票。';

  @override
  String invoiceStatus(String status) {
    return '狀態：$status';
  }

  @override
  String get invoicePending => '等待付款';

  @override
  String get invoiceExpired => '發票已過期';

  @override
  String get ownerManualReview => '車主手冊審核';

  @override
  String get verificationFailed => '驗證失敗';

  @override
  String get invoiceCountdownExpired => '發票已過期 - 有效付款仍可核對。';

  @override
  String waitingPosition(Object position) {
    return '付款完成 • 等待容量（位置 $position）';
  }

  @override
  String transactions(String hashes) {
    return '交易：$hashes';
  }

  @override
  String planDurationSummary(Object days, Object characters, Object minutes) {
    return '$days 天 • $characters 字元 • $minutes STT 分鐘';
  }

  @override
  String get disconnectDeviceTitle => '中斷此帳戶與該裝置的連線嗎？';

  @override
  String get disconnectDeviceDescription =>
      '這將撤銷 Crossgram 會話並從該裝置中刪除本機 Telegram 資料庫、加密金鑰、快取和令牌。發票和付款記錄保留在後端。';

  @override
  String get accountDisconnected => '帳戶已中斷連線。';

  @override
  String disconnectIncomplete(String code) {
    return '清理不完整 ($code)。不要假設該設備是乾淨的。';
  }

  @override
  String get disconnecting => '正在斷開連接...';

  @override
  String get disconnectAndDeleteLocalData => '斷開連接並刪除本地數據';

  @override
  String get disconnectBackendFailed => 'Crossgram 無法確認已登出。請檢查網路連線後再試一次。';

  @override
  String get disconnectTelegramCleanupFailed =>
      '無法從此裝置移除部分 Telegram 資料。使用其他帳號登入前請再試一次。';

  @override
  String get disconnectSecretCleanupFailed => '無法從此裝置移除部分帳號資料。請再試一次。';

  @override
  String get disconnectGenericFailed => '登出尚未完成，請再試一次。';

  @override
  String get deleteMessagePrompt => '刪除訊息？';

  @override
  String get deleteMessageExplanation =>
      '選擇是僅為該帳戶刪除該訊息，還是為所有人（如果 Telegram 允許）刪除該訊息。';

  @override
  String get deleteForMe => '為我刪除';

  @override
  String get deleteForEveryone => '為大家刪除';

  @override
  String get forwardTo => '轉發至';

  @override
  String get noForwardTargets => '沒有其他聊天可用。';

  @override
  String get microphoneStartFailed => '無法啟動麥克風。';

  @override
  String get recordingActiveNotice => '錄音處於活動狀態。音訊在被處理之前一直保留在記憶體中。';

  @override
  String get voiceNoteRecordingNotice => '錄音會保留在此裝置上，直到你傳送至 Telegram 或取消。';

  @override
  String get cancelRecording => '取消錄音';

  @override
  String get finishRecording => '完成錄音';

  @override
  String get translationPreview => '翻譯預覽';

  @override
  String get textToSend => '要發送的文字';

  @override
  String get send => '傳送';

  @override
  String get operationFailed => '操作失敗。請再試一次。';

  @override
  String get telegramActionNotAllowed => 'Telegram 不允許在此聊天中執行此操作。';

  @override
  String get cancelUnconfirmed => '無法確認取消。';

  @override
  String get messageStatusSending => '傳送中';

  @override
  String get messageStatusSent => '已透過 Telegram 傳送';

  @override
  String get messageStatusFailed => 'Telegram 無法傳送此訊息';

  @override
  String get messageStatusRead => '已在 Telegram 中讀取';

  @override
  String get messageSent => '訊息已發送。';

  @override
  String get messageNotSent => 'Telegram 確認訊息未發送。';

  @override
  String get sendStatusUnknown => '發送狀態未知。該訊息不會自動再次發送。';

  @override
  String get translationSent => '翻譯已發送。';

  @override
  String get doNotRetryUnknownSend => '發送狀態未知。在協調之前請勿重試。';

  @override
  String get translationFailed => '翻譯失敗。';

  @override
  String get voiceSentAsText => '語音翻譯以文字形式發送。';

  @override
  String get voiceSendNotRetried => '發送狀態未知。語音翻譯沒有再發送。';

  @override
  String get voiceSendFailed => '無法傳送語音翻譯。';

  @override
  String get telegramConnected => '已連線至 Telegram';

  @override
  String get telegramConnecting => '正在連線 Telegram…';

  @override
  String get telegramOffline => 'Telegram 離線';

  @override
  String get telegramDisconnected => 'Telegram 已中斷連線';

  @override
  String get attachMedia => '附加媒體';

  @override
  String get downloadMedia => '下載媒體';

  @override
  String get openMedia => '開啟媒體';

  @override
  String get downloadingMedia => '正在下載媒體…';

  @override
  String get selectMessage => '選取訊息';

  @override
  String selectedMessagesCount(int count) {
    return '已選取 $count 則';
  }

  @override
  String get copySelectedMessages => '複製已選訊息';

  @override
  String get cancelSelection => '取消選取';

  @override
  String get savedMessages => '已儲存的訊息';

  @override
  String get presenceOnline => '線上';

  @override
  String get activityTyping => '正在輸入…';

  @override
  String get activityRecordingVoiceNote => '正在錄製語音訊息…';

  @override
  String get presenceOffline => '離線';

  @override
  String get presenceRecently => '最近上線';

  @override
  String get presenceLastWeek => '一週內上線';

  @override
  String get presenceLastMonth => '一個月內上線';

  @override
  String presenceLastSeenAt(String time) {
    return '最後上線時間：$time';
  }

  @override
  String groupMemberCount(int count) {
    return '$count 位成員';
  }

  @override
  String get selectCountry => '選擇國家/地區';

  @override
  String get searchCountry => '搜尋國家/地區';

  @override
  String get phoneNumberHint => '選擇國家/地區代碼並輸入號碼';

  @override
  String get phoneNumberHelp => '選擇國家/地區，然後輸入不含國家/地區代碼的號碼。也可以貼上以 + 開頭的完整號碼。';

  @override
  String get qrScanInstruction => '請使用已登入裝置上的 Telegram 掃描此 QR 碼。';

  @override
  String get usePhoneNumber => '使用電話號碼';

  @override
  String get invalidPhoneNumber => '請輸入所選國家/地區的有效電話號碼。';

  @override
  String get cancelQrLoginTitle => '取消 QR 登入？';

  @override
  String get cancelQrLoginDescription =>
      '這會取消目前的 QR 登入。切換至電話號碼登入需要 Telegram 結束 TDLib 工作階段，並清除此工作階段的本機 Telegram 資料。要繼續嗎？';

  @override
  String get chatListLoadFailed => '無法載入聊天清單。';

  @override
  String get telegramSessionRecoveryTitle => '重新連結 Telegram 帳號';

  @override
  String get telegramSessionRecoveryMessage =>
      'Crossgram 無法在此裝置開啟 Telegram 工作階段。雲端聊天仍會保留在你的 Telegram 帳號中。你可以在此設定新的工作階段；此裝置上的聊天副本和暫存檔案會被移除。你的 Telegram 帳號不會被刪除。';

  @override
  String get telegramSessionRecoveryConfirmation =>
      'Crossgram 會移除此裝置上儲存的 Telegram 副本，並準備新的工作階段。你需要重新登入 Telegram。帳號和雲端聊天不會被刪除。';

  @override
  String get telegramSessionRecoveryFailed =>
      'Crossgram 無法準備新的工作階段。請關閉其他 Crossgram 視窗後再試一次。';

  @override
  String get reconnectTelegram => '重新連接 Telegram';

  @override
  String get runtimeCouldNotStart => '應用程式無法啟動。請檢查應用程式設定後再試一次。';

  @override
  String get archiveChat => '封存聊天';

  @override
  String get unarchiveChat => '取消封存';

  @override
  String get pinChat => '釘選聊天';

  @override
  String get unpinChat => '取消釘選';

  @override
  String get markChatUnread => '標示為未讀';

  @override
  String get markChatRead => '標示為已讀';

  @override
  String get chatActionFailed => '無法更新聊天，請再試一次。';

  @override
  String get muteChat => '將聊天設為靜音';

  @override
  String get unmuteChat => '取消靜音';

  @override
  String get clearChatHistory => '清除聊天記錄';

  @override
  String get clearChatHistoryExplanation => '此聊天記錄將從你的 Telegram 帳戶中刪除。此操作無法復原。';

  @override
  String get uploadingMedia => '正在上傳媒體';

  @override
  String get playAudio => '播放音訊';

  @override
  String get pauseAudio => '暫停音訊';

  @override
  String get mediaPlaybackUnavailable => '無法播放媒體';

  @override
  String get createChatFolder => '建立聊天資料夾';

  @override
  String get chatFolderName => '資料夾名稱';

  @override
  String get deleteChatFolder => '刪除聊天資料夾';

  @override
  String get deleteChatFolderExplanation => '此資料夾會被刪除，帳戶中的聊天會保留。';

  @override
  String get addToChatFolder => '加入資料夾';

  @override
  String get removeFromChatFolder => '從資料夾移除';

  @override
  String get camera => '相機';

  @override
  String get cameraUnavailable => '此裝置沒有可用的相機。';

  @override
  String get cameraCaptureFailed => '媒體拍攝失敗。請檢查相機和麥克風權限。';

  @override
  String get capturePhoto => '拍照';

  @override
  String get recordVideoNote => '錄製影片訊息';

  @override
  String get stopRecording => '停止錄製';

  @override
  String get recordingVideoNote => '正在錄製';

  @override
  String sendingMediaQueueItem(int current, int total) {
    return '正在傳送媒體 $current/$total';
  }

  @override
  String get mediaAlbumSent => '媒體相簿已傳送';

  @override
  String get searchChatsSection => '聊天';

  @override
  String get searchContactsSection => '聯絡人';

  @override
  String get searchMessagesSection => '訊息';

  @override
  String get profileMedia => '媒體';

  @override
  String get aboutSection => 'About';

  @override
  String get developedBySanovabase => 'Developed by Sanovabase';
}
