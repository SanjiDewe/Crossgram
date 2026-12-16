// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get appTitle => 'Crossgram';

  @override
  String get settings => '설정';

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
  String get languageSection => '언어';

  @override
  String get appLanguage => '앱 언어';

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
  String get chatListTitle => '채팅';

  @override
  String get profileTitle => '프로필';

  @override
  String get profileLoadFailed => '이 Telegram 프로필을 불러올 수 없습니다.';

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
  String get usernameLabel => '사용자 이름';

  @override
  String get bioLabel => '소개';

  @override
  String get descriptionLabel => '설명';

  @override
  String get loadingChats => 'Telegram 채팅을 불러오는 중…';

  @override
  String get telegramNotConnected => 'Telegram이 연결되지 않았습니다';

  @override
  String get connectTelegram => 'Telegram 연결';

  @override
  String get connectService => 'Sanovabase 서비스 연결';

  @override
  String get backendConnectDescription =>
      'Telegram이 이 기기에 로컬로 연결되었습니다. Telegram으로 로그인하여 이 기기를 Sanovabase AI 및 계정 서비스에 연결하세요. 채팅 세션은 이 기기에 유지됩니다.';

  @override
  String get backendAwaitingApproval =>
      '설정을 마치려면 Telegram에서 Sanovabase 로그인을 승인하세요.';

  @override
  String get invoiceHistory => '청구서 및 결제';

  @override
  String get unlinkAccount => '계정 연결 해제';

  @override
  String get offline => '오프라인 — 로컬 채팅은 계속 볼 수 있습니다. 새 메시지는 연결될 때까지 대기합니다.';

  @override
  String get noChats => '채팅이 없습니다';

  @override
  String get loadMoreChats => '채팅 더 불러오기';

  @override
  String get noMessages => '로컬 메시지가 없습니다';

  @override
  String get noMessagesHint => '이 채팅의 메시지가 여기에 표시됩니다.';

  @override
  String get loadingChatHistory => '채팅 기록을 불러오는 중…';

  @override
  String get chatHistoryLoadFailed => '채팅 기록을 불러오지 못했습니다.';

  @override
  String get loadOlderMessages => '이전 메시지 불러오기';

  @override
  String get loadingOlderMessages => '이전 메시지를 불러오는 중…';

  @override
  String get chatHistoryLoadFailedRetry => '이전 메시지를 불러오지 못했습니다. 다시 시도하세요.';

  @override
  String get archivedChat => '보관됨';

  @override
  String get archiveFolderTitle => '보관된 채팅';

  @override
  String get searchChatsHint => '채팅 검색';

  @override
  String get searchFilter => '검색 필터';

  @override
  String get searchFilterAll => '전체';

  @override
  String get searchFilterPhotos => '사진';

  @override
  String get searchFilterVideos => '동영상';

  @override
  String get searchFilterFiles => '파일';

  @override
  String get searchFilterLinks => '링크';

  @override
  String get searchChatType => '채팅 유형';

  @override
  String get searchChatTypeAll => '모든 채팅 유형';

  @override
  String get openChat => '채팅 열기';

  @override
  String get mediaPhoto => '사진';

  @override
  String get unsupportedTelegramContent => '이 Telegram 메시지는 아직 표시할 수 없습니다.';

  @override
  String get mediaVideo => '동영상';

  @override
  String get mediaFile => '파일';

  @override
  String get mediaAudio => '오디오';

  @override
  String get mediaVoiceMessage => '음성 메시지';

  @override
  String get mediaAnimation => '애니메이션';

  @override
  String get aiInactive => 'AI 비활성';

  @override
  String get freeTrialLabel => '무료 체험';

  @override
  String get freeTrialAvailable => '7일 무료 체험 사용 가능';

  @override
  String get freeTrialExpired => '무료 체험 기간 만료';

  @override
  String get freeTrialExhausted => '무료 체험 한도 소진';

  @override
  String freeTrialUsage(
    String characters,
    String seconds,
    String textRequests,
    String voiceRequests,
  ) {
    return '$characters자 • 음성 $seconds초 • 오늘: 텍스트 $textRequests / 음성 $voiceRequests';
  }

  @override
  String get phoneConnectTitle => 'Telegram 계정 연결';

  @override
  String get phoneNumber => '전화번호';

  @override
  String get continueButton => '계속';

  @override
  String get cancel => '취소';

  @override
  String get qrLogin => '다른 기기의 QR 코드 사용';

  @override
  String get firstName => '이름';

  @override
  String get lastName => '성';

  @override
  String get emailAddress => '이메일 주소';

  @override
  String get emailCode => '이메일 코드';

  @override
  String get loginCode => 'Telegram 로그인 코드';

  @override
  String get twoStepPassword => '2단계 인증 비밀번호';

  @override
  String get registrationTitle => '가입 완료';

  @override
  String get verifyOtherDevice => '다른 기기에서 확인';

  @override
  String get starting => '시작 중…';

  @override
  String get awaitingCode => 'Telegram에서 보낸 코드를 입력하세요';

  @override
  String get loginGenericError => '오류가 발생했습니다. 다시 시도하세요.';

  @override
  String get savedLocally => '이 기기에 저장되었습니다.';

  @override
  String get translationSection => '번역';

  @override
  String get mediaSection => 'Media';

  @override
  String get targetLanguageLabel => '기본 번역 대상 언어';

  @override
  String get targetLanguageHint => '채팅별로 변경할 수 있습니다.';

  @override
  String get sendDirectly => '번역 바로 보내기';

  @override
  String get sendDirectlyHint => '끄면 번역을 검토한 후 보낼 수 있습니다.';

  @override
  String get autoIncoming => '받은 메시지 자동 번역';

  @override
  String get autoIncomingHint => '이 채팅의 새 메시지에만 적용됩니다.';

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
  String get saveSettings => '설정 저장';

  @override
  String get settingsSaved => '이 기기에 설정을 저장했습니다.';

  @override
  String get settingsSaveFailed => '설정을 저장하지 못했습니다.';

  @override
  String get subscriptionSection => '구독';

  @override
  String get replyMessage => '답장';

  @override
  String get translateMessage => '번역';

  @override
  String get copyMessage => '복사';

  @override
  String get editMessage => '수정';

  @override
  String get forwardMessage => '전달';

  @override
  String get deleteMessage => '삭제';

  @override
  String get pinMessage => '메시지 고정';

  @override
  String get unpinMessage => '메시지 고정 해제';

  @override
  String get messageActions => '메시지 작업';

  @override
  String get reactMessage => '반응';

  @override
  String get sendMessage => '메시지 보내기';

  @override
  String get sendMessagesDisabledByAdmins =>
      'Sending messages is disabled by the group administrators.';

  @override
  String get voiceTranslation => '음성 번역';

  @override
  String get privateChatType => '비공개 채팅';

  @override
  String get basicGroupType => '그룹';

  @override
  String get supergroupType => '슈퍼그룹';

  @override
  String get channelType => '채널';

  @override
  String get buyPackage => '플랜 구매';

  @override
  String get supportRefund => '지원 및 환불';

  @override
  String get refundPolicy => '환불 요청은 수동으로 검토되며 자동으로 승인되지 않습니다.';

  @override
  String get contactTelegram => '텔레그램으로 연락하기';

  @override
  String get contactEmail => '이메일로 연락하기';

  @override
  String get openAppFailed => '요청한 앱을 열 수 없습니다.';

  @override
  String get subscriptionNotLoaded => '구독이 로드되지 않았습니다.';

  @override
  String get backendSessionStatus => '백엔드 세션이 활성화된 후에 상태가 나타납니다.';

  @override
  String get paymentWaitingCapacity => '결제 완료 • 용량 대기 중';

  @override
  String activePlan(String plan) {
    return '활성 계획: $plan';
  }

  @override
  String get noActiveEntitlement => '활성 구독이 없습니다.';

  @override
  String paymentQueuePosition(Object position) {
    return '결제 대기열 위치: $position';
  }

  @override
  String quotaTypesAvailable(Object count) {
    return '사용 가능한 $count 할당량 유형';
  }

  @override
  String queuedPlans(Object count) {
    return '대기 중인 계획: $count';
  }

  @override
  String get refreshStatus => '새로고침 상태';

  @override
  String get fieldRequired => '이 필드는 필수입니다.';

  @override
  String get paymentOptionsUnavailable => '결제 옵션을 로드할 수 없습니다. 나중에 다시 시도하세요.';

  @override
  String get paymentRoutesUnavailable => '확인된 자산 및 네트워크 조합을 사용할 수 없습니다.';

  @override
  String get selectPlan => '요금제 선택';

  @override
  String get plan => '계획';

  @override
  String get assetAndNetwork => '자산 및 네트워크';

  @override
  String get network => '회로망';

  @override
  String get asset => '유산';

  @override
  String get verifiedInvoiceOnly =>
      '최종 암호화폐 금액, 수수료, 대상 주소 및 환율은 검증된 백엔드 송장에서 나옵니다.';

  @override
  String get creatingInvoice => '인보이스 생성 중…';

  @override
  String get createInvoice => '송장 생성';

  @override
  String get invoiceReady => '송장 준비됨';

  @override
  String get amountReceived => '받은 금액';

  @override
  String get networkFee => '네트워크 수수료';

  @override
  String get finalTransferAmount => '최종 이체금액';

  @override
  String get destinationAddress => '목적지 주소';

  @override
  String get tokenContract => '토큰 계약/자산 식별자';

  @override
  String get invoiceValid30Minutes => '송장은 30분 동안 유효합니다.';

  @override
  String remainingTime(String time) {
    return '남은 시간: $time';
  }

  @override
  String get expiredInvoiceReconcile => '송장이 만료되었습니다. 유효한 결제가 아직 조정되어 있습니다.';

  @override
  String get sendOnlyListedNetwork =>
      '나열된 네트워크에 나열된 자산만 보냅니다. 백엔드가 최종 COMPLETE 상태를 확인한 후에 계획이 활성화됩니다.';

  @override
  String get retry => '다시 해 보다';

  @override
  String get paymentRequestConflict => '송장 요청이 충돌했습니다. 다시 시도하기 전에 새로고침하세요.';

  @override
  String get invoiceCreationFailed => '송장을 안전하게 생성할 수 없습니다. 다시 시도해 주세요.';

  @override
  String get noInvoices => '아직 인보이스가 없습니다.';

  @override
  String invoiceStatus(String status) {
    return '상태: $status';
  }

  @override
  String get invoicePending => '결제 대기 중';

  @override
  String get invoiceExpired => '송장이 만료되었습니다.';

  @override
  String get ownerManualReview => '소유자 매뉴얼 검토';

  @override
  String get verificationFailed => '확인 실패';

  @override
  String get invoiceCountdownExpired => '송장이 만료되었습니다. 유효한 결제가 아직 조정되어 있습니다.';

  @override
  String waitingPosition(Object position) {
    return '결제 완료 • 용량 대기 중(위치 $position)';
  }

  @override
  String transactions(String hashes) {
    return '거래: $hashes';
  }

  @override
  String planDurationSummary(Object days, Object characters, Object minutes) {
    return '$days일 • $characters자 • $minutes STT 분';
  }

  @override
  String get disconnectDeviceTitle => '이 기기에서 이 계정을 연결 해제하시겠습니까?';

  @override
  String get disconnectDeviceDescription =>
      '이렇게 하면 Crossgram 세션이 취소되고 이 장치에서 로컬 텔레그램 데이터베이스, 암호화 키, 캐시 및 토큰이 삭제됩니다. 송장 및 지불 내역은 백엔드에 남아 있습니다.';

  @override
  String get accountDisconnected => '계정이 연결 해제되었습니다.';

  @override
  String disconnectIncomplete(String code) {
    return '정리가 완료되지 않았습니다($code). 이 장치가 깨끗하다고 ​​가정하지 마십시오.';
  }

  @override
  String get disconnecting => '연결 해제 중…';

  @override
  String get disconnectAndDeleteLocalData => '로컬 데이터 연결 끊기 및 삭제';

  @override
  String get disconnectBackendFailed =>
      'Crossgram에서 로그아웃을 확인하지 못했습니다. 인터넷 연결을 확인하고 다시 시도하세요.';

  @override
  String get disconnectTelegramCleanupFailed =>
      '이 기기에서 일부 Telegram 데이터를 삭제하지 못했습니다. 다른 계정으로 로그인하기 전에 다시 시도하세요.';

  @override
  String get disconnectSecretCleanupFailed =>
      '이 기기에서 일부 계정 데이터를 삭제하지 못했습니다. 다시 시도하세요.';

  @override
  String get disconnectGenericFailed => '로그아웃을 완료하지 못했습니다. 다시 시도하세요.';

  @override
  String get deleteMessagePrompt => '메시지를 삭제하시겠습니까?';

  @override
  String get deleteMessageExplanation =>
      '이 메시지를 해당 계정에서만 삭제할지 아니면 텔레그램에서 허용하는 경우 모든 사람에게 삭제할지 선택하세요.';

  @override
  String get deleteForMe => '나를 위해 삭제';

  @override
  String get deleteForEveryone => '모든 사람에 대해 삭제';

  @override
  String get forwardTo => '다음으로 전달';

  @override
  String get noForwardTargets => '다른 채팅은 사용할 수 없습니다.';

  @override
  String get microphoneStartFailed => '마이크를 시작할 수 없습니다.';

  @override
  String get recordingActiveNotice => '녹음이 활성화되었습니다. 오디오는 처리될 때까지 메모리에 유지됩니다.';

  @override
  String get voiceNoteRecordingNotice =>
      '녹음은 Telegram으로 보내거나 취소할 때까지 이 기기에 저장됩니다.';

  @override
  String get cancelRecording => '녹음 취소';

  @override
  String get finishRecording => '녹음 종료';

  @override
  String get translationPreview => '번역 미리보기';

  @override
  String get textToSend => '보낼 문자';

  @override
  String get send => '보내다';

  @override
  String get operationFailed => '작업이 실패했습니다. 다시 시도해 주세요.';

  @override
  String get telegramActionNotAllowed => 'Telegram에서 이 채팅의 해당 작업을 허용하지 않습니다.';

  @override
  String get cancelUnconfirmed => '취소를 확인할 수 없습니다.';

  @override
  String get messageStatusSending => '전송 중';

  @override
  String get messageStatusSent => 'Telegram에서 전송됨';

  @override
  String get messageStatusFailed => 'Telegram에서 이 메시지를 보내지 못했습니다';

  @override
  String get messageStatusRead => 'Telegram에서 읽음';

  @override
  String get messageSent => '메시지가 전송되었습니다.';

  @override
  String get messageNotSent => '텔레그램에서는 메시지가 전송되지 않았음을 확인했습니다.';

  @override
  String get sendStatusUnknown => '전송 상태를 알 수 없습니다. 메시지가 자동으로 다시 전송되지 않았습니다.';

  @override
  String get translationSent => '번역이 전송되었습니다.';

  @override
  String get doNotRetryUnknownSend => '전송 상태를 알 수 없습니다. 조정될 때까지 다시 시도하지 마세요.';

  @override
  String get translationFailed => '번역에 실패했습니다.';

  @override
  String get voiceSentAsText => '음성 번역이 텍스트로 전송됩니다.';

  @override
  String get voiceSendNotRetried => '전송 상태를 알 수 없습니다. 음성 번역이 다시 전송되지 않았습니다.';

  @override
  String get voiceSendFailed => '음성 번역을 보낼 수 없습니다.';

  @override
  String get telegramConnected => 'Telegram에 연결됨';

  @override
  String get telegramConnecting => 'Telegram에 연결 중…';

  @override
  String get telegramOffline => 'Telegram 오프라인';

  @override
  String get telegramDisconnected => 'Telegram 연결이 끊겼습니다';

  @override
  String get attachMedia => '미디어 첨부';

  @override
  String get downloadMedia => '미디어 다운로드';

  @override
  String get openMedia => '미디어 열기';

  @override
  String get downloadingMedia => '미디어 다운로드 중…';

  @override
  String get selectMessage => '메시지 선택';

  @override
  String selectedMessagesCount(int count) {
    return '$count개 선택됨';
  }

  @override
  String get copySelectedMessages => '선택한 메시지 복사';

  @override
  String get deleteSelectedMessages => 'Delete selected messages';

  @override
  String get deleteSelectedMessagesPrompt => 'Delete selected messages?';

  @override
  String get cancelSelection => '선택 취소';

  @override
  String get savedMessages => '저장된 메시지';

  @override
  String get presenceOnline => '온라인';

  @override
  String get activityTyping => '입력 중…';

  @override
  String get activityRecordingVoiceNote => '음성 메시지 녹음 중…';

  @override
  String get presenceOffline => '오프라인';

  @override
  String get presenceRecently => '최근 접속';

  @override
  String get presenceLastWeek => '지난 1주 이내 접속';

  @override
  String get presenceLastMonth => '지난 1개월 이내 접속';

  @override
  String presenceLastSeenAt(String time) {
    return '마지막 접속 $time';
  }

  @override
  String groupMemberCount(int count) {
    return '멤버 $count명';
  }

  @override
  String get selectCountry => '국가 선택';

  @override
  String get searchCountry => '국가 검색';

  @override
  String get phoneNumberHint => '국가 코드를 선택하고 전화번호를 입력하세요';

  @override
  String get phoneNumberHelp =>
      '국가를 선택한 다음 국가 코드를 제외한 전화번호를 입력하세요. +로 시작하는 전체 번호를 붙여넣을 수도 있습니다.';

  @override
  String get qrScanInstruction => '이미 로그인된 기기의 Telegram으로 이 QR 코드를 스캔하세요.';

  @override
  String get usePhoneNumber => '전화번호 사용';

  @override
  String get invalidPhoneNumber => '선택한 국가의 올바른 전화번호를 입력하세요.';

  @override
  String get cancelQrLoginTitle => 'QR 로그인을 취소할까요?';

  @override
  String get cancelQrLoginDescription =>
      '현재 QR 로그인이 취소됩니다. 전화번호 로그인으로 전환하려면 TDLib 세션을 종료해야 하며, 이 세션의 로컬 Telegram 데이터가 삭제됩니다. 계속할까요?';

  @override
  String get chatListLoadFailed => '채팅 목록을 불러오지 못했습니다.';

  @override
  String get telegramSessionRecoveryTitle => 'Telegram 계정 다시 연결';

  @override
  String get telegramSessionRecoveryMessage =>
      '이 기기에서 Telegram 세션을 열 수 없습니다. 클라우드 채팅은 Telegram 계정에 계속 저장됩니다. 여기서 새 세션을 설정할 수 있으며, 이 기기의 채팅 사본과 임시 파일은 삭제됩니다. Telegram 계정은 삭제되지 않습니다.';

  @override
  String get telegramSessionRecoveryConfirmation =>
      '이 기기에 저장된 Telegram 사본을 삭제하고 새 세션을 준비합니다. Telegram에 다시 로그인해야 합니다. 계정과 클라우드 채팅은 삭제되지 않습니다.';

  @override
  String get telegramSessionRecoveryFailed =>
      '새 세션을 준비하지 못했습니다. 다른 Crossgram 창을 닫고 다시 시도하세요.';

  @override
  String get reconnectTelegram => 'Telegram 다시 연결';

  @override
  String get runtimeCouldNotStart => '앱을 시작하지 못했습니다. 앱 설정을 확인하고 다시 시도하세요.';

  @override
  String get archiveChat => '채팅 보관';

  @override
  String get unarchiveChat => '채팅 보관 해제';

  @override
  String get pinChat => '채팅 고정';

  @override
  String get unpinChat => '채팅 고정 해제';

  @override
  String get markChatUnread => '읽지 않음으로 표시';

  @override
  String get markChatRead => '읽음으로 표시';

  @override
  String get chatActionFailed => '채팅을 업데이트하지 못했습니다. 다시 시도하세요.';

  @override
  String get muteChat => '채팅 알림 끄기';

  @override
  String get unmuteChat => '채팅 알림 켜기';

  @override
  String get clearChatHistory => '채팅 기록 삭제';

  @override
  String get clearChatHistoryExplanation =>
      '이 채팅 기록이 Telegram 계정에서 삭제됩니다. 이 작업은 되돌릴 수 없습니다.';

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
  String get uploadingMedia => '미디어 업로드 중';

  @override
  String get playAudio => '오디오 재생';

  @override
  String get pauseAudio => '오디오 일시 정지';

  @override
  String get mediaPlaybackUnavailable => '미디어를 재생할 수 없습니다';

  @override
  String get createChatFolder => '채팅 폴더 만들기';

  @override
  String get chatFolderName => '폴더 이름';

  @override
  String get deleteChatFolder => '채팅 폴더 삭제';

  @override
  String get deleteChatFolderExplanation => '이 폴더를 삭제합니다. 계정의 채팅은 유지됩니다.';

  @override
  String get addToChatFolder => '폴더에 추가';

  @override
  String get removeFromChatFolder => '폴더에서 제거';

  @override
  String get camera => '카메라';

  @override
  String get cameraUnavailable => '이 기기에서 카메라를 사용할 수 없습니다.';

  @override
  String get cameraCaptureFailed => '미디어를 촬영하지 못했습니다. 카메라와 마이크 권한을 확인하세요.';

  @override
  String get capturePhoto => '사진 촬영';

  @override
  String get recordVideoNote => '동영상 노트 녹화';

  @override
  String get stopRecording => '녹화 중지';

  @override
  String get recordingVideoNote => '녹화 중';

  @override
  String sendingMediaQueueItem(int current, int total) {
    return '미디어 전송 중 $current/$total';
  }

  @override
  String get mediaAlbumSent => '미디어 앨범을 보냈습니다';

  @override
  String get searchChatsSection => '채팅';

  @override
  String get searchContactsSection => '연락처';

  @override
  String get searchMessagesSection => '메시지';

  @override
  String get profileMedia => '미디어';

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
