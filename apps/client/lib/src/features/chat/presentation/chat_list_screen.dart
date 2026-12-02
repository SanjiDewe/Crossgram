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
    final accountUnavailable = state.account == null;
    final isDisconnected =
        accountUnavailable &&
        (state.connectionState == TelegramConnectionState.closed ||
            state.connectionState == TelegramConnectionState.offline);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sanovabase'),
        actions: [
          if (state.account != null &&
              state.subscription == null &&
              onConnectBackend != null)
            IconButton(
              onPressed: onConnectBackend,
              tooltip: 'Hubungkan layanan Sanovabase',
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
              tooltip: 'Invoice dan pembayaran',
              icon: const Icon(Icons.receipt_long_outlined),
            ),
          if (state.account != null && accountUnlink != null)
            IconButton(
              onPressed: () => _unlink(context),
              tooltip: 'Putuskan akun',
              icon: const Icon(Icons.link_off_outlined),
            ),
          IconButton(
            onPressed: onOpenSettings,
            tooltip: 'Pengaturan',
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
  Widget build(BuildContext context) => const Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircularProgressIndicator(),
        SizedBox(height: 16),
        Text('Memuat akun dan chat Telegram lokal…'),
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
            const Text('Telegram belum terhubung', textAlign: TextAlign.center),
            const SizedBox(height: 8),
            const Text(
              'Chat akan dimuat dari TDLib lokal setelah autentikasi tersedia.',
              textAlign: TextAlign.center,
            ),
            if (onReconnect != null) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onReconnect,
                icon: const Icon(Icons.login),
                label: const Text('Hubungkan Telegram'),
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
    final isOffline = state.connectionState == TelegramConnectionState.offline;
    return Column(
      children: [
        if (state.connectionState == TelegramConnectionState.connecting)
          const LinearProgressIndicator(),
        if (isOffline)
          MaterialBanner(
            content: const Text(
              'Offline — chat lokal tetap terlihat. Pesan baru menunggu koneksi.',
            ),
            actions: const [SizedBox.shrink()],
          ),
        _AccountHeader(
          account: state.account!,
          subscription: state.subscription,
        ),
        Expanded(
          child: state.threads.isEmpty
              ? const Center(child: Text('Belum ada chat dari TDLib lokal.'))
              : ListView.separated(
                  itemCount: state.threads.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, indent: 72),
                  itemBuilder: (context, index) {
                    final thread = state.threads[index];
                    return ListTile(
                      key: ValueKey<ChatId>(thread.summary.chatId),
                      leading: CircleAvatar(
                        child: Text(_initials(thread.summary.title)),
                      ),
                      title: Text(
                        thread.summary.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        thread.messages.isEmpty
                            ? 'Belum ada pesan lokal'
                            : thread.messages.last.originalText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (context) =>
                              chatBuilder?.call(context, thread) ??
                              ChatScreen(
                                title: thread.summary.title,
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
}

class _AccountHeader extends StatelessWidget {
  const _AccountHeader({required this.account, required this.subscription});

  final TelegramAccount account;
  final SubscriptionOverview? subscription;

  @override
  Widget build(BuildContext context) {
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
                    ? 'Pembayaran selesai • menunggu kapasitas'
                    : 'AI tidak aktif',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
