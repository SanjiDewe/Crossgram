import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_id.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_tr.dart';
import 'app_localizations_uk.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('id'),
    Locale('ja'),
    Locale('ko'),
    Locale('pt'),
    Locale('ru'),
    Locale('tr'),
    Locale('uk'),
    Locale('zh'),
    Locale('zh', 'CN'),
    Locale('zh', 'HK'),
    Locale('zh', 'TW'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Crossgram'**
  String get appTitle;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @telegramSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Telegram'**
  String get telegramSettingsTitle;

  /// No description provided for @telegramAccount.
  ///
  /// In en, this message translates to:
  /// **'Telegram account'**
  String get telegramAccount;

  /// No description provided for @telegramUserId.
  ///
  /// In en, this message translates to:
  /// **'Telegram user ID'**
  String get telegramUserId;

  /// No description provided for @telegramSession.
  ///
  /// In en, this message translates to:
  /// **'Telegram session'**
  String get telegramSession;

  /// No description provided for @connectionStatus.
  ///
  /// In en, this message translates to:
  /// **'Connection status'**
  String get connectionStatus;

  /// No description provided for @connecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting'**
  String get connecting;

  /// No description provided for @connected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get connected;

  /// No description provided for @disconnected.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get disconnected;

  /// No description provided for @telegramDevices.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get telegramDevices;

  /// No description provided for @currentSession.
  ///
  /// In en, this message translates to:
  /// **'Current session'**
  String get currentSession;

  /// No description provided for @terminateSession.
  ///
  /// In en, this message translates to:
  /// **'Terminate session'**
  String get terminateSession;

  /// No description provided for @terminateSessionTitle.
  ///
  /// In en, this message translates to:
  /// **'Terminate this session?'**
  String get terminateSessionTitle;

  /// No description provided for @terminateSessionBody.
  ///
  /// In en, this message translates to:
  /// **'Sign out {applicationName} from Telegram?'**
  String terminateSessionBody(String applicationName);

  /// No description provided for @sessionLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load active sessions.'**
  String get sessionLoadFailed;

  /// No description provided for @sessionActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update this session.'**
  String get sessionActionFailed;

  /// No description provided for @noActiveSessions.
  ///
  /// In en, this message translates to:
  /// **'No active sessions found.'**
  String get noActiveSessions;

  /// No description provided for @sessionUnknownDevice.
  ///
  /// In en, this message translates to:
  /// **'Unknown device'**
  String get sessionUnknownDevice;

  /// No description provided for @telegramSettingsOwnership.
  ///
  /// In en, this message translates to:
  /// **'These settings belong to Telegram and TDLib. Crossgram and backend settings are kept separately.'**
  String get telegramSettingsOwnership;

  /// No description provided for @languageSection.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageSection;

  /// No description provided for @appLanguage.
  ///
  /// In en, this message translates to:
  /// **'App language'**
  String get appLanguage;

  /// No description provided for @appearanceSection.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceSection;

  /// No description provided for @themeModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get themeModeLabel;

  /// No description provided for @themeModeSystem.
  ///
  /// In en, this message translates to:
  /// **'Use system setting'**
  String get themeModeSystem;

  /// No description provided for @themeModeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeModeLight;

  /// No description provided for @themeModeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeModeDark;

  /// No description provided for @chatListTitle.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get chatListTitle;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @profileLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load this Telegram profile.'**
  String get profileLoadFailed;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @firstNameLabel.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get firstNameLabel;

  /// No description provided for @lastNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Last name'**
  String get lastNameLabel;

  /// No description provided for @profileUpdated.
  ///
  /// In en, this message translates to:
  /// **'Telegram profile updated.'**
  String get profileUpdated;

  /// No description provided for @profileUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update the Telegram profile.'**
  String get profileUpdateFailed;

  /// No description provided for @members.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get members;

  /// No description provided for @membersLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load members.'**
  String get membersLoadFailed;

  /// No description provided for @noMembers.
  ///
  /// In en, this message translates to:
  /// **'No members available.'**
  String get noMembers;

  /// No description provided for @banMember.
  ///
  /// In en, this message translates to:
  /// **'Ban member'**
  String get banMember;

  /// No description provided for @unbanMember.
  ///
  /// In en, this message translates to:
  /// **'Unban member'**
  String get unbanMember;

  /// No description provided for @banMemberTitle.
  ///
  /// In en, this message translates to:
  /// **'Ban this member?'**
  String get banMemberTitle;

  /// No description provided for @unbanMemberTitle.
  ///
  /// In en, this message translates to:
  /// **'Unban this member?'**
  String get unbanMemberTitle;

  /// No description provided for @banMemberExplanation.
  ///
  /// In en, this message translates to:
  /// **'This member will no longer be able to access the chat.'**
  String get banMemberExplanation;

  /// No description provided for @unbanMemberExplanation.
  ///
  /// In en, this message translates to:
  /// **'This member may access the chat again if Telegram permits it.'**
  String get unbanMemberExplanation;

  /// No description provided for @memberActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update this member.'**
  String get memberActionFailed;

  /// No description provided for @restrictMember.
  ///
  /// In en, this message translates to:
  /// **'Restrict member'**
  String get restrictMember;

  /// No description provided for @unrestrictMember.
  ///
  /// In en, this message translates to:
  /// **'Remove restrictions'**
  String get unrestrictMember;

  /// No description provided for @restrictMemberTitle.
  ///
  /// In en, this message translates to:
  /// **'Restrict this member?'**
  String get restrictMemberTitle;

  /// No description provided for @unrestrictMemberTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this member\'s restrictions?'**
  String get unrestrictMemberTitle;

  /// No description provided for @restrictMemberExplanation.
  ///
  /// In en, this message translates to:
  /// **'This member will remain in the chat but cannot send messages until restrictions are removed.'**
  String get restrictMemberExplanation;

  /// No description provided for @unrestrictMemberExplanation.
  ///
  /// In en, this message translates to:
  /// **'This member will be allowed to send messages again if Telegram permits it.'**
  String get unrestrictMemberExplanation;

  /// No description provided for @promoteMember.
  ///
  /// In en, this message translates to:
  /// **'Promote to administrator'**
  String get promoteMember;

  /// No description provided for @demoteMember.
  ///
  /// In en, this message translates to:
  /// **'Demote administrator'**
  String get demoteMember;

  /// No description provided for @promoteMemberTitle.
  ///
  /// In en, this message translates to:
  /// **'Promote this member?'**
  String get promoteMemberTitle;

  /// No description provided for @demoteMemberTitle.
  ///
  /// In en, this message translates to:
  /// **'Demote this administrator?'**
  String get demoteMemberTitle;

  /// No description provided for @promoteMemberExplanation.
  ///
  /// In en, this message translates to:
  /// **'This grants a conservative set of administrator rights: manage chat, invite users, and restrict members.'**
  String get promoteMemberExplanation;

  /// No description provided for @demoteMemberExplanation.
  ///
  /// In en, this message translates to:
  /// **'This removes administrator status and returns the member to a regular member.'**
  String get demoteMemberExplanation;

  /// No description provided for @adminRightManageChat.
  ///
  /// In en, this message translates to:
  /// **'Manage chat'**
  String get adminRightManageChat;

  /// No description provided for @adminRightChangeInfo.
  ///
  /// In en, this message translates to:
  /// **'Change chat info'**
  String get adminRightChangeInfo;

  /// No description provided for @adminRightPostMessages.
  ///
  /// In en, this message translates to:
  /// **'Post messages'**
  String get adminRightPostMessages;

  /// No description provided for @adminRightEditMessages.
  ///
  /// In en, this message translates to:
  /// **'Edit messages'**
  String get adminRightEditMessages;

  /// No description provided for @adminRightDeleteMessages.
  ///
  /// In en, this message translates to:
  /// **'Delete messages'**
  String get adminRightDeleteMessages;

  /// No description provided for @adminRightInviteUsers.
  ///
  /// In en, this message translates to:
  /// **'Invite users'**
  String get adminRightInviteUsers;

  /// No description provided for @adminRightRestrictMembers.
  ///
  /// In en, this message translates to:
  /// **'Restrict members'**
  String get adminRightRestrictMembers;

  /// No description provided for @adminRightPinMessages.
  ///
  /// In en, this message translates to:
  /// **'Pin messages'**
  String get adminRightPinMessages;

  /// No description provided for @adminRightManageVideoChats.
  ///
  /// In en, this message translates to:
  /// **'Manage video chats'**
  String get adminRightManageVideoChats;

  /// No description provided for @adminRightPromoteMembers.
  ///
  /// In en, this message translates to:
  /// **'Add administrators'**
  String get adminRightPromoteMembers;

  /// No description provided for @adminRightManageTopics.
  ///
  /// In en, this message translates to:
  /// **'Manage topics'**
  String get adminRightManageTopics;

  /// No description provided for @inviteLinks.
  ///
  /// In en, this message translates to:
  /// **'Invite links'**
  String get inviteLinks;

  /// No description provided for @createInviteLink.
  ///
  /// In en, this message translates to:
  /// **'Create invite link'**
  String get createInviteLink;

  /// No description provided for @inviteLinkName.
  ///
  /// In en, this message translates to:
  /// **'Link name'**
  String get inviteLinkName;

  /// No description provided for @createJoinRequest.
  ///
  /// In en, this message translates to:
  /// **'Approve new members'**
  String get createJoinRequest;

  /// No description provided for @noInviteLinks.
  ///
  /// In en, this message translates to:
  /// **'No invite links available.'**
  String get noInviteLinks;

  /// No description provided for @inviteLinkCopied.
  ///
  /// In en, this message translates to:
  /// **'Invite link copied.'**
  String get inviteLinkCopied;

  /// No description provided for @inviteLinkCreated.
  ///
  /// In en, this message translates to:
  /// **'Invite link created.'**
  String get inviteLinkCreated;

  /// No description provided for @revokeInviteLink.
  ///
  /// In en, this message translates to:
  /// **'Revoke invite link'**
  String get revokeInviteLink;

  /// No description provided for @revokeInviteLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Revoke this invite link?'**
  String get revokeInviteLinkTitle;

  /// No description provided for @revokeInviteLinkExplanation.
  ///
  /// In en, this message translates to:
  /// **'People using this link will no longer be able to join with it.'**
  String get revokeInviteLinkExplanation;

  /// No description provided for @inviteLinkActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update invite links.'**
  String get inviteLinkActionFailed;

  /// No description provided for @joinRequests.
  ///
  /// In en, this message translates to:
  /// **'Join requests'**
  String get joinRequests;

  /// No description provided for @noJoinRequests.
  ///
  /// In en, this message translates to:
  /// **'No pending join requests.'**
  String get noJoinRequests;

  /// No description provided for @joinRequestsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load join requests.'**
  String get joinRequestsLoadFailed;

  /// No description provided for @approveJoinRequest.
  ///
  /// In en, this message translates to:
  /// **'Approve request'**
  String get approveJoinRequest;

  /// No description provided for @rejectJoinRequest.
  ///
  /// In en, this message translates to:
  /// **'Reject request'**
  String get rejectJoinRequest;

  /// No description provided for @joinRequestActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update the join request.'**
  String get joinRequestActionFailed;

  /// No description provided for @usernameLabel.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get usernameLabel;

  /// No description provided for @bioLabel.
  ///
  /// In en, this message translates to:
  /// **'Bio'**
  String get bioLabel;

  /// No description provided for @descriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get descriptionLabel;

  /// No description provided for @loadingChats.
  ///
  /// In en, this message translates to:
  /// **'Loading Telegram chats…'**
  String get loadingChats;

  /// No description provided for @telegramNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Telegram is not connected'**
  String get telegramNotConnected;

  /// No description provided for @connectTelegram.
  ///
  /// In en, this message translates to:
  /// **'Connect Telegram'**
  String get connectTelegram;

  /// No description provided for @connectService.
  ///
  /// In en, this message translates to:
  /// **'Connect Sanovabase services'**
  String get connectService;

  /// No description provided for @backendConnectDescription.
  ///
  /// In en, this message translates to:
  /// **'Telegram is connected locally. Sign in with Telegram to link this device to Sanovabase AI and account services. Your chat session stays on this device.'**
  String get backendConnectDescription;

  /// No description provided for @backendAwaitingApproval.
  ///
  /// In en, this message translates to:
  /// **'Approve the Sanovabase sign-in in Telegram to finish setup.'**
  String get backendAwaitingApproval;

  /// No description provided for @invoiceHistory.
  ///
  /// In en, this message translates to:
  /// **'Invoices and payments'**
  String get invoiceHistory;

  /// No description provided for @unlinkAccount.
  ///
  /// In en, this message translates to:
  /// **'Disconnect account'**
  String get unlinkAccount;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'Offline — local chats remain available. New messages will wait for connection.'**
  String get offline;

  /// No description provided for @noChats.
  ///
  /// In en, this message translates to:
  /// **'No chats yet'**
  String get noChats;

  /// No description provided for @loadMoreChats.
  ///
  /// In en, this message translates to:
  /// **'Load more chats'**
  String get loadMoreChats;

  /// No description provided for @noMessages.
  ///
  /// In en, this message translates to:
  /// **'No local messages'**
  String get noMessages;

  /// No description provided for @noMessagesHint.
  ///
  /// In en, this message translates to:
  /// **'Messages from this chat will appear here.'**
  String get noMessagesHint;

  /// No description provided for @loadingChatHistory.
  ///
  /// In en, this message translates to:
  /// **'Loading chat history…'**
  String get loadingChatHistory;

  /// No description provided for @chatHistoryLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load chat history.'**
  String get chatHistoryLoadFailed;

  /// No description provided for @loadOlderMessages.
  ///
  /// In en, this message translates to:
  /// **'Load older messages'**
  String get loadOlderMessages;

  /// No description provided for @loadingOlderMessages.
  ///
  /// In en, this message translates to:
  /// **'Loading older messages…'**
  String get loadingOlderMessages;

  /// No description provided for @chatHistoryLoadFailedRetry.
  ///
  /// In en, this message translates to:
  /// **'Could not load older messages. Try again.'**
  String get chatHistoryLoadFailedRetry;

  /// No description provided for @archivedChat.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archivedChat;

  /// No description provided for @archiveFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'Archived Chats'**
  String get archiveFolderTitle;

  /// No description provided for @searchChatsHint.
  ///
  /// In en, this message translates to:
  /// **'Search chats'**
  String get searchChatsHint;

  /// No description provided for @searchFilter.
  ///
  /// In en, this message translates to:
  /// **'Search filter'**
  String get searchFilter;

  /// No description provided for @searchFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get searchFilterAll;

  /// No description provided for @searchFilterPhotos.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get searchFilterPhotos;

  /// No description provided for @searchFilterVideos.
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get searchFilterVideos;

  /// No description provided for @searchFilterFiles.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get searchFilterFiles;

  /// No description provided for @searchFilterLinks.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get searchFilterLinks;

  /// No description provided for @searchChatType.
  ///
  /// In en, this message translates to:
  /// **'Chat type'**
  String get searchChatType;

  /// No description provided for @searchChatTypeAll.
  ///
  /// In en, this message translates to:
  /// **'All chat types'**
  String get searchChatTypeAll;

  /// No description provided for @openChat.
  ///
  /// In en, this message translates to:
  /// **'Open chat'**
  String get openChat;

  /// No description provided for @mediaPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get mediaPhoto;

  /// No description provided for @unsupportedTelegramContent.
  ///
  /// In en, this message translates to:
  /// **'This Telegram message cannot be displayed yet.'**
  String get unsupportedTelegramContent;

  /// No description provided for @mediaVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get mediaVideo;

  /// No description provided for @mediaFile.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get mediaFile;

  /// No description provided for @mediaAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get mediaAudio;

  /// No description provided for @mediaVoiceMessage.
  ///
  /// In en, this message translates to:
  /// **'Voice message'**
  String get mediaVoiceMessage;

  /// No description provided for @mediaAnimation.
  ///
  /// In en, this message translates to:
  /// **'Animation'**
  String get mediaAnimation;

  /// No description provided for @aiInactive.
  ///
  /// In en, this message translates to:
  /// **'AI inactive'**
  String get aiInactive;

  /// No description provided for @freeTrialLabel.
  ///
  /// In en, this message translates to:
  /// **'Free Trial'**
  String get freeTrialLabel;

  /// No description provided for @freeTrialAvailable.
  ///
  /// In en, this message translates to:
  /// **'7-day free trial available'**
  String get freeTrialAvailable;

  /// No description provided for @freeTrialExpired.
  ///
  /// In en, this message translates to:
  /// **'Free trial expired'**
  String get freeTrialExpired;

  /// No description provided for @freeTrialExhausted.
  ///
  /// In en, this message translates to:
  /// **'Free trial quota exhausted'**
  String get freeTrialExhausted;

  /// No description provided for @freeTrialUsage.
  ///
  /// In en, this message translates to:
  /// **'{characters} characters • {seconds} voice seconds • today: {textRequests} text / {voiceRequests} voice'**
  String freeTrialUsage(
    String characters,
    String seconds,
    String textRequests,
    String voiceRequests,
  );

  /// No description provided for @phoneConnectTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect your Telegram account'**
  String get phoneConnectTitle;

  /// No description provided for @phoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phoneNumber;

  /// No description provided for @continueButton.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueButton;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @qrLogin.
  ///
  /// In en, this message translates to:
  /// **'Use QR code from another device'**
  String get qrLogin;

  /// No description provided for @firstName.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get firstName;

  /// No description provided for @lastName.
  ///
  /// In en, this message translates to:
  /// **'Last name'**
  String get lastName;

  /// No description provided for @emailAddress.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get emailAddress;

  /// No description provided for @emailCode.
  ///
  /// In en, this message translates to:
  /// **'Email code'**
  String get emailCode;

  /// No description provided for @loginCode.
  ///
  /// In en, this message translates to:
  /// **'Telegram login code'**
  String get loginCode;

  /// No description provided for @twoStepPassword.
  ///
  /// In en, this message translates to:
  /// **'Two-step verification password'**
  String get twoStepPassword;

  /// No description provided for @registrationTitle.
  ///
  /// In en, this message translates to:
  /// **'Complete registration'**
  String get registrationTitle;

  /// No description provided for @verifyOtherDevice.
  ///
  /// In en, this message translates to:
  /// **'Confirm on another device'**
  String get verifyOtherDevice;

  /// No description provided for @starting.
  ///
  /// In en, this message translates to:
  /// **'Starting…'**
  String get starting;

  /// No description provided for @awaitingCode.
  ///
  /// In en, this message translates to:
  /// **'Enter the code sent by Telegram'**
  String get awaitingCode;

  /// No description provided for @loginGenericError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get loginGenericError;

  /// No description provided for @savedLocally.
  ///
  /// In en, this message translates to:
  /// **'Saved on this device.'**
  String get savedLocally;

  /// No description provided for @translationSection.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get translationSection;

  /// No description provided for @mediaSection.
  ///
  /// In en, this message translates to:
  /// **'Media'**
  String get mediaSection;

  /// No description provided for @targetLanguageLabel.
  ///
  /// In en, this message translates to:
  /// **'Default target language'**
  String get targetLanguageLabel;

  /// No description provided for @targetLanguageHint.
  ///
  /// In en, this message translates to:
  /// **'Can be changed for each chat.'**
  String get targetLanguageHint;

  /// No description provided for @sendDirectly.
  ///
  /// In en, this message translates to:
  /// **'Send translations directly'**
  String get sendDirectly;

  /// No description provided for @sendDirectlyHint.
  ///
  /// In en, this message translates to:
  /// **'When off, translations are shown for review before sending.'**
  String get sendDirectlyHint;

  /// No description provided for @autoIncoming.
  ///
  /// In en, this message translates to:
  /// **'Automatically translate incoming messages'**
  String get autoIncoming;

  /// No description provided for @autoIncomingHint.
  ///
  /// In en, this message translates to:
  /// **'Applies only to new messages in this chat.'**
  String get autoIncomingHint;

  /// No description provided for @autoplayVideo.
  ///
  /// In en, this message translates to:
  /// **'Autoplay videos'**
  String get autoplayVideo;

  /// No description provided for @autoplayVideoHint.
  ///
  /// In en, this message translates to:
  /// **'Play videos automatically when they are visible in the chat.'**
  String get autoplayVideoHint;

  /// No description provided for @autoDownloadWifi.
  ///
  /// In en, this message translates to:
  /// **'Auto-download media on Wi-Fi'**
  String get autoDownloadWifi;

  /// No description provided for @autoDownloadWifiHint.
  ///
  /// In en, this message translates to:
  /// **'Downloads media up to 10 MB per item. Manual download is always available.'**
  String get autoDownloadWifiHint;

  /// No description provided for @autoDownloadCellular.
  ///
  /// In en, this message translates to:
  /// **'Auto-download media on mobile data'**
  String get autoDownloadCellular;

  /// No description provided for @autoDownloadCellularHint.
  ///
  /// In en, this message translates to:
  /// **'Keep disabled to avoid unexpected mobile data usage.'**
  String get autoDownloadCellularHint;

  /// No description provided for @autoDownloadLimit.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi auto-download limit'**
  String get autoDownloadLimit;

  /// No description provided for @autoDownloadLimitHint.
  ///
  /// In en, this message translates to:
  /// **'The maximum size per item when Wi-Fi auto-download is enabled.'**
  String get autoDownloadLimitHint;

  /// No description provided for @saveSettings.
  ///
  /// In en, this message translates to:
  /// **'Save settings'**
  String get saveSettings;

  /// No description provided for @settingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Settings saved on this device.'**
  String get settingsSaved;

  /// No description provided for @settingsSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save settings.'**
  String get settingsSaveFailed;

  /// No description provided for @subscriptionSection.
  ///
  /// In en, this message translates to:
  /// **'Subscription'**
  String get subscriptionSection;

  /// No description provided for @replyMessage.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get replyMessage;

  /// No description provided for @translateMessage.
  ///
  /// In en, this message translates to:
  /// **'Translate'**
  String get translateMessage;

  /// No description provided for @copyMessage.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copyMessage;

  /// No description provided for @editMessage.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editMessage;

  /// No description provided for @forwardMessage.
  ///
  /// In en, this message translates to:
  /// **'Forward'**
  String get forwardMessage;

  /// No description provided for @deleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteMessage;

  /// No description provided for @pinMessage.
  ///
  /// In en, this message translates to:
  /// **'Pin message'**
  String get pinMessage;

  /// No description provided for @unpinMessage.
  ///
  /// In en, this message translates to:
  /// **'Unpin message'**
  String get unpinMessage;

  /// No description provided for @messageActions.
  ///
  /// In en, this message translates to:
  /// **'Message actions'**
  String get messageActions;

  /// No description provided for @reactMessage.
  ///
  /// In en, this message translates to:
  /// **'React'**
  String get reactMessage;

  /// No description provided for @sendMessage.
  ///
  /// In en, this message translates to:
  /// **'Send message'**
  String get sendMessage;

  /// No description provided for @sendMessagesDisabledByAdmins.
  ///
  /// In en, this message translates to:
  /// **'Sending messages is disabled by the group administrators.'**
  String get sendMessagesDisabledByAdmins;

  /// No description provided for @voiceTranslation.
  ///
  /// In en, this message translates to:
  /// **'Voice translation'**
  String get voiceTranslation;

  /// No description provided for @privateChatType.
  ///
  /// In en, this message translates to:
  /// **'Private chat'**
  String get privateChatType;

  /// No description provided for @basicGroupType.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get basicGroupType;

  /// No description provided for @supergroupType.
  ///
  /// In en, this message translates to:
  /// **'Supergroup'**
  String get supergroupType;

  /// No description provided for @channelType.
  ///
  /// In en, this message translates to:
  /// **'Channel'**
  String get channelType;

  /// No description provided for @buyPackage.
  ///
  /// In en, this message translates to:
  /// **'Buy a plan'**
  String get buyPackage;

  /// No description provided for @supportRefund.
  ///
  /// In en, this message translates to:
  /// **'Support and refunds'**
  String get supportRefund;

  /// No description provided for @refundPolicy.
  ///
  /// In en, this message translates to:
  /// **'Refund requests are reviewed manually and are not automatically approved.'**
  String get refundPolicy;

  /// No description provided for @contactTelegram.
  ///
  /// In en, this message translates to:
  /// **'Contact via Telegram'**
  String get contactTelegram;

  /// No description provided for @contactEmail.
  ///
  /// In en, this message translates to:
  /// **'Contact via email'**
  String get contactEmail;

  /// No description provided for @openAppFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the requested app.'**
  String get openAppFailed;

  /// No description provided for @subscriptionNotLoaded.
  ///
  /// In en, this message translates to:
  /// **'Subscription not loaded'**
  String get subscriptionNotLoaded;

  /// No description provided for @backendSessionStatus.
  ///
  /// In en, this message translates to:
  /// **'Status appears after the backend session is active.'**
  String get backendSessionStatus;

  /// No description provided for @paymentWaitingCapacity.
  ///
  /// In en, this message translates to:
  /// **'Payment complete • waiting for capacity'**
  String get paymentWaitingCapacity;

  /// No description provided for @activePlan.
  ///
  /// In en, this message translates to:
  /// **'Active plan: {plan}'**
  String activePlan(String plan);

  /// No description provided for @noActiveEntitlement.
  ///
  /// In en, this message translates to:
  /// **'No active subscription.'**
  String get noActiveEntitlement;

  /// No description provided for @paymentQueuePosition.
  ///
  /// In en, this message translates to:
  /// **'Payment queue position: {position}'**
  String paymentQueuePosition(Object position);

  /// No description provided for @quotaTypesAvailable.
  ///
  /// In en, this message translates to:
  /// **'{count} quota types available'**
  String quotaTypesAvailable(Object count);

  /// No description provided for @queuedPlans.
  ///
  /// In en, this message translates to:
  /// **'Queued plans: {count}'**
  String queuedPlans(Object count);

  /// No description provided for @refreshStatus.
  ///
  /// In en, this message translates to:
  /// **'Refresh status'**
  String get refreshStatus;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get fieldRequired;

  /// No description provided for @paymentOptionsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Payment options could not be loaded. Try again later.'**
  String get paymentOptionsUnavailable;

  /// No description provided for @paymentRoutesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No verified asset and network combinations are available.'**
  String get paymentRoutesUnavailable;

  /// No description provided for @selectPlan.
  ///
  /// In en, this message translates to:
  /// **'Select a plan'**
  String get selectPlan;

  /// No description provided for @plan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get plan;

  /// No description provided for @assetAndNetwork.
  ///
  /// In en, this message translates to:
  /// **'Asset and network'**
  String get assetAndNetwork;

  /// No description provided for @network.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get network;

  /// No description provided for @asset.
  ///
  /// In en, this message translates to:
  /// **'Asset'**
  String get asset;

  /// No description provided for @verifiedInvoiceOnly.
  ///
  /// In en, this message translates to:
  /// **'Final crypto amount, fees, destination address, and exchange rate come from the verified backend invoice.'**
  String get verifiedInvoiceOnly;

  /// No description provided for @creatingInvoice.
  ///
  /// In en, this message translates to:
  /// **'Creating invoice…'**
  String get creatingInvoice;

  /// No description provided for @createInvoice.
  ///
  /// In en, this message translates to:
  /// **'Create invoice'**
  String get createInvoice;

  /// No description provided for @invoiceReady.
  ///
  /// In en, this message translates to:
  /// **'Invoice ready'**
  String get invoiceReady;

  /// No description provided for @amountReceived.
  ///
  /// In en, this message translates to:
  /// **'Amount received'**
  String get amountReceived;

  /// No description provided for @networkFee.
  ///
  /// In en, this message translates to:
  /// **'Network fee'**
  String get networkFee;

  /// No description provided for @finalTransferAmount.
  ///
  /// In en, this message translates to:
  /// **'Final transfer amount'**
  String get finalTransferAmount;

  /// No description provided for @destinationAddress.
  ///
  /// In en, this message translates to:
  /// **'Destination address'**
  String get destinationAddress;

  /// No description provided for @tokenContract.
  ///
  /// In en, this message translates to:
  /// **'Token contract / asset identifier'**
  String get tokenContract;

  /// No description provided for @invoiceValid30Minutes.
  ///
  /// In en, this message translates to:
  /// **'Invoice is valid for 30 minutes'**
  String get invoiceValid30Minutes;

  /// No description provided for @remainingTime.
  ///
  /// In en, this message translates to:
  /// **'Time remaining: {time}'**
  String remainingTime(String time);

  /// No description provided for @expiredInvoiceReconcile.
  ///
  /// In en, this message translates to:
  /// **'Invoice expired — valid payments are still reconciled.'**
  String get expiredInvoiceReconcile;

  /// No description provided for @sendOnlyListedNetwork.
  ///
  /// In en, this message translates to:
  /// **'Send only the listed asset on the listed network. The plan activates after the backend verifies the final COMPLETE status.'**
  String get sendOnlyListedNetwork;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @paymentRequestConflict.
  ///
  /// In en, this message translates to:
  /// **'Invoice request conflicted. Refresh before trying again.'**
  String get paymentRequestConflict;

  /// No description provided for @invoiceCreationFailed.
  ///
  /// In en, this message translates to:
  /// **'Invoice could not be created safely. Please try again.'**
  String get invoiceCreationFailed;

  /// No description provided for @noInvoices.
  ///
  /// In en, this message translates to:
  /// **'No invoices yet.'**
  String get noInvoices;

  /// No description provided for @invoiceStatus.
  ///
  /// In en, this message translates to:
  /// **'Status: {status}'**
  String invoiceStatus(String status);

  /// No description provided for @invoicePending.
  ///
  /// In en, this message translates to:
  /// **'Awaiting payment'**
  String get invoicePending;

  /// No description provided for @invoiceExpired.
  ///
  /// In en, this message translates to:
  /// **'Invoice expired'**
  String get invoiceExpired;

  /// No description provided for @ownerManualReview.
  ///
  /// In en, this message translates to:
  /// **'Owner manual review'**
  String get ownerManualReview;

  /// No description provided for @verificationFailed.
  ///
  /// In en, this message translates to:
  /// **'Verification failed'**
  String get verificationFailed;

  /// No description provided for @invoiceCountdownExpired.
  ///
  /// In en, this message translates to:
  /// **'Invoice expired — valid payments are still reconciled.'**
  String get invoiceCountdownExpired;

  /// No description provided for @waitingPosition.
  ///
  /// In en, this message translates to:
  /// **'Payment COMPLETE • waiting for capacity (position {position})'**
  String waitingPosition(Object position);

  /// No description provided for @transactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions: {hashes}'**
  String transactions(String hashes);

  /// No description provided for @planDurationSummary.
  ///
  /// In en, this message translates to:
  /// **'{days} days • {characters} characters • {minutes} STT minutes'**
  String planDurationSummary(Object days, Object characters, Object minutes);

  /// No description provided for @disconnectDeviceTitle.
  ///
  /// In en, this message translates to:
  /// **'Disconnect this account from this device?'**
  String get disconnectDeviceTitle;

  /// No description provided for @disconnectDeviceDescription.
  ///
  /// In en, this message translates to:
  /// **'This signs you out of Crossgram and removes the local chat copy and temporary files from this device. Cloud chats, invoices, and payment history remain in your accounts. You will need to sign in again to use the app.'**
  String get disconnectDeviceDescription;

  /// No description provided for @accountDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Account disconnected.'**
  String get accountDisconnected;

  /// No description provided for @disconnectIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Sign-out is not finished. {code}'**
  String disconnectIncomplete(String code);

  /// No description provided for @disconnecting.
  ///
  /// In en, this message translates to:
  /// **'Signing out and cleaning this device…'**
  String get disconnecting;

  /// No description provided for @disconnectAndDeleteLocalData.
  ///
  /// In en, this message translates to:
  /// **'Sign out and clear this device'**
  String get disconnectAndDeleteLocalData;

  /// No description provided for @disconnectBackendFailed.
  ///
  /// In en, this message translates to:
  /// **'Crossgram could not confirm sign-out. Check your internet connection and try again.'**
  String get disconnectBackendFailed;

  /// No description provided for @disconnectTelegramCleanupFailed.
  ///
  /// In en, this message translates to:
  /// **'Some Telegram data could not be removed from this device. Try again before signing in with another account.'**
  String get disconnectTelegramCleanupFailed;

  /// No description provided for @disconnectSecretCleanupFailed.
  ///
  /// In en, this message translates to:
  /// **'Some account data could not be removed from this device. Try again.'**
  String get disconnectSecretCleanupFailed;

  /// No description provided for @disconnectGenericFailed.
  ///
  /// In en, this message translates to:
  /// **'Sign-out did not finish. Please try again.'**
  String get disconnectGenericFailed;

  /// No description provided for @deleteMessagePrompt.
  ///
  /// In en, this message translates to:
  /// **'Delete message?'**
  String get deleteMessagePrompt;

  /// No description provided for @deleteMessageExplanation.
  ///
  /// In en, this message translates to:
  /// **'Choose whether to delete this message only for this account or for everyone if Telegram allows it.'**
  String get deleteMessageExplanation;

  /// No description provided for @deleteForMe.
  ///
  /// In en, this message translates to:
  /// **'Delete for me'**
  String get deleteForMe;

  /// No description provided for @deleteForEveryone.
  ///
  /// In en, this message translates to:
  /// **'Delete for everyone'**
  String get deleteForEveryone;

  /// No description provided for @forwardTo.
  ///
  /// In en, this message translates to:
  /// **'Forward to'**
  String get forwardTo;

  /// No description provided for @noForwardTargets.
  ///
  /// In en, this message translates to:
  /// **'No other chats are available.'**
  String get noForwardTargets;

  /// No description provided for @microphoneStartFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not start the microphone.'**
  String get microphoneStartFailed;

  /// No description provided for @recordingActiveNotice.
  ///
  /// In en, this message translates to:
  /// **'Recording is active. Audio stays in memory until it is processed.'**
  String get recordingActiveNotice;

  /// No description provided for @voiceNoteRecordingNotice.
  ///
  /// In en, this message translates to:
  /// **'The recording stays on this device until you send it to Telegram or cancel.'**
  String get voiceNoteRecordingNotice;

  /// No description provided for @cancelRecording.
  ///
  /// In en, this message translates to:
  /// **'Cancel recording'**
  String get cancelRecording;

  /// No description provided for @finishRecording.
  ///
  /// In en, this message translates to:
  /// **'Finish recording'**
  String get finishRecording;

  /// No description provided for @translationPreview.
  ///
  /// In en, this message translates to:
  /// **'Translation preview'**
  String get translationPreview;

  /// No description provided for @textToSend.
  ///
  /// In en, this message translates to:
  /// **'Text to send'**
  String get textToSend;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @operationFailed.
  ///
  /// In en, this message translates to:
  /// **'The operation failed. Please try again.'**
  String get operationFailed;

  /// No description provided for @telegramActionNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Telegram does not allow this action in this chat.'**
  String get telegramActionNotAllowed;

  /// No description provided for @cancelUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'Cancellation could not be confirmed.'**
  String get cancelUnconfirmed;

  /// No description provided for @messageStatusSending.
  ///
  /// In en, this message translates to:
  /// **'Sending'**
  String get messageStatusSending;

  /// No description provided for @messageStatusSent.
  ///
  /// In en, this message translates to:
  /// **'Sent by Telegram'**
  String get messageStatusSent;

  /// No description provided for @messageStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Telegram could not send this message'**
  String get messageStatusFailed;

  /// No description provided for @messageStatusRead.
  ///
  /// In en, this message translates to:
  /// **'Read by Telegram'**
  String get messageStatusRead;

  /// No description provided for @messageSent.
  ///
  /// In en, this message translates to:
  /// **'Message sent.'**
  String get messageSent;

  /// No description provided for @messageNotSent.
  ///
  /// In en, this message translates to:
  /// **'Telegram confirmed the message was not sent.'**
  String get messageNotSent;

  /// No description provided for @sendStatusUnknown.
  ///
  /// In en, this message translates to:
  /// **'Send status is unknown. The message was not sent again automatically.'**
  String get sendStatusUnknown;

  /// No description provided for @translationSent.
  ///
  /// In en, this message translates to:
  /// **'Translation sent.'**
  String get translationSent;

  /// No description provided for @doNotRetryUnknownSend.
  ///
  /// In en, this message translates to:
  /// **'Send status is unknown. Do not retry until it is reconciled.'**
  String get doNotRetryUnknownSend;

  /// No description provided for @translationFailed.
  ///
  /// In en, this message translates to:
  /// **'Translation failed.'**
  String get translationFailed;

  /// No description provided for @voiceSentAsText.
  ///
  /// In en, this message translates to:
  /// **'Voice translation sent as text.'**
  String get voiceSentAsText;

  /// No description provided for @voiceSendNotRetried.
  ///
  /// In en, this message translates to:
  /// **'Send status is unknown. The voice translation was not sent again.'**
  String get voiceSendNotRetried;

  /// No description provided for @voiceSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Voice translation could not be sent.'**
  String get voiceSendFailed;

  /// No description provided for @telegramConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected to Telegram'**
  String get telegramConnected;

  /// No description provided for @telegramConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting to Telegram…'**
  String get telegramConnecting;

  /// No description provided for @telegramOffline.
  ///
  /// In en, this message translates to:
  /// **'Telegram offline'**
  String get telegramOffline;

  /// No description provided for @telegramDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Telegram disconnected'**
  String get telegramDisconnected;

  /// No description provided for @attachMedia.
  ///
  /// In en, this message translates to:
  /// **'Attach media'**
  String get attachMedia;

  /// No description provided for @downloadMedia.
  ///
  /// In en, this message translates to:
  /// **'Download media'**
  String get downloadMedia;

  /// No description provided for @openMedia.
  ///
  /// In en, this message translates to:
  /// **'Open media'**
  String get openMedia;

  /// No description provided for @downloadingMedia.
  ///
  /// In en, this message translates to:
  /// **'Downloading media…'**
  String get downloadingMedia;

  /// No description provided for @selectMessage.
  ///
  /// In en, this message translates to:
  /// **'Select message'**
  String get selectMessage;

  /// Number of selected Telegram messages
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String selectedMessagesCount(int count);

  /// No description provided for @copySelectedMessages.
  ///
  /// In en, this message translates to:
  /// **'Copy selected messages'**
  String get copySelectedMessages;

  /// No description provided for @deleteSelectedMessages.
  ///
  /// In en, this message translates to:
  /// **'Delete selected messages'**
  String get deleteSelectedMessages;

  /// No description provided for @deleteSelectedMessagesPrompt.
  ///
  /// In en, this message translates to:
  /// **'Delete selected messages?'**
  String get deleteSelectedMessagesPrompt;

  /// No description provided for @cancelSelection.
  ///
  /// In en, this message translates to:
  /// **'Cancel selection'**
  String get cancelSelection;

  /// No description provided for @savedMessages.
  ///
  /// In en, this message translates to:
  /// **'Saved Messages'**
  String get savedMessages;

  /// No description provided for @presenceOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get presenceOnline;

  /// No description provided for @activityTyping.
  ///
  /// In en, this message translates to:
  /// **'typing…'**
  String get activityTyping;

  /// No description provided for @activityRecordingVoiceNote.
  ///
  /// In en, this message translates to:
  /// **'recording a voice message…'**
  String get activityRecordingVoiceNote;

  /// No description provided for @presenceOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get presenceOffline;

  /// No description provided for @presenceRecently.
  ///
  /// In en, this message translates to:
  /// **'Last seen recently'**
  String get presenceRecently;

  /// No description provided for @presenceLastWeek.
  ///
  /// In en, this message translates to:
  /// **'Last seen within a week'**
  String get presenceLastWeek;

  /// No description provided for @presenceLastMonth.
  ///
  /// In en, this message translates to:
  /// **'Last seen within a month'**
  String get presenceLastMonth;

  /// No description provided for @presenceLastSeenAt.
  ///
  /// In en, this message translates to:
  /// **'Last seen {time}'**
  String presenceLastSeenAt(String time);

  /// No description provided for @groupMemberCount.
  ///
  /// In en, this message translates to:
  /// **'{count} members'**
  String groupMemberCount(int count);

  /// No description provided for @selectCountry.
  ///
  /// In en, this message translates to:
  /// **'Select country'**
  String get selectCountry;

  /// No description provided for @searchCountry.
  ///
  /// In en, this message translates to:
  /// **'Search country'**
  String get searchCountry;

  /// No description provided for @phoneNumberHint.
  ///
  /// In en, this message translates to:
  /// **'Choose your country code and enter your number'**
  String get phoneNumberHint;

  /// No description provided for @phoneNumberHelp.
  ///
  /// In en, this message translates to:
  /// **'Select your country, then enter your number without the country code. You can also paste a full number starting with +.'**
  String get phoneNumberHelp;

  /// No description provided for @qrScanInstruction.
  ///
  /// In en, this message translates to:
  /// **'Scan this QR code with Telegram on a device that is already logged in.'**
  String get qrScanInstruction;

  /// No description provided for @usePhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Use phone number'**
  String get usePhoneNumber;

  /// No description provided for @invalidPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number for the selected country.'**
  String get invalidPhoneNumber;

  /// No description provided for @cancelQrLoginTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel QR sign-in?'**
  String get cancelQrLoginTitle;

  /// No description provided for @cancelQrLoginDescription.
  ///
  /// In en, this message translates to:
  /// **'This cancels the current QR sign-in. Telegram must end the TDLib session to switch to phone login, which clears local Telegram data for this session. Continue?'**
  String get cancelQrLoginDescription;

  /// No description provided for @chatListLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the chat list.'**
  String get chatListLoadFailed;

  /// No description provided for @telegramSessionRecoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Reconnect your Telegram account'**
  String get telegramSessionRecoveryTitle;

  /// No description provided for @telegramSessionRecoveryMessage.
  ///
  /// In en, this message translates to:
  /// **'Crossgram cannot open the Telegram session on this device. Your cloud chats remain in your Telegram account. You can set up a fresh session here; the local chat copy and temporary files on this device will be removed. Your Telegram account will not be deleted.'**
  String get telegramSessionRecoveryMessage;

  /// No description provided for @telegramSessionRecoveryConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Crossgram will remove the Telegram copy stored on this device and prepare a new session. You will need to sign in to Telegram again. Your account and cloud chats will not be deleted.'**
  String get telegramSessionRecoveryConfirmation;

  /// No description provided for @telegramSessionRecoveryFailed.
  ///
  /// In en, this message translates to:
  /// **'Crossgram could not prepare a new session. Close any other Crossgram windows, then try again.'**
  String get telegramSessionRecoveryFailed;

  /// No description provided for @reconnectTelegram.
  ///
  /// In en, this message translates to:
  /// **'Reconnect Telegram'**
  String get reconnectTelegram;

  /// No description provided for @runtimeCouldNotStart.
  ///
  /// In en, this message translates to:
  /// **'The app could not start. Check the app configuration and try again.'**
  String get runtimeCouldNotStart;

  /// No description provided for @archiveChat.
  ///
  /// In en, this message translates to:
  /// **'Archive chat'**
  String get archiveChat;

  /// No description provided for @unarchiveChat.
  ///
  /// In en, this message translates to:
  /// **'Move to chats'**
  String get unarchiveChat;

  /// No description provided for @pinChat.
  ///
  /// In en, this message translates to:
  /// **'Pin chat'**
  String get pinChat;

  /// No description provided for @unpinChat.
  ///
  /// In en, this message translates to:
  /// **'Unpin chat'**
  String get unpinChat;

  /// No description provided for @markChatUnread.
  ///
  /// In en, this message translates to:
  /// **'Mark as unread'**
  String get markChatUnread;

  /// No description provided for @markChatRead.
  ///
  /// In en, this message translates to:
  /// **'Mark as read'**
  String get markChatRead;

  /// No description provided for @chatActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update the chat. Try again.'**
  String get chatActionFailed;

  /// No description provided for @muteChat.
  ///
  /// In en, this message translates to:
  /// **'Mute chat'**
  String get muteChat;

  /// No description provided for @unmuteChat.
  ///
  /// In en, this message translates to:
  /// **'Unmute chat'**
  String get unmuteChat;

  /// No description provided for @clearChatHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear chat history'**
  String get clearChatHistory;

  /// No description provided for @clearChatHistoryExplanation.
  ///
  /// In en, this message translates to:
  /// **'Clear this chat\'s history from your Telegram account? This cannot be undone.'**
  String get clearChatHistoryExplanation;

  /// No description provided for @leaveChat.
  ///
  /// In en, this message translates to:
  /// **'Leave chat'**
  String get leaveChat;

  /// No description provided for @leaveChatTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave this chat?'**
  String get leaveChatTitle;

  /// No description provided for @leaveChatExplanation.
  ///
  /// In en, this message translates to:
  /// **'You will leave this group or channel and may need an invite to return.'**
  String get leaveChatExplanation;

  /// No description provided for @joinChat.
  ///
  /// In en, this message translates to:
  /// **'Join chat'**
  String get joinChat;

  /// No description provided for @uploadingMedia.
  ///
  /// In en, this message translates to:
  /// **'Uploading media'**
  String get uploadingMedia;

  /// No description provided for @playAudio.
  ///
  /// In en, this message translates to:
  /// **'Play audio'**
  String get playAudio;

  /// No description provided for @pauseAudio.
  ///
  /// In en, this message translates to:
  /// **'Pause audio'**
  String get pauseAudio;

  /// No description provided for @mediaPlaybackUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Media playback unavailable'**
  String get mediaPlaybackUnavailable;

  /// No description provided for @createChatFolder.
  ///
  /// In en, this message translates to:
  /// **'Create chat folder'**
  String get createChatFolder;

  /// No description provided for @chatFolderName.
  ///
  /// In en, this message translates to:
  /// **'Folder name'**
  String get chatFolderName;

  /// No description provided for @deleteChatFolder.
  ///
  /// In en, this message translates to:
  /// **'Delete chat folder'**
  String get deleteChatFolder;

  /// No description provided for @deleteChatFolderExplanation.
  ///
  /// In en, this message translates to:
  /// **'This folder will be deleted. The chats in your account will remain.'**
  String get deleteChatFolderExplanation;

  /// No description provided for @addToChatFolder.
  ///
  /// In en, this message translates to:
  /// **'Add to folder'**
  String get addToChatFolder;

  /// No description provided for @removeFromChatFolder.
  ///
  /// In en, this message translates to:
  /// **'Remove from folder'**
  String get removeFromChatFolder;

  /// No description provided for @camera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get camera;

  /// No description provided for @cameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No camera is available on this device.'**
  String get cameraUnavailable;

  /// No description provided for @cameraCaptureFailed.
  ///
  /// In en, this message translates to:
  /// **'Media capture failed. Check camera and microphone permissions.'**
  String get cameraCaptureFailed;

  /// No description provided for @capturePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get capturePhoto;

  /// No description provided for @recordVideoNote.
  ///
  /// In en, this message translates to:
  /// **'Record video note'**
  String get recordVideoNote;

  /// No description provided for @stopRecording.
  ///
  /// In en, this message translates to:
  /// **'Stop recording'**
  String get stopRecording;

  /// No description provided for @recordingVideoNote.
  ///
  /// In en, this message translates to:
  /// **'Recording'**
  String get recordingVideoNote;

  /// No description provided for @sendingMediaQueueItem.
  ///
  /// In en, this message translates to:
  /// **'Sending media {current} of {total}'**
  String sendingMediaQueueItem(int current, int total);

  /// No description provided for @mediaAlbumSent.
  ///
  /// In en, this message translates to:
  /// **'Media album sent'**
  String get mediaAlbumSent;

  /// No description provided for @searchChatsSection.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get searchChatsSection;

  /// No description provided for @searchContactsSection.
  ///
  /// In en, this message translates to:
  /// **'Contacts'**
  String get searchContactsSection;

  /// No description provided for @searchMessagesSection.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get searchMessagesSection;

  /// No description provided for @profileMedia.
  ///
  /// In en, this message translates to:
  /// **'Media'**
  String get profileMedia;

  /// No description provided for @aboutSection.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutSection;

  /// No description provided for @developedBySanovabase.
  ///
  /// In en, this message translates to:
  /// **'Developed by Sanovabase'**
  String get developedBySanovabase;

  /// No description provided for @scheduleMessage.
  ///
  /// In en, this message translates to:
  /// **'Schedule message'**
  String get scheduleMessage;

  /// No description provided for @sendWhenOnline.
  ///
  /// In en, this message translates to:
  /// **'Send when online'**
  String get sendWhenOnline;

  /// No description provided for @sendWithoutSound.
  ///
  /// In en, this message translates to:
  /// **'Send without sound'**
  String get sendWithoutSound;

  /// No description provided for @scheduledMessages.
  ///
  /// In en, this message translates to:
  /// **'Scheduled messages'**
  String get scheduledMessages;

  /// No description provided for @cancelScheduledMessage.
  ///
  /// In en, this message translates to:
  /// **'Cancel scheduled message'**
  String get cancelScheduledMessage;

  /// No description provided for @cancelScheduledMessageTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel scheduled message?'**
  String get cancelScheduledMessageTitle;

  /// No description provided for @moreChatActions.
  ///
  /// In en, this message translates to:
  /// **'More chat actions'**
  String get moreChatActions;

  /// No description provided for @telegramFeatures.
  ///
  /// In en, this message translates to:
  /// **'Telegram features'**
  String get telegramFeatures;

  /// No description provided for @forumTopics.
  ///
  /// In en, this message translates to:
  /// **'Forum topics'**
  String get forumTopics;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'ar',
    'de',
    'en',
    'es',
    'fr',
    'id',
    'ja',
    'ko',
    'pt',
    'ru',
    'tr',
    'uk',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.countryCode) {
          case 'CN':
            return AppLocalizationsZhCn();
          case 'HK':
            return AppLocalizationsZhHk();
          case 'TW':
            return AppLocalizationsZhTw();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'id':
      return AppLocalizationsId();
    case 'ja':
      return AppLocalizationsJa();
    case 'ko':
      return AppLocalizationsKo();
    case 'pt':
      return AppLocalizationsPt();
    case 'ru':
      return AppLocalizationsRu();
    case 'tr':
      return AppLocalizationsTr();
    case 'uk':
      return AppLocalizationsUk();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
