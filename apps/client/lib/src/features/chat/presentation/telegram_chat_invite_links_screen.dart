import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations_context.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../telegram/application/telegram_chat_invite_port.dart';
import '../../../features/chat/domain/chat_id.dart';

final class TelegramChatInviteLinksScreen extends StatefulWidget {
  const TelegramChatInviteLinksScreen({
    super.key,
    required this.port,
    required this.chatId,
  });

  final TelegramChatInvitePort port;
  final ChatId chatId;

  @override
  State<TelegramChatInviteLinksScreen> createState() =>
      _TelegramChatInviteLinksScreenState();
}

final class _TelegramChatInviteLinksScreenState
    extends State<TelegramChatInviteLinksScreen> {
  late Future<List<TelegramChatInviteLink>> _linksFuture = _loadLinks();
  late Future<List<TelegramChatJoinRequest>> _requestsFuture = _loadRequests();
  late Future<bool> _canManageFuture = widget.port.canManageInviteLinks(
    chatId: widget.chatId,
  );

  Future<List<TelegramChatInviteLink>> _loadLinks() =>
      widget.port.loadInviteLinks(chatId: widget.chatId);

  Future<List<TelegramChatJoinRequest>> _loadRequests() =>
      widget.port.loadJoinRequests(chatId: widget.chatId);

  void _refresh() {
    setState(() {
      _linksFuture = _loadLinks();
      _requestsFuture = _loadRequests();
      _canManageFuture = widget.port.canManageInviteLinks(
        chatId: widget.chatId,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = appLocalizationsOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.inviteLinks)),
      body: FutureBuilder<bool>(
        future: _canManageFuture,
        builder: (context, canSnapshot) =>
            FutureBuilder<List<TelegramChatInviteLink>>(
              future: _linksFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text(l10n.inviteLinkActionFailed));
                }
                final links = snapshot.data ?? const [];
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (canSnapshot.data == true)
                      FilledButton.icon(
                        onPressed: _create,
                        icon: const Icon(Icons.add_link),
                        label: Text(l10n.createInviteLink),
                      ),
                    if (links.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Center(child: Text(l10n.noInviteLinks)),
                      ),
                    for (final link in links)
                      ListTile(
                        leading: const Icon(Icons.link),
                        title: Text(link.name.isEmpty ? link.link : link.name),
                        subtitle: Text(
                          link.name.isEmpty
                              ? link.link
                              : '${link.link} · ${link.memberLimit == 0 ? '∞' : link.memberLimit}',
                        ),
                        trailing: Wrap(
                          children: [
                            IconButton(
                              tooltip: l10n.copyMessage,
                              onPressed: () async {
                                await Clipboard.setData(
                                  ClipboardData(text: link.link),
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(l10n.inviteLinkCopied),
                                    ),
                                  );
                                }
                              },
                              icon: const Icon(Icons.copy_outlined),
                            ),
                            if (canSnapshot.data == true)
                              IconButton(
                                tooltip: l10n.revokeInviteLink,
                                onPressed: () => _revoke(link),
                                icon: const Icon(Icons.link_off_outlined),
                              ),
                          ],
                        ),
                      ),
                    if (canSnapshot.data == true) _joinRequestsSection(l10n),
                  ],
                );
              },
            ),
      ),
    );
  }

  Widget _joinRequestsSection(AppLocalizations l10n) {
    return FutureBuilder<List<TelegramChatJoinRequest>>(
      future: _requestsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return ListTile(
            leading: const Icon(Icons.error_outline),
            title: Text(l10n.joinRequestsLoadFailed),
          );
        }
        final requests = snapshot.data ?? const [];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 24),
            Text(
              l10n.joinRequests,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (requests.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(l10n.noJoinRequests),
              ),
            for (final request in requests)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  child: Text(
                    request.displayName.isEmpty
                        ? '?'
                        : request.displayName.substring(0, 1).toUpperCase(),
                  ),
                ),
                title: Text(
                  request.displayName.isEmpty
                      ? l10n.telegramAccount
                      : request.displayName,
                ),
                subtitle: request.bio == null ? null : Text(request.bio!),
                trailing: Wrap(
                  children: [
                    IconButton(
                      tooltip: l10n.rejectJoinRequest,
                      onPressed: () => _processRequest(request, false),
                      icon: const Icon(Icons.close),
                    ),
                    IconButton(
                      tooltip: l10n.approveJoinRequest,
                      onPressed: () => _processRequest(request, true),
                      icon: const Icon(Icons.check),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _processRequest(
    TelegramChatJoinRequest request,
    bool approve,
  ) async {
    final l10n = appLocalizationsOf(context);
    try {
      await widget.port.processJoinRequest(
        chatId: widget.chatId,
        userId: request.userId,
        approve: approve,
      );
      if (mounted) _refresh();
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.joinRequestActionFailed)));
      }
    }
  }

  Future<void> _create() async {
    final l10n = appLocalizationsOf(context);
    final nameController = TextEditingController();
    var createsJoinRequest = false;
    final result = await showDialog<({String name, bool request})>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(l10n.createInviteLink),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: InputDecoration(labelText: l10n.inviteLinkName),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.createJoinRequest),
                value: createsJoinRequest,
                onChanged: (value) =>
                    setDialogState(() => createsJoinRequest = value),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(
                dialogContext,
              ).pop((name: nameController.text, request: createsJoinRequest)),
              child: Text(l10n.createInviteLink),
            ),
          ],
        ),
      ),
    );
    nameController.dispose();
    if (result == null || !mounted) return;
    try {
      await widget.port.createInviteLink(
        chatId: widget.chatId,
        name: result.name,
        createsJoinRequest: result.request,
      );
      if (mounted) {
        _refresh();
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.inviteLinkCreated)));
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.inviteLinkActionFailed)));
      }
    }
  }

  Future<void> _revoke(TelegramChatInviteLink link) async {
    final l10n = appLocalizationsOf(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.revokeInviteLinkTitle),
        content: Text(l10n.revokeInviteLinkExplanation),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.revokeInviteLink),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await widget.port.revokeInviteLink(
        chatId: widget.chatId,
        inviteLink: link.link,
      );
      if (mounted) _refresh();
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.inviteLinkActionFailed)));
      }
    }
  }
}
