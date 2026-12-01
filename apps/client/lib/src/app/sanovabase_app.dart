import 'package:material_ui/material_ui.dart';
import 'package:sanovabase_client/src/features/chat/presentation/chat_list_screen.dart';
import 'package:sanovabase_client/src/features/auth/application/telegram_login_presenter.dart';
import 'package:sanovabase_client/src/features/auth/presentation/telegram_login_screen.dart';
import 'package:sanovabase_client/src/features/auth/application/account_unlink_controller.dart';

class SanovabaseApp extends StatelessWidget {
  const SanovabaseApp({
    super.key,
    this.loginPresenter,
    this.accountUnlink,
    this.onUnlinked,
    this.chatState = const ChatListPresentationState.disconnected(),
  });

  final TelegramLoginPresenter? loginPresenter;
  final AccountUnlinkPort? accountUnlink;
  final VoidCallback? onUnlinked;
  final ChatListPresentationState chatState;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sanovabase',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2AABEE)),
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
      home: Builder(
        builder: (context) => ChatListScreen(
          state: chatState,
          accountUnlink: accountUnlink,
          onUnlinked: onUnlinked,
          onReconnect: loginPresenter == null
              ? null
              : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        TelegramLoginScreen(presenter: loginPresenter!),
                  ),
                ),
        ),
      ),
    );
  }
}
