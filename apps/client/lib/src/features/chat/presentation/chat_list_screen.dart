import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../../src/telegram/domain/telegram_models.dart';
import '../../auth/application/account_unlink_controller.dart';
import '../../auth/presentation/account_unlink_dialog.dart';
import '../../payment/infrastructure/backend_payment_api.dart';
import '../../payment/presentation/payment_history_screen.dart';
import '../../subscription/infrastructure/backend_subscription_api.dart';
import '../application/chat_message_reducer.dart';
import '../domain/chat_id.dart';
import 'chat_screen.dart';
import '../../../l10n/app_localizations_context.dart';
import '../../../l10n/generated/app_localizations.dart';

final class ChatThreadPresentation {
  const ChatThreadPresentation({
    required this.summary,
    this.messages = const <LocalMessageState>[],
  });

  final TelegramChatSummary summary;
  final List<LocalMessageState> messages;
}

final class ChatListPresentationState {
  const ChatListPresentationState({
    required this.connectionState,
    this.account,
    this.threads = const <ChatThreadPresentation>[],
    this.subscription,
    this.paymentHistory,
  });

  const ChatListPresentationState.disconnected()
    : this(connectionState: TelegramConnectionState.closed);

  final TelegramConnectionState connectionState;
  final TelegramAccount? account;
  final List<ChatThreadPresentation> threads;
  final SubscriptionOverview? subscription;
  final PaymentHistory? paymentHistory;
}

class ChatListScreen extends StatelessWidget {
  const ChatListScreen({
    super.key,
    this.state = const ChatListPresentationState.disconnected(),
    this.onReconnect,
    this.onConnectBackend,
    this.onOpenSettings,
    this.accountUnlink,
    this.onUnlinked,
    this.chatBuilder,
  });

  final ChatListPresentationState state;
  final VoidCallback? onReconnect;
  final VoidCallback? onConnectBackend;
  final VoidCallback? onOpenSettings;
  final AccountUnlinkPort? accountUnlink;
  final VoidCallback? onUnlinked;
  final Widget Function(BuildContext context, ChatThreadPresentation thread)?
  chatBuilder;

  @override
  Widget build(BuildContext context) {
    final l10n = appLocalizationsOf(context);
    final accountUnavailable = state.account == null;
    final isDisconnected =
        accountUnavailable &&
        (state.connectionState == TelegramConnectionState.closed ||
            state.connectionState == TelegramConnectionState.offline);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.chatListTitle),
        actions: [
          if (state.account != null &&
              state.subscription == null &&
              onConnectBackend != null)
            IconButton(
              onPressed: onConnectBackend,
              tooltip: l10n.connectService,
              icon: const Icon(Icons.cloud_off_outlined),
            ),
          if (state.account != null && state.paymentHistory != null)
            IconButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      PaymentHistoryScreen(history: state.paymentHistory!),
                ),
              ),
              tooltip: l10n.invoiceHistory,
              icon: const Icon(Icons.receipt_long_outlined),
            ),
          if (state.account != null && accountUnlink != null)
            IconButton(
              onPressed: () => _unlink(context),
              tooltip: l10n.unlinkAccount,
              icon: const Icon(Icons.link_off_outlined),
            ),
          IconButton(
            onPressed: onOpenSettings,
            tooltip: l10n.settings,
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: isDisconnected
          ? _DisconnectedState(onReconnect: onReconnect)
          : accountUnavailable
          ? const _LoadingAccountState()
          : _ConnectedChatList(state: state, chatBuilder: chatBuilder),
    );
  }

  Future<void> _unlink(BuildContext context) async {
    final result = await showAccountUnlinkDialog(
      context: context,
      unlink: accountUnlink!,
    );
    if (result?.isComplete ?? false) onUnlinked?.call();
  }
}

class _LoadingAccountState extends StatelessWidget {
  const _LoadingAccountState();

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(),
        const SizedBox(height: 16),
        Text(appLocalizationsOf(context).loadingChats),
      ],
    ),
  );
}

class _DisconnectedState extends StatelessWidget {
  const _DisconnectedState({this.onReconnect});

  final VoidCallback? onReconnect;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 40),
            const SizedBox(height: 16),
            Text(
              appLocalizationsOf(context).telegramNotConnected,
              textAlign: TextAlign.center,
            ),
            if (onReconnect != null) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onReconnect,
                icon: const Icon(Icons.login),
                label: Text(appLocalizationsOf(context).connectTelegram),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ConnectedChatList extends StatelessWidget {
  const _ConnectedChatList({required this.state, this.chatBuilder});

  final ChatListPresentationState state;
  final Widget Function(BuildContext context, ChatThreadPresentation thread)?
  chatBuilder;

  @override
  Widget build(BuildContext context) {
    final l10n = appLocalizationsOf(context);
    final isOffline = state.connectionState == TelegramConnectionState.offline;
    return Column(
      children: [
        if (state.connectionState == TelegramConnectionState.connecting)
          const LinearProgressIndicator(),
        if (isOffline)
          MaterialBanner(
            content: Text(l10n.offline),
            actions: const [SizedBox.shrink()],
          ),
        _AccountHeader(
          account: state.account!,
          subscription: state.subscription,
        ),
        Expanded(
          child: state.threads.isEmpty
              ? Center(child: Text(l10n.noChats))
              : ListView.separated(
                  itemCount: state.threads.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, indent: 72),
                  itemBuilder: (context, index) {
                    final thread = state.threads[index];
                    return ListTile(
                      key: ValueKey<ChatId>(thread.summary.chatId),
                      leading: _chatAvatar(thread.summary),
                      title: Text(
                        thread.summary.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            [
                              if (thread.summary.isArchived) l10n.archivedChat,
                              _chatKindLabel(thread.summary.kind, l10n),
                            ].join(' • '),
                          ),
                          Text(
                            thread.messages.isEmpty
                                ? l10n.noMessages
                                : _messagePreview(thread.messages.last, l10n),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (context) =>
                              chatBuilder?.call(context, thread) ??
                              ChatScreen(
                                title: thread.summary.title,
                                avatarLocalPath: thread.summary.avatarLocalPath,
                                connectionState: state.connectionState,
                                messages: thread.messages,
                              ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  static String _initials(String title) {
    final normalized = title.trim();
    if (normalized.isEmpty) return '?';
    return normalized.characters.first.toUpperCase();
  }

  static Widget _chatAvatar(TelegramChatSummary summary) {
    final path = summary.avatarLocalPath;
    if (path != null && path.isNotEmpty) {
      return CircleAvatar(
        backgroundImage: FileImage(File(path)),
        onBackgroundImageError: (_, _) {},
      );
    }
    return CircleAvatar(
      child: summary.kind == TelegramChatKind.privateChat
          ? Text(_initials(summary.title))
          : Icon(_chatIcon(summary.kind)),
    );
  }

  static IconData _chatIcon(TelegramChatKind kind) => switch (kind) {
    TelegramChatKind.privateChat => Icons.person_outline,
    TelegramChatKind.basicGroup => Icons.group_outlined,
    TelegramChatKind.supergroup => Icons.groups_outlined,
    TelegramChatKind.channel => Icons.campaign_outlined,
  };

  static String _chatKindLabel(TelegramChatKind kind, AppLocalizations l10n) =>
      switch (kind) {
        TelegramChatKind.privateChat => l10n.privateChatType,
        TelegramChatKind.basicGroup => l10n.basicGroupType,
        TelegramChatKind.supergroup => l10n.supergroupType,
        TelegramChatKind.channel => l10n.channelType,
      };

  static String _messagePreview(
    LocalMessageState message,
    AppLocalizations l10n,
  ) {
    if (message.originalText.isNotEmpty) return message.originalText;
    final media = message.media;
    if (media == null) return '';
    return switch (media.kind) {
      TelegramMediaKind.photo => l10n.mediaPhoto,
      TelegramMediaKind.video => l10n.mediaVideo,
      TelegramMediaKind.document => l10n.mediaFile,
      TelegramMediaKind.audio => l10n.mediaAudio,
      TelegramMediaKind.voiceNote => l10n.mediaVoiceMessage,
      TelegramMediaKind.animation => l10n.mediaAnimation,
    };
  }
}

class _AccountHeader extends StatelessWidget {
  const _AccountHeader({required this.account, required this.subscription});

  final TelegramAccount account;
  final SubscriptionOverview? subscription;

  @override
  Widget build(BuildContext context) {
    final l10n = appLocalizationsOf(context);
    final active = subscription?.active;
    final isPaidWaiting =
        active == null &&
        (subscription?.paidWaitingCapacity.isNotEmpty ?? false);
    return Semantics(
      container: true,
      label: 'Akun Telegram dan status subscription',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                account.displayName,
                style: Theme.of(context).textTheme.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 12),
            Chip(
              avatar: Icon(
                active != null
                    ? Icons.verified_outlined
                    : isPaidWaiting
                    ? Icons.hourglass_top_outlined
                    : Icons.lock_clock_outlined,
                size: 18,
              ),
              label: Text(
                active != null
                    ? active.planCode
                    : isPaidWaiting
                    ? l10n.paymentWaitingCapacity
                    : appLocalizationsOf(context).aiInactive,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
