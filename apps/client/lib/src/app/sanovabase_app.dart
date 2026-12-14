import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'sanovabase_composition_root.dart';
import 'application_language_controller.dart';
import 'settings_hub_screen.dart';

import 'package:sanovabase_client/src/l10n/app_localizations_context.dart';

import '../core/security/telegram_deep_link_listener.dart';
import '../features/translation/presentation/preferences_screen.dart';
import '../features/payment/presentation/payment_purchase_screen.dart';

import 'package:sanovabase_client/src/features/chat/presentation/chat_list_screen.dart';
import 'package:sanovabase_client/src/features/chat/presentation/composed_chat_screen.dart';
import 'package:sanovabase_client/src/features/chat/presentation/telegram_calls_overlay.dart';
import 'package:sanovabase_client/src/features/chat/presentation/telegram_settings_screen.dart';
import 'package:sanovabase_client/src/features/auth/application/telegram_login_presenter.dart';
import 'package:sanovabase_client/src/features/auth/presentation/telegram_login_screen.dart';
import 'package:sanovabase_client/src/features/auth/application/account_unlink_controller.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_peer_profile_port.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_models.dart';

class SanovabaseApp extends StatefulWidget {
  const SanovabaseApp({
    super.key,
    this.loginPresenter,
    this.accountUnlink,
    this.onUnlinked,
    this.onOpenSettings,
    this.composition,
    this.deepLinkListener,
    this.chatState = const ChatListPresentationState.disconnected(),
    this.applicationLanguage,
  });

  final TelegramLoginPresenter? loginPresenter;
  final AccountUnlinkPort? accountUnlink;
  final VoidCallback? onUnlinked;
  final VoidCallback? onOpenSettings;
  final SanovabaseCompositionRoot? composition;
  final TelegramDeepLinkListener? deepLinkListener;
  final ChatListPresentationState chatState;
  final ApplicationLanguageController? applicationLanguage;

  @override
  State<SanovabaseApp> createState() => _SanovabaseAppState();
}

final class _SanovabaseAppState extends State<SanovabaseApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    widget.deepLinkListener?.start();
    unawaited(_startBackendOnboardingIfNeeded());
  }

  Future<void> _startBackendOnboardingIfNeeded() async {
    final composition = widget.composition;
    final presenter = widget.loginPresenter ?? composition?.loginPresenter;
    if (composition == null || presenter == null) return;
    try {
      if (await composition.secrets.hasBackendSession() ||
          await composition.secrets.wasBackendOnboardingPrompted()) {
        return;
      }
    } on Object {
      // A secure-storage issue must not prevent ordinary Telegram chat use.
      return;
    }
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _openLogin(
        context,
        presenter,
        startImmediately: true,
        onRouteClosed: () async {
          try {
            await composition.secrets.markBackendOnboardingPrompted();
          } on Object {
            // A failed marker write must not block ordinary chat use.
          }
        },
        onAuthenticated: () async {
          try {
            await composition.runtime.refreshBackendMetadata();
          } on Object {
            // Chat stays available if backend metadata is temporarily offline.
          }
        },
      );
    });
  }

  @override
  void dispose() {
    unawaited(widget.deepLinkListener?.stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final composedLoginPresenter =
        widget.loginPresenter ?? widget.composition?.loginPresenter;
    final composedAccountUnlink =
        widget.accountUnlink ?? widget.composition?.accountUnlink;
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Crossgram',
      debugShowCheckedModeBanner: false,
      locale: widget.applicationLanguage?.locale ?? const Locale('en'),
      supportedLocales: ApplicationLanguageController.supportedLocales,
      localizationsDelegates: sanovabaseLocalizationsDelegates,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2AABEE),
          brightness: Brightness.light,
          surface: const Color(0xFFF4F4F4),
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F4F4),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF4F4F4),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          foregroundColor: Color(0xFF303030),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Color(0xFFE7E7E7),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(22)),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(22)),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(22)),
            borderSide: BorderSide(color: Color(0xFF2AABEE), width: 1.2),
          ),
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2AABEE),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: ThemeMode.system,
      builder: (context, child) {
        final composition = widget.composition;
        if (composition == null || child == null) {
          return child ?? const SizedBox.shrink();
        }
        return Stack(
          fit: StackFit.expand,
          children: [
            child,
            TelegramCallsOverlay(coordinator: composition.calls),
          ],
        );
      },
      home: Builder(
        builder: (context) {
          final runtime = widget.composition?.runtime;
          if (runtime == null) {
            return _chatList(
              context,
              state: widget.chatState,
              loginPresenter: composedLoginPresenter,
              accountUnlink: composedAccountUnlink,
              onConnectBackend: composedLoginPresenter == null
                  ? null
                  : () => _openLogin(
                      context,
                      composedLoginPresenter,
                      onAuthenticated: null,
                    ),
              onOpenSettings: widget.onOpenSettings,
            );
          }
          return AnimatedBuilder(
            animation: runtime,
            builder: (context, _) => _chatList(
              context,
              state: runtime.presentationState,
              loginPresenter: composedLoginPresenter,
              accountUnlink: composedAccountUnlink,
              onConnectBackend: composedLoginPresenter == null
                  ? null
                  : () => _openLogin(
                      context,
                      composedLoginPresenter,
                      onAuthenticated: () async {
                        try {
                          await runtime.refreshBackendMetadata();
                        } on Object {
                          // The connected shell remains available and exposes
                          // explicit refresh controls for transient failures.
                        }
                      },
                    ),
              onOpenSettings:
                  widget.onOpenSettings ??
                  () => _openSettingsHub(
                    context,
                    state: runtime.presentationState,
                  ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openSettingsHub(
    BuildContext context, {
    required ChatListPresentationState state,
  }) async {
    final composition = widget.composition;
    if (composition == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SettingsHubScreen(
          telegramSettingsBuilder: (_) => TelegramSettingsScreen(
            account: state.account,
            connectionState: state.connectionState,
          ),
          applicationSettingsBuilder: (_) => PreferencesScreen(
            preferences: composition.preferences,
            applicationLanguage: widget.applicationLanguage,
            subscription: state.subscription,
            onRefreshSubscription: composition.runtime.refreshSubscription,
            onSave: composition.persistPreferences,
            onOpenSupportTelegram: composition.openSupportTelegram,
            onOpenSupportEmail: composition.openSupportEmail,
            onOpenPaymentPurchase: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PaymentPurchaseScreen(
                  loadOptions: composition.loadPaymentOptions,
                  issueInvoice: composition.issuePaymentInvoice,
                  onIssued: composition.runtime.refreshBackendMetadata,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _chatList(
    BuildContext context, {
    required ChatListPresentationState state,
    required TelegramLoginPresenter? loginPresenter,
    required AccountUnlinkPort? accountUnlink,
    required VoidCallback? onConnectBackend,
    required VoidCallback? onOpenSettings,
  }) => ChatListScreen(
    state: state,
    accountUnlink: accountUnlink,
    onConnectBackend: onConnectBackend,
    onOpenSettings: onOpenSettings,
    onUnlinked: widget.onUnlinked,
    onLoadMoreChats: widget.composition == null
        ? null
        : () => unawaited(widget.composition!.runtime.loadMoreChats()),
    onSearchChats: widget.composition == null
        ? null
        : (query) => unawaited(widget.composition!.runtime.searchChats(query)),
    onSearchFilterChanged: widget.composition?.runtime.setSearchFilter,
    onSearchChatTypeChanged: widget.composition?.runtime.setSearchChatType,
    onSearchDateRangeChanged: widget.composition?.runtime.setSearchDateRange,
    onSearchSenderChanged: widget.composition == null
        ? null
        : (query) async {
            if (query == null || query.trim().isEmpty) {
              widget.composition!.runtime.setSearchSenderUserId(null);
              return null;
            }
            final raw = query.trim();
            final numeric = int.tryParse(raw.replaceFirst(RegExp(r'^@'), ''));
            int? userId = numeric != null && numeric > 0 ? numeric : null;
            final client = widget.composition!.telegramClient;
            if (userId == null && client is TelegramPeerProfilePort) {
              try {
                final profile = await (client as TelegramPeerProfilePort)
                    .getPeerProfile(username: raw);
                userId = profile.kind == TelegramPeerProfileKind.user
                    ? profile.peerId
                    : null;
              } on Object {
                userId = null;
              }
            }
            widget.composition!.runtime.setSearchSenderUserId(userId);
            return userId;
          },
    onLoadMoreSearchResults: widget.composition == null
        ? null
        : () => unawaited(widget.composition!.runtime.loadMoreSearchResults()),
    onCreateFolder: widget.composition?.runtime.createChatFolder,
    onLoadFolder: widget.composition?.runtime.loadChatFolder,
    onDeleteFolder: widget.composition?.runtime.deleteChatFolder,
    onAddChatToFolder: widget.composition == null
        ? null
        : (thread, folderId) => widget.composition!.runtime.addChatToFolder(
            chatId: thread.summary.chatId,
            folderId: folderId,
          ),
    onRemoveChatFromFolder: widget.composition == null
        ? null
        : (thread, folderId) =>
              widget.composition!.runtime.removeChatFromFolder(
                chatId: thread.summary.chatId,
                folderId: folderId,
              ),
    onChatListAction: widget.composition == null
        ? null
        : (thread, action) async {
            final runtime = widget.composition!.runtime;
            switch (action) {
              case TelegramChatListAction.archive:
                await runtime.setChatArchived(
                  chatId: thread.summary.chatId,
                  archived: true,
                );
              case TelegramChatListAction.unarchive:
                await runtime.setChatArchived(
                  chatId: thread.summary.chatId,
                  archived: false,
                );
              case TelegramChatListAction.pin:
                await runtime.setChatPinned(
                  chatId: thread.summary.chatId,
                  pinned: true,
                );
              case TelegramChatListAction.unpin:
                await runtime.setChatPinned(
                  chatId: thread.summary.chatId,
                  pinned: false,
                );
              case TelegramChatListAction.markUnread:
                await runtime.setChatMarkedUnread(
                  chatId: thread.summary.chatId,
                  unread: true,
                );
              case TelegramChatListAction.markRead:
                await runtime.setChatMarkedUnread(
                  chatId: thread.summary.chatId,
                  unread: false,
                );
              case TelegramChatListAction.mute:
                await runtime.setChatMuted(
                  chatId: thread.summary.chatId,
                  muted: true,
                );
              case TelegramChatListAction.unmute:
                await runtime.setChatMuted(
                  chatId: thread.summary.chatId,
                  muted: false,
                );
              case TelegramChatListAction.clearHistory:
                await runtime.clearChatHistory(chatId: thread.summary.chatId);
            }
          },
    onRetryLoad: widget.composition?.runtime.retryInitialChatLoad,
    chatBuilder: widget.composition == null
        ? null
        : (context, thread) => ComposedChatScreen(
            initialThread: thread,
            composition: widget.composition!,
            runtime: widget.composition!.runtime,
          ),
    onReconnect: loginPresenter == null
        ? null
        : () => _openLogin(context, loginPresenter, onAuthenticated: null),
  );

  void _openLogin(
    BuildContext context,
    TelegramLoginPresenter presenter, {
    required Future<void> Function()? onAuthenticated,
    Future<void> Function()? onRouteClosed,
    bool startImmediately = false,
  }) {
    final navigator = _navigatorKey.currentState ?? Navigator.maybeOf(context);
    final routeResult = navigator?.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => TelegramLoginScreen(
          presenter: presenter,
          onAuthenticated: onAuthenticated,
          startImmediately: startImmediately,
          applicationLanguage: widget.applicationLanguage,
        ),
      ),
    );
    if (routeResult != null && onRouteClosed != null) {
      unawaited(
        routeResult.then((_) => onRouteClosed()).catchError((Object _) {}),
      );
    }
  }
}
