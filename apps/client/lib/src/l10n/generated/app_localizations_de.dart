// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Crossgram';

  @override
  String get settings => 'Einstellungen';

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
  String get languageSection => 'Sprache';

  @override
  String get appLanguage => 'App-Sprache';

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
  String get profileTitle => 'Profil';

  @override
  String get profileLoadFailed =>
      'Dieses Telegram-Profil konnte nicht geladen werden.';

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
  String get usernameLabel => 'Benutzername';

  @override
  String get bioLabel => 'Biografie';

  @override
  String get descriptionLabel => 'Beschreibung';

  @override
  String get loadingChats => 'Telegram-Chats werden geladen…';

  @override
  String get telegramNotConnected => 'Telegram ist nicht verbunden';

  @override
  String get connectTelegram => 'Telegram verbinden';

  @override
  String get connectService => 'Sanovabase-Dienste verbinden';

  @override
  String get backendConnectDescription =>
      'Telegram ist lokal verbunden. Melde dich mit Telegram an, um dieses Gerät mit den KI- und Kontodiensten von Sanovabase zu verknüpfen. Deine Chatsitzung bleibt auf diesem Gerät.';

  @override
  String get backendAwaitingApproval =>
      'Bestätige die Sanovabase-Anmeldung in Telegram, um die Einrichtung abzuschließen.';

  @override
  String get invoiceHistory => 'Rechnungen und Zahlungen';

  @override
  String get unlinkAccount => 'Konto trennen';

  @override
  String get offline =>
      'Offline — lokale Chats bleiben verfügbar. Neue Nachrichten warten auf die Verbindung.';

  @override
  String get noChats => 'Noch keine Chats';

  @override
  String get loadMoreChats => 'Weitere Chats laden';

  @override
  String get noMessages => 'Keine lokalen Nachrichten';

  @override
  String get noMessagesHint => 'Nachrichten aus diesem Chat erscheinen hier.';

  @override
  String get loadingChatHistory => 'Chatverlauf wird geladen…';

  @override
  String get chatHistoryLoadFailed =>
      'Chatverlauf konnte nicht geladen werden.';

  @override
  String get loadOlderMessages => 'Ältere Nachrichten laden';

  @override
  String get loadingOlderMessages => 'Ältere Nachrichten werden geladen…';

  @override
  String get chatHistoryLoadFailedRetry =>
      'Ältere Nachrichten konnten nicht geladen werden. Erneut versuchen.';

  @override
  String get archivedChat => 'Archiviert';

  @override
  String get archiveFolderTitle => 'Archivierte Chats';

  @override
  String get searchChatsHint => 'Chats durchsuchen';

  @override
  String get searchFilter => 'Suchfilter';

  @override
  String get searchFilterAll => 'Alle';

  @override
  String get searchFilterPhotos => 'Fotos';

  @override
  String get searchFilterVideos => 'Videos';

  @override
  String get searchFilterFiles => 'Dateien';

  @override
  String get searchFilterLinks => 'Links';

  @override
  String get searchChatType => 'Chattyp';

  @override
  String get searchChatTypeAll => 'Alle Chattypen';

  @override
  String get openChat => 'Chat öffnen';

  @override
  String get mediaPhoto => 'Foto';

  @override
  String get unsupportedTelegramContent =>
      'Diese Telegram-Nachricht kann noch nicht angezeigt werden.';

  @override
  String get mediaVideo => 'Video';

  @override
  String get mediaFile => 'Datei';

  @override
  String get mediaAudio => 'Audio';

  @override
  String get mediaVoiceMessage => 'Sprachnachricht';

  @override
  String get mediaAnimation => 'Animation';

  @override
  String get aiInactive => 'KI inaktiv';

  @override
  String get freeTrialLabel => 'Kostenlose Testphase';

  @override
  String get freeTrialAvailable => '7-tägige kostenlose Testphase verfügbar';

  @override
  String get freeTrialExpired => 'Testphase abgelaufen';

  @override
  String get freeTrialExhausted => 'Testkontingent ausgeschöpft';

  @override
  String freeTrialUsage(
    String characters,
    String seconds,
    String textRequests,
    String voiceRequests,
  ) {
    return '$characters Zeichen • $seconds Sprachsekunden • heute: $textRequests Text / $voiceRequests Sprache';
  }

  @override
  String get phoneConnectTitle => 'Telegram-Konto verbinden';

  @override
  String get phoneNumber => 'Telefonnummer';

  @override
  String get continueButton => 'Weiter';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get qrLogin => 'QR-Code eines anderen Geräts verwenden';

  @override
  String get firstName => 'Vorname';

  @override
  String get lastName => 'Nachname';

  @override
  String get emailAddress => 'E-Mail-Adresse';

  @override
  String get emailCode => 'E-Mail-Code';

  @override
  String get loginCode => 'Telegram-Anmeldecode';

  @override
  String get twoStepPassword => 'Passwort für die Zwei-Schritt-Verifizierung';

  @override
  String get registrationTitle => 'Registrierung abschließen';

  @override
  String get verifyOtherDevice => 'Auf anderem Gerät bestätigen';

  @override
  String get starting => 'Wird gestartet…';

  @override
  String get awaitingCode => 'Gib den von Telegram gesendeten Code ein';

  @override
  String get loginGenericError =>
      'Ein Fehler ist aufgetreten. Bitte versuche es erneut.';

  @override
  String get savedLocally => 'Auf diesem Gerät gespeichert.';

  @override
  String get translationSection => 'Übersetzung';

  @override
  String get mediaSection => 'Media';

  @override
  String get targetLanguageLabel => 'Standardsprache für Übersetzungen';

  @override
  String get targetLanguageHint => 'Kann für jeden Chat geändert werden.';

  @override
  String get sendDirectly => 'Übersetzungen direkt senden';

  @override
  String get sendDirectlyHint =>
      'Wenn deaktiviert, werden Übersetzungen vor dem Senden zur Prüfung angezeigt.';

  @override
  String get autoIncoming => 'Eingehende Nachrichten automatisch übersetzen';

  @override
  String get autoIncomingHint =>
      'Gilt nur für neue Nachrichten in diesem Chat.';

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
  String get saveSettings => 'Einstellungen speichern';

  @override
  String get settingsSaved => 'Einstellungen auf diesem Gerät gespeichert.';

  @override
  String get settingsSaveFailed =>
      'Einstellungen konnten nicht gespeichert werden.';

  @override
  String get subscriptionSection => 'Abonnement';

  @override
  String get replyMessage => 'Antworten';

  @override
  String get translateMessage => 'Übersetzen';

  @override
  String get copyMessage => 'Kopieren';

  @override
  String get editMessage => 'Bearbeiten';

  @override
  String get forwardMessage => 'Weiterleiten';

  @override
  String get deleteMessage => 'Löschen';

  @override
  String get pinMessage => 'Nachricht anheften';

  @override
  String get unpinMessage => 'Nachricht lösen';

  @override
  String get messageActions => 'Nachrichtenaktionen';

  @override
  String get reactMessage => 'Reagieren';

  @override
  String get sendMessage => 'Nachricht senden';

  @override
  String get sendMessagesDisabledByAdmins =>
      'Sending messages is disabled by the group administrators.';

  @override
  String get voiceTranslation => 'Sprachübersetzung';

  @override
  String get privateChatType => 'Privater Chat';

  @override
  String get basicGroupType => 'Gruppe';

  @override
  String get supergroupType => 'Supergruppe';

  @override
  String get channelType => 'Kanal';

  @override
  String get buyPackage => 'Kaufen Sie einen Plan';

  @override
  String get supportRefund => 'Support und Rückerstattungen';

  @override
  String get refundPolicy =>
      'Rückerstattungsanträge werden manuell überprüft und nicht automatisch genehmigt.';

  @override
  String get contactTelegram => 'Kontakt per Telegram';

  @override
  String get contactEmail => 'Kontakt per E-Mail';

  @override
  String get openAppFailed =>
      'Die angeforderte App konnte nicht geöffnet werden.';

  @override
  String get subscriptionNotLoaded => 'Abonnement nicht geladen';

  @override
  String get backendSessionStatus =>
      'Der Status wird angezeigt, nachdem die Backend-Sitzung aktiv ist.';

  @override
  String get paymentWaitingCapacity =>
      'Zahlung abgeschlossen • Warten auf Kapazität';

  @override
  String activePlan(String plan) {
    return 'Aktiver Plan: $plan';
  }

  @override
  String get noActiveEntitlement => 'Kein aktives Abonnement.';

  @override
  String paymentQueuePosition(Object position) {
    return 'Position der Zahlungswarteschlange: $position';
  }

  @override
  String quotaTypesAvailable(Object count) {
    return '$count-Kontingenttypen verfügbar';
  }

  @override
  String queuedPlans(Object count) {
    return 'Pläne in der Warteschlange: $count';
  }

  @override
  String get refreshStatus => 'Status aktualisieren';

  @override
  String get fieldRequired => 'Dieses Feld ist erforderlich.';

  @override
  String get paymentOptionsUnavailable =>
      'Zahlungsoptionen konnten nicht geladen werden. Versuchen Sie es später noch einmal.';

  @override
  String get paymentRoutesUnavailable =>
      'Es sind keine verifizierten Asset- und Netzwerkkombinationen verfügbar.';

  @override
  String get selectPlan => 'Wählen Sie einen Plan aus';

  @override
  String get plan => 'Planen';

  @override
  String get assetAndNetwork => 'Asset und Netzwerk';

  @override
  String get network => 'Netzwerk';

  @override
  String get asset => 'Vermögenswert';

  @override
  String get verifiedInvoiceOnly =>
      'Der endgültige Kryptobetrag, die Gebühren, die Zieladresse und der Wechselkurs stammen aus der verifizierten Backend-Rechnung.';

  @override
  String get creatingInvoice => 'Rechnung erstellen…';

  @override
  String get createInvoice => 'Rechnung erstellen';

  @override
  String get invoiceReady => 'Rechnung fertig';

  @override
  String get amountReceived => 'Erhaltener Betrag';

  @override
  String get networkFee => 'Netzwerkgebühr';

  @override
  String get finalTransferAmount => 'Endgültiger Überweisungsbetrag';

  @override
  String get destinationAddress => 'Zieladresse';

  @override
  String get tokenContract => 'Token-Vertrag/Asset-ID';

  @override
  String get invoiceValid30Minutes => 'Die Rechnung ist 30 Minuten gültig';

  @override
  String remainingTime(String time) {
    return 'Verbleibende Zeit: $time';
  }

  @override
  String get expiredInvoiceReconcile =>
      'Rechnung abgelaufen – gültige Zahlungen werden noch abgeglichen.';

  @override
  String get sendOnlyListedNetwork =>
      'Senden Sie nur das aufgelistete Asset im aufgelisteten Netzwerk. Der Plan wird aktiviert, nachdem das Backend den endgültigen Status „ABGESCHLOSSEN“ überprüft hat.';

  @override
  String get retry => 'Wiederholen';

  @override
  String get paymentRequestConflict =>
      'Bei der Rechnungsanforderung gab es einen Konflikt. Aktualisieren Sie die Datei, bevor Sie es erneut versuchen.';

  @override
  String get invoiceCreationFailed =>
      'Die Rechnung konnte nicht sicher erstellt werden. Bitte versuchen Sie es erneut.';

  @override
  String get noInvoices => 'Noch keine Rechnungen.';

  @override
  String invoiceStatus(String status) {
    return 'Status: $status';
  }

  @override
  String get invoicePending => 'Warten auf Zahlung';

  @override
  String get invoiceExpired => 'Rechnung abgelaufen';

  @override
  String get ownerManualReview => 'Überprüfung der Bedienungsanleitung';

  @override
  String get verificationFailed => 'Die Überprüfung ist fehlgeschlagen';

  @override
  String get invoiceCountdownExpired =>
      'Rechnung abgelaufen – gültige Zahlungen werden noch abgeglichen.';

  @override
  String waitingPosition(Object position) {
    return 'Zahlung ABGESCHLOSSEN • Warten auf Kapazität (Position $position)';
  }

  @override
  String transactions(String hashes) {
    return 'Transaktionen: $hashes';
  }

  @override
  String planDurationSummary(Object days, Object characters, Object minutes) {
    return '$days Tage • $characters Zeichen • $minutes STT Minuten';
  }

  @override
  String get disconnectDeviceTitle => 'Dieses Konto von diesem Gerät trennen?';

  @override
  String get disconnectDeviceDescription =>
      'Dadurch wird die Crossgram-Sitzung widerrufen und die lokale Telegram-Datenbank, der Verschlüsselungsschlüssel, der Cache und die Token von diesem Gerät gelöscht. Der Rechnungs- und Zahlungsverlauf bleibt im Backend.';

  @override
  String get accountDisconnected => 'Konto getrennt.';

  @override
  String disconnectIncomplete(String code) {
    return 'Die Bereinigung ist unvollständig ($code). Gehen Sie nicht davon aus, dass dieses Gerät sauber ist.';
  }

  @override
  String get disconnecting => 'Verbindung trennen…';

  @override
  String get disconnectAndDeleteLocalData => 'Lokale Daten trennen und löschen';

  @override
  String get disconnectBackendFailed =>
      'Crossgram konnte die Abmeldung nicht bestätigen. Prüfe deine Internetverbindung und versuche es erneut.';

  @override
  String get disconnectTelegramCleanupFailed =>
      'Einige Telegram-Daten konnten nicht von diesem Gerät entfernt werden. Versuche es erneut, bevor du dich mit einem anderen Konto anmeldest.';

  @override
  String get disconnectSecretCleanupFailed =>
      'Einige Kontodaten konnten nicht von diesem Gerät entfernt werden. Versuche es erneut.';

  @override
  String get disconnectGenericFailed =>
      'Die Abmeldung wurde nicht abgeschlossen. Bitte versuche es erneut.';

  @override
  String get deleteMessagePrompt => 'Nachricht löschen?';

  @override
  String get deleteMessageExplanation =>
      'Wählen Sie, ob diese Nachricht nur für dieses Konto oder für alle gelöscht werden soll, wenn Telegram dies zulässt.';

  @override
  String get deleteForMe => 'Für mich löschen';

  @override
  String get deleteForEveryone => 'Für alle löschen';

  @override
  String get forwardTo => 'Weiterleiten an';

  @override
  String get noForwardTargets => 'Es sind keine anderen Chats verfügbar.';

  @override
  String get microphoneStartFailed =>
      'Das Mikrofon konnte nicht gestartet werden.';

  @override
  String get recordingActiveNotice =>
      'Die Aufnahme ist aktiv. Audio bleibt im Speicher, bis es verarbeitet wird.';

  @override
  String get voiceNoteRecordingNotice =>
      'Die Aufnahme bleibt auf diesem Gerät, bis du sie an Telegram sendest oder abbrichst.';

  @override
  String get cancelRecording => 'Aufnahme abbrechen';

  @override
  String get finishRecording => 'Beenden Sie die Aufnahme';

  @override
  String get translationPreview => 'Übersetzungsvorschau';

  @override
  String get textToSend => 'Text zum Senden';

  @override
  String get send => 'Schicken';

  @override
  String get operationFailed =>
      'Der Vorgang ist fehlgeschlagen. Bitte versuchen Sie es erneut.';

  @override
  String get telegramActionNotAllowed =>
      'Telegram erlaubt diese Aktion in diesem Chat nicht.';

  @override
  String get cancelUnconfirmed =>
      'Die Stornierung konnte nicht bestätigt werden.';

  @override
  String get messageStatusSending => 'Wird gesendet';

  @override
  String get messageStatusSent => 'Von Telegram gesendet';

  @override
  String get messageStatusFailed =>
      'Telegram konnte diese Nachricht nicht senden';

  @override
  String get messageStatusRead => 'Von Telegram gelesen';

  @override
  String get messageSent => 'Nachricht gesendet.';

  @override
  String get messageNotSent =>
      'Telegram bestätigte, dass die Nachricht nicht gesendet wurde.';

  @override
  String get sendStatusUnknown =>
      'Der Sendestatus ist unbekannt. Die Nachricht wurde nicht automatisch erneut gesendet.';

  @override
  String get translationSent => 'Übersetzung gesendet.';

  @override
  String get doNotRetryUnknownSend =>
      'Der Sendestatus ist unbekannt. Versuchen Sie es nicht erneut, bis der Abgleich erfolgt ist.';

  @override
  String get translationFailed => 'Die Übersetzung ist fehlgeschlagen.';

  @override
  String get voiceSentAsText => 'Sprachübersetzung als Text gesendet.';

  @override
  String get voiceSendNotRetried =>
      'Der Sendestatus ist unbekannt. Die Sprachübersetzung wurde nicht erneut gesendet.';

  @override
  String get voiceSendFailed =>
      'Die Sprachübersetzung konnte nicht gesendet werden.';

  @override
  String get telegramConnected => 'Mit Telegram verbunden';

  @override
  String get telegramConnecting => 'Verbindung mit Telegram wird hergestellt…';

  @override
  String get telegramOffline => 'Telegram offline';

  @override
  String get telegramDisconnected => 'Telegram getrennt';

  @override
  String get attachMedia => 'Datei anhängen';

  @override
  String get downloadMedia => 'Medien herunterladen';

  @override
  String get openMedia => 'Medien öffnen';

  @override
  String get downloadingMedia => 'Medien werden heruntergeladen…';

  @override
  String get selectMessage => 'Nachricht auswählen';

  @override
  String selectedMessagesCount(int count) {
    return '$count ausgewählt';
  }

  @override
  String get copySelectedMessages => 'Ausgewählte Nachrichten kopieren';

  @override
  String get deleteSelectedMessages => 'Delete selected messages';

  @override
  String get deleteSelectedMessagesPrompt => 'Delete selected messages?';

  @override
  String get cancelSelection => 'Auswahl abbrechen';

  @override
  String get savedMessages => 'Gespeicherte Nachrichten';

  @override
  String get presenceOnline => 'Online';

  @override
  String get activityTyping => 'tippt…';

  @override
  String get activityRecordingVoiceNote => 'nimmt eine Sprachnachricht auf…';

  @override
  String get presenceOffline => 'Offline';

  @override
  String get presenceRecently => 'Zuletzt kürzlich gesehen';

  @override
  String get presenceLastWeek => 'Zuletzt innerhalb der letzten Woche gesehen';

  @override
  String get presenceLastMonth =>
      'Zuletzt innerhalb des letzten Monats gesehen';

  @override
  String presenceLastSeenAt(String time) {
    return 'Zuletzt gesehen: $time';
  }

  @override
  String groupMemberCount(int count) {
    return '$count Mitglieder';
  }

  @override
  String get selectCountry => 'Land auswählen';

  @override
  String get searchCountry => 'Land suchen';

  @override
  String get phoneNumberHint =>
      'Wähle die Ländervorwahl und gib deine Nummer ein';

  @override
  String get phoneNumberHelp =>
      'Wähle dein Land und gib deine Nummer ohne Ländervorwahl ein. Du kannst auch eine vollständige Nummer einfügen, die mit + beginnt.';

  @override
  String get qrScanInstruction =>
      'Scanne diesen QR-Code mit Telegram auf einem bereits angemeldeten Gerät.';

  @override
  String get usePhoneNumber => 'Telefonnummer verwenden';

  @override
  String get invalidPhoneNumber =>
      'Gib eine gültige Telefonnummer für das ausgewählte Land ein.';

  @override
  String get cancelQrLoginTitle => 'QR-Anmeldung abbrechen?';

  @override
  String get cancelQrLoginDescription =>
      'Dadurch wird die aktuelle QR-Anmeldung abgebrochen. Telegram muss die TDLib-Sitzung beenden, um zur Anmeldung per Telefonnummer zu wechseln. Dabei werden lokale Telegram-Daten dieser Sitzung gelöscht. Fortfahren?';

  @override
  String get chatListLoadFailed => 'Die Chatliste konnte nicht geladen werden.';

  @override
  String get telegramSessionRecoveryTitle => 'Telegram-Konto erneut verbinden';

  @override
  String get telegramSessionRecoveryMessage =>
      'Crossgram kann die Telegram-Sitzung auf diesem Gerät nicht öffnen. Deine Cloud-Chats bleiben in deinem Telegram-Konto erhalten. Du kannst hier eine neue Sitzung einrichten; die lokale Chatkopie und temporäre Dateien auf diesem Gerät werden entfernt. Dein Telegram-Konto wird nicht gelöscht.';

  @override
  String get telegramSessionRecoveryConfirmation =>
      'Crossgram entfernt die Telegram-Kopie auf diesem Gerät und richtet eine neue Sitzung ein. Du musst dich erneut bei Telegram anmelden. Dein Konto und deine Cloud-Chats werden nicht gelöscht.';

  @override
  String get telegramSessionRecoveryFailed =>
      'Crossgram konnte keine neue Sitzung einrichten. Schließe andere Crossgram-Fenster und versuche es erneut.';

  @override
  String get reconnectTelegram => 'Telegram erneut verbinden';

  @override
  String get runtimeCouldNotStart =>
      'Die App konnte nicht gestartet werden. Prüfe die App-Einstellungen und versuche es erneut.';

  @override
  String get archiveChat => 'Chat archivieren';

  @override
  String get unarchiveChat => 'Aus dem Archiv holen';

  @override
  String get pinChat => 'Chat anheften';

  @override
  String get unpinChat => 'Chat loslösen';

  @override
  String get markChatUnread => 'Als ungelesen markieren';

  @override
  String get markChatRead => 'Als gelesen markieren';

  @override
  String get chatActionFailed =>
      'Chat konnte nicht aktualisiert werden. Bitte erneut versuchen.';

  @override
  String get muteChat => 'Chat stummschalten';

  @override
  String get unmuteChat => 'Stummschaltung aufheben';

  @override
  String get clearChatHistory => 'Chatverlauf löschen';

  @override
  String get clearChatHistoryExplanation =>
      'Der Chatverlauf wird aus Ihrem Telegram-Konto gelöscht. Diese Aktion kann nicht rückgängig gemacht werden.';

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
  String get uploadingMedia => 'Medien werden hochgeladen';

  @override
  String get playAudio => 'Audio abspielen';

  @override
  String get pauseAudio => 'Audio pausieren';

  @override
  String get mediaPlaybackUnavailable => 'Medienwiedergabe nicht verfügbar';

  @override
  String get createChatFolder => 'Chat-Ordner erstellen';

  @override
  String get chatFolderName => 'Ordnername';

  @override
  String get deleteChatFolder => 'Chat-Ordner löschen';

  @override
  String get deleteChatFolderExplanation =>
      'Der Ordner wird gelöscht. Die Chats in deinem Konto bleiben erhalten.';

  @override
  String get addToChatFolder => 'Zu Ordner hinzufügen';

  @override
  String get removeFromChatFolder => 'Aus Ordner entfernen';

  @override
  String get camera => 'Kamera';

  @override
  String get cameraUnavailable =>
      'Auf diesem Gerät ist keine Kamera verfügbar.';

  @override
  String get cameraCaptureFailed =>
      'Aufnahme fehlgeschlagen. Prüfe die Kamera- und Mikrofonberechtigungen.';

  @override
  String get capturePhoto => 'Foto aufnehmen';

  @override
  String get recordVideoNote => 'Video-Notiz aufnehmen';

  @override
  String get stopRecording => 'Aufnahme beenden';

  @override
  String get recordingVideoNote => 'Aufnahme läuft';

  @override
  String sendingMediaQueueItem(int current, int total) {
    return 'Medien werden gesendet: $current von $total';
  }

  @override
  String get mediaAlbumSent => 'Medienalbum gesendet';

  @override
  String get searchChatsSection => 'Chats';

  @override
  String get searchContactsSection => 'Kontakte';

  @override
  String get searchMessagesSection => 'Nachrichten';

  @override
  String get profileMedia => 'Medien';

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
