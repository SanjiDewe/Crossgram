// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Crossgram';

  @override
  String get settings => 'Paramètres';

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
  String get languageSection => 'Langue';

  @override
  String get appLanguage => 'Langue de l’application';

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
  String get chatListTitle => 'Discussions';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileLoadFailed => 'Impossible de charger ce profil Telegram.';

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
  String get usernameLabel => 'Nom d’utilisateur';

  @override
  String get bioLabel => 'Bio';

  @override
  String get descriptionLabel => 'Description';

  @override
  String get loadingChats => 'Chargement des discussions Telegram…';

  @override
  String get telegramNotConnected => 'Telegram n’est pas connecté';

  @override
  String get connectTelegram => 'Connecter Telegram';

  @override
  String get connectService => 'Connecter les services Sanovabase';

  @override
  String get backendConnectDescription =>
      'Telegram est connecté localement. Connectez-vous avec Telegram pour associer cet appareil aux services de compte et d’IA de Sanovabase. Votre session de discussion reste sur cet appareil.';

  @override
  String get backendAwaitingApproval =>
      'Approuvez la connexion à Sanovabase dans Telegram pour terminer la configuration.';

  @override
  String get invoiceHistory => 'Factures et paiements';

  @override
  String get unlinkAccount => 'Déconnecter le compte';

  @override
  String get offline =>
      'Hors ligne — les discussions locales restent disponibles. Les nouveaux messages attendront la reconnexion.';

  @override
  String get noChats => 'Aucune discussion';

  @override
  String get loadMoreChats => 'Charger plus de discussions';

  @override
  String get noMessages => 'Aucun message local';

  @override
  String get noMessagesHint =>
      'Les messages de cette discussion s’afficheront ici.';

  @override
  String get loadingChatHistory => 'Chargement de l’historique…';

  @override
  String get chatHistoryLoadFailed =>
      'Impossible de charger l’historique de la discussion.';

  @override
  String get loadOlderMessages => 'Charger les anciens messages';

  @override
  String get loadingOlderMessages => 'Chargement des anciens messages…';

  @override
  String get chatHistoryLoadFailedRetry =>
      'Impossible de charger les anciens messages. Réessayez.';

  @override
  String get archivedChat => 'Archivé';

  @override
  String get archiveFolderTitle => 'Discussions archivées';

  @override
  String get searchChatsHint => 'Rechercher des discussions';

  @override
  String get searchFilter => 'Filtre de recherche';

  @override
  String get searchFilterAll => 'Tous';

  @override
  String get searchFilterPhotos => 'Photos';

  @override
  String get searchFilterVideos => 'Vidéos';

  @override
  String get searchFilterFiles => 'Fichiers';

  @override
  String get searchFilterLinks => 'Liens';

  @override
  String get searchChatType => 'Type de discussion';

  @override
  String get searchChatTypeAll => 'Tous les types';

  @override
  String get openChat => 'Ouvrir la discussion';

  @override
  String get mediaPhoto => 'Photo';

  @override
  String get unsupportedTelegramContent =>
      'Ce message Telegram ne peut pas encore être affiché.';

  @override
  String get mediaVideo => 'Vidéo';

  @override
  String get mediaFile => 'Fichier';

  @override
  String get mediaAudio => 'Audio';

  @override
  String get mediaVoiceMessage => 'Message vocal';

  @override
  String get mediaAnimation => 'Animation';

  @override
  String get aiInactive => 'IA inactive';

  @override
  String get freeTrialLabel => 'Essai gratuit';

  @override
  String get freeTrialAvailable => 'Essai gratuit de 7 jours disponible';

  @override
  String get freeTrialExpired => 'Essai gratuit expiré';

  @override
  String get freeTrialExhausted => 'Quota de l’essai gratuit épuisé';

  @override
  String freeTrialUsage(
    String characters,
    String seconds,
    String textRequests,
    String voiceRequests,
  ) {
    return '$characters caractères • $seconds secondes vocales • aujourd’hui : $textRequests texte / $voiceRequests voix';
  }

  @override
  String get phoneConnectTitle => 'Connectez votre compte Telegram';

  @override
  String get phoneNumber => 'Numéro de téléphone';

  @override
  String get continueButton => 'Continuer';

  @override
  String get cancel => 'Annuler';

  @override
  String get qrLogin => 'Utiliser le QR code d’un autre appareil';

  @override
  String get firstName => 'Prénom';

  @override
  String get lastName => 'Nom';

  @override
  String get emailAddress => 'Adresse e-mail';

  @override
  String get emailCode => 'Code e-mail';

  @override
  String get loginCode => 'Code de connexion Telegram';

  @override
  String get twoStepPassword => 'Mot de passe de vérification en deux étapes';

  @override
  String get registrationTitle => 'Terminer l’inscription';

  @override
  String get verifyOtherDevice => 'Confirmer sur un autre appareil';

  @override
  String get starting => 'Démarrage…';

  @override
  String get awaitingCode => 'Saisissez le code envoyé par Telegram';

  @override
  String get loginGenericError => 'Une erreur s’est produite. Réessayez.';

  @override
  String get savedLocally => 'Enregistré sur cet appareil.';

  @override
  String get translationSection => 'Traduction';

  @override
  String get mediaSection => 'Media';

  @override
  String get targetLanguageLabel => 'Langue cible par défaut';

  @override
  String get targetLanguageHint => 'Peut être modifiée pour chaque discussion.';

  @override
  String get sendDirectly => 'Envoyer directement les traductions';

  @override
  String get sendDirectlyHint =>
      'Si cette option est désactivée, les traductions s’affichent pour vérification avant l’envoi.';

  @override
  String get autoIncoming => 'Traduire automatiquement les messages entrants';

  @override
  String get autoIncomingHint =>
      'S’applique uniquement aux nouveaux messages de cette discussion.';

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
  String get saveSettings => 'Enregistrer les paramètres';

  @override
  String get settingsSaved => 'Paramètres enregistrés sur cet appareil.';

  @override
  String get settingsSaveFailed => 'Impossible d’enregistrer les paramètres.';

  @override
  String get subscriptionSection => 'Abonnement';

  @override
  String get replyMessage => 'Répondre';

  @override
  String get translateMessage => 'Traduire';

  @override
  String get copyMessage => 'Copier';

  @override
  String get editMessage => 'Modifier';

  @override
  String get forwardMessage => 'Transférer';

  @override
  String get deleteMessage => 'Supprimer';

  @override
  String get pinMessage => 'Épingler le message';

  @override
  String get unpinMessage => 'Désépingler le message';

  @override
  String get messageActions => 'Actions du message';

  @override
  String get reactMessage => 'Réagir';

  @override
  String get sendMessage => 'Envoyer le message';

  @override
  String get sendMessagesDisabledByAdmins =>
      'Sending messages is disabled by the group administrators.';

  @override
  String get voiceTranslation => 'Traduction vocale';

  @override
  String get privateChatType => 'Chat privé';

  @override
  String get basicGroupType => 'Groupe';

  @override
  String get supergroupType => 'Supergroupe';

  @override
  String get channelType => 'Canal';

  @override
  String get buyPackage => 'Acheter un forfait';

  @override
  String get supportRefund => 'Assistance et remboursements';

  @override
  String get refundPolicy =>
      'Les demandes de remboursement sont examinées manuellement et ne sont pas automatiquement approuvées.';

  @override
  String get contactTelegram => 'Contact par télégramme';

  @override
  String get contactEmail => 'Contacter par email';

  @override
  String get openAppFailed => 'Impossible d\'ouvrir l\'application demandée.';

  @override
  String get subscriptionNotLoaded => 'Abonnement non chargé';

  @override
  String get backendSessionStatus =>
      'Le statut apparaît une fois la session backend active.';

  @override
  String get paymentWaitingCapacity =>
      'Paiement terminé • en attente de capacité';

  @override
  String activePlan(String plan) {
    return 'Forfait actif : $plan';
  }

  @override
  String get noActiveEntitlement => 'Aucun abonnement actif.';

  @override
  String paymentQueuePosition(Object position) {
    return 'Position dans la file d\'attente de paiement : $position';
  }

  @override
  String quotaTypesAvailable(Object count) {
    return 'Types de quotas $count disponibles';
  }

  @override
  String queuedPlans(Object count) {
    return 'Forfaits en file d\'attente : $count';
  }

  @override
  String get refreshStatus => 'Actualiser l\'état';

  @override
  String get fieldRequired => 'Ce champ est obligatoire.';

  @override
  String get paymentOptionsUnavailable =>
      'Les options de paiement n\'ont pas pu être chargées. Réessayez plus tard.';

  @override
  String get paymentRoutesUnavailable =>
      'Aucune combinaison d\'actif et de réseau vérifiée n\'est disponible.';

  @override
  String get selectPlan => 'Sélectionnez un forfait';

  @override
  String get plan => 'Plan';

  @override
  String get assetAndNetwork => 'Actif et réseau';

  @override
  String get network => 'Réseau';

  @override
  String get asset => 'Actif';

  @override
  String get verifiedInvoiceOnly =>
      'Le montant final de la cryptographie, les frais, l\'adresse de destination et le taux de change proviennent de la facture backend vérifiée.';

  @override
  String get creatingInvoice => 'Création d\'une facture…';

  @override
  String get createInvoice => 'Créer une facture';

  @override
  String get invoiceReady => 'Facture prête';

  @override
  String get amountReceived => 'Montant reçu';

  @override
  String get networkFee => 'Frais de réseau';

  @override
  String get finalTransferAmount => 'Montant final du transfert';

  @override
  String get destinationAddress => 'Adresse de destination';

  @override
  String get tokenContract => 'Contrat de jeton/identifiant d\'actif';

  @override
  String get invoiceValid30Minutes => 'La facture est valable 30 minutes';

  @override
  String remainingTime(String time) {
    return 'Temps restant : $time';
  }

  @override
  String get expiredInvoiceReconcile =>
      'Facture expirée : les paiements valides sont toujours rapprochés.';

  @override
  String get sendOnlyListedNetwork =>
      'Envoyez uniquement l’actif répertorié sur le réseau répertorié. Le plan s\'active une fois que le backend a vérifié le statut final COMPLET.';

  @override
  String get retry => 'Réessayer';

  @override
  String get paymentRequestConflict =>
      'La demande de facture est en conflit. Actualisez avant de réessayer.';

  @override
  String get invoiceCreationFailed =>
      'La facture n\'a pas pu être créée en toute sécurité. Veuillez réessayer.';

  @override
  String get noInvoices => 'Pas encore de factures.';

  @override
  String invoiceStatus(String status) {
    return 'Statut : $status';
  }

  @override
  String get invoicePending => 'En attente de paiement';

  @override
  String get invoiceExpired => 'Facture expirée';

  @override
  String get ownerManualReview => 'Révision du manuel du propriétaire';

  @override
  String get verificationFailed => 'La vérification a échoué';

  @override
  String get invoiceCountdownExpired =>
      'Facture expirée : les paiements valides sont toujours rapprochés.';

  @override
  String waitingPosition(Object position) {
    return 'Paiement COMPLET • en attente de capacité (position $position)';
  }

  @override
  String transactions(String hashes) {
    return 'Transactions : $hashes';
  }

  @override
  String planDurationSummary(Object days, Object characters, Object minutes) {
    return 'Jours $days • Caractères $characters • Minutes $minutes STT';
  }

  @override
  String get disconnectDeviceTitle => 'Déconnecter ce compte de cet appareil ?';

  @override
  String get disconnectDeviceDescription =>
      'Cela révoque la session Crossgram et supprime la base de données Telegram locale, la clé de cryptage, le cache et les jetons de cet appareil. L’historique des factures et des paiements reste sur le backend.';

  @override
  String get accountDisconnected => 'Compte déconnecté.';

  @override
  String disconnectIncomplete(String code) {
    return 'Le nettoyage est incomplet ($code). Ne présumez pas que cet appareil est propre.';
  }

  @override
  String get disconnecting => 'Déconnexion…';

  @override
  String get disconnectAndDeleteLocalData =>
      'Déconnecter et supprimer les données locales';

  @override
  String get disconnectBackendFailed =>
      'Crossgram n’a pas pu confirmer la déconnexion. Vérifiez votre connexion Internet et réessayez.';

  @override
  String get disconnectTelegramCleanupFailed =>
      'Certaines données Telegram n’ont pas pu être supprimées de cet appareil. Réessayez avant de vous connecter avec un autre compte.';

  @override
  String get disconnectSecretCleanupFailed =>
      'Certaines données du compte n’ont pas pu être supprimées de cet appareil. Réessayez.';

  @override
  String get disconnectGenericFailed =>
      'La déconnexion n’est pas terminée. Réessayez.';

  @override
  String get deleteMessagePrompt => 'Supprimer le message ?';

  @override
  String get deleteMessageExplanation =>
      'Choisissez si vous souhaitez supprimer ce message uniquement pour ce compte ou pour tout le monde si Telegram le permet.';

  @override
  String get deleteForMe => 'Supprimer pour moi';

  @override
  String get deleteForEveryone => 'Supprimer pour tout le monde';

  @override
  String get forwardTo => 'Envoyer à';

  @override
  String get noForwardTargets => 'Aucun autre chat n\'est disponible.';

  @override
  String get microphoneStartFailed => 'Impossible de démarrer le microphone.';

  @override
  String get recordingActiveNotice =>
      'L\'enregistrement est actif. L\'audio reste en mémoire jusqu\'à ce qu\'il soit traité.';

  @override
  String get voiceNoteRecordingNotice =>
      'L\'enregistrement reste sur cet appareil jusqu\'à son envoi à Telegram ou son annulation.';

  @override
  String get cancelRecording => 'Annuler l\'enregistrement';

  @override
  String get finishRecording => 'Terminer l\'enregistrement';

  @override
  String get translationPreview => 'Aperçu de la traduction';

  @override
  String get textToSend => 'Texte à envoyer';

  @override
  String get send => 'Envoyer';

  @override
  String get operationFailed => 'L\'opération a échoué. Veuillez réessayer.';

  @override
  String get telegramActionNotAllowed =>
      'Telegram n\'autorise pas cette action dans cette discussion.';

  @override
  String get cancelUnconfirmed => 'L\'annulation n\'a pas pu être confirmée.';

  @override
  String get messageStatusSending => 'Envoi en cours';

  @override
  String get messageStatusSent => 'Envoyé par Telegram';

  @override
  String get messageStatusFailed => 'Telegram n’a pas pu envoyer ce message';

  @override
  String get messageStatusRead => 'Lu par Telegram';

  @override
  String get messageSent => 'Message envoyé.';

  @override
  String get messageNotSent =>
      'Telegram a confirmé que le message n\'avait pas été envoyé.';

  @override
  String get sendStatusUnknown =>
      'Le statut d\'envoi est inconnu. Le message n\'a pas été renvoyé automatiquement.';

  @override
  String get translationSent => 'Traduction envoyée.';

  @override
  String get doNotRetryUnknownSend =>
      'Le statut d\'envoi est inconnu. Ne réessayez pas tant qu\'il n\'est pas réconcilié.';

  @override
  String get translationFailed => 'La traduction a échoué.';

  @override
  String get voiceSentAsText =>
      'Traduction vocale envoyée sous forme de texte.';

  @override
  String get voiceSendNotRetried =>
      'Le statut d\'envoi est inconnu. La traduction vocale n’a pas été renvoyée.';

  @override
  String get voiceSendFailed =>
      'La traduction vocale n\'a pas pu être envoyée.';

  @override
  String get telegramConnected => 'Connecté à Telegram';

  @override
  String get telegramConnecting => 'Connexion à Telegram…';

  @override
  String get telegramOffline => 'Telegram hors ligne';

  @override
  String get telegramDisconnected => 'Telegram déconnecté';

  @override
  String get attachMedia => 'Joindre un fichier';

  @override
  String get downloadMedia => 'Télécharger le média';

  @override
  String get openMedia => 'Ouvrir le média';

  @override
  String get downloadingMedia => 'Téléchargement du média…';

  @override
  String get selectMessage => 'Sélectionner le message';

  @override
  String selectedMessagesCount(int count) {
    return '$count sélectionnés';
  }

  @override
  String get copySelectedMessages => 'Copier les messages sélectionnés';

  @override
  String get deleteSelectedMessages => 'Delete selected messages';

  @override
  String get deleteSelectedMessagesPrompt => 'Delete selected messages?';

  @override
  String get cancelSelection => 'Annuler la sélection';

  @override
  String get savedMessages => 'Messages enregistrés';

  @override
  String get presenceOnline => 'En ligne';

  @override
  String get activityTyping => 'écrit…';

  @override
  String get activityRecordingVoiceNote => 'enregistre un message vocal…';

  @override
  String get presenceOffline => 'Hors ligne';

  @override
  String get presenceRecently => 'Vu récemment';

  @override
  String get presenceLastWeek => 'Vu au cours de la dernière semaine';

  @override
  String get presenceLastMonth => 'Vu au cours du dernier mois';

  @override
  String presenceLastSeenAt(String time) {
    return 'Vu $time';
  }

  @override
  String groupMemberCount(int count) {
    return '$count membres';
  }

  @override
  String get selectCountry => 'Choisir un pays';

  @override
  String get searchCountry => 'Rechercher un pays';

  @override
  String get phoneNumberHint =>
      'Choisissez votre indicatif et saisissez votre numéro';

  @override
  String get phoneNumberHelp =>
      'Sélectionnez votre pays, puis saisissez votre numéro sans indicatif. Vous pouvez aussi coller un numéro complet commençant par +.';

  @override
  String get qrScanInstruction =>
      'Scannez ce code QR avec Telegram sur un appareil déjà connecté.';

  @override
  String get usePhoneNumber => 'Utiliser le numéro de téléphone';

  @override
  String get invalidPhoneNumber =>
      'Saisissez un numéro de téléphone valide pour le pays sélectionné.';

  @override
  String get cancelQrLoginTitle => 'Annuler la connexion par QR ?';

  @override
  String get cancelQrLoginDescription =>
      'La connexion QR en cours sera annulée. Telegram doit terminer la session TDLib pour passer à la connexion par téléphone, ce qui effacera les données Telegram locales de cette session. Continuer ?';

  @override
  String get chatListLoadFailed =>
      'Impossible de charger la liste des discussions.';

  @override
  String get telegramSessionRecoveryTitle =>
      'Reconnecter votre compte Telegram';

  @override
  String get telegramSessionRecoveryMessage =>
      'Crossgram ne peut pas ouvrir la session Telegram sur cet appareil. Vos discussions cloud restent dans votre compte Telegram. Vous pouvez configurer une nouvelle session ici ; la copie locale des discussions et les fichiers temporaires de cet appareil seront supprimés. Votre compte Telegram ne sera pas supprimé.';

  @override
  String get telegramSessionRecoveryConfirmation =>
      'Crossgram supprimera la copie Telegram stockée sur cet appareil et préparera une nouvelle session. Vous devrez vous reconnecter à Telegram. Votre compte et vos discussions cloud ne seront pas supprimés.';

  @override
  String get telegramSessionRecoveryFailed =>
      'Crossgram n’a pas pu préparer une nouvelle session. Fermez les autres fenêtres Crossgram, puis réessayez.';

  @override
  String get reconnectTelegram => 'Reconnecter Telegram';

  @override
  String get runtimeCouldNotStart =>
      'L’application n’a pas pu démarrer. Vérifiez sa configuration, puis réessayez.';

  @override
  String get archiveChat => 'Archiver la discussion';

  @override
  String get unarchiveChat => 'Désarchiver la discussion';

  @override
  String get pinChat => 'Épingler la discussion';

  @override
  String get unpinChat => 'Désépingler la discussion';

  @override
  String get markChatUnread => 'Marquer comme non lu';

  @override
  String get markChatRead => 'Marquer comme lu';

  @override
  String get chatActionFailed =>
      'Impossible de mettre à jour la discussion. Réessayez.';

  @override
  String get muteChat => 'Désactiver les notifications';

  @override
  String get unmuteChat => 'Réactiver les notifications';

  @override
  String get clearChatHistory => 'Effacer l’historique';

  @override
  String get clearChatHistoryExplanation =>
      'L’historique de cette conversation sera supprimé de votre compte Telegram. Cette action est irréversible.';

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
  String get uploadingMedia => 'Envoi du média';

  @override
  String get playAudio => 'Lire l’audio';

  @override
  String get pauseAudio => 'Mettre l’audio en pause';

  @override
  String get mediaPlaybackUnavailable => 'Lecture du média indisponible';

  @override
  String get createChatFolder => 'Créer un dossier de discussions';

  @override
  String get chatFolderName => 'Nom du dossier';

  @override
  String get deleteChatFolder => 'Supprimer le dossier';

  @override
  String get deleteChatFolderExplanation =>
      'Le dossier sera supprimé. Les discussions de votre compte resteront.';

  @override
  String get addToChatFolder => 'Ajouter au dossier';

  @override
  String get removeFromChatFolder => 'Retirer du dossier';

  @override
  String get camera => 'Caméra';

  @override
  String get cameraUnavailable =>
      'Aucune caméra n’est disponible sur cet appareil.';

  @override
  String get cameraCaptureFailed =>
      'La capture a échoué. Vérifiez les autorisations de la caméra et du microphone.';

  @override
  String get capturePhoto => 'Prendre une photo';

  @override
  String get recordVideoNote => 'Enregistrer une vidéo ronde';

  @override
  String get stopRecording => 'Arrêter l’enregistrement';

  @override
  String get recordingVideoNote => 'Enregistrement';

  @override
  String sendingMediaQueueItem(int current, int total) {
    return 'Envoi du média $current sur $total';
  }

  @override
  String get mediaAlbumSent => 'Album média envoyé';

  @override
  String get searchChatsSection => 'Discussions';

  @override
  String get searchContactsSection => 'Contacts';

  @override
  String get searchMessagesSection => 'Messages';

  @override
  String get profileMedia => 'Médias';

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
