import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sanovabase_client/src/core/security/secure_secret_store.dart';
import 'package:sanovabase_client/src/features/auth/application/account_unlink_controller.dart';
import 'package:sanovabase_client/src/features/auth/presentation/account_unlink_dialog.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_models.dart';

final class DialogUnlink implements AccountUnlinkPort {
  DialogUnlink(this.result);

  final AccountUnlinkResult result;
  int calls = 0;
  bool? confirmed;

  @override
  Future<AccountUnlinkResult> unlink({required bool confirmed}) async {
    calls += 1;
    this.confirmed = confirmed;
    return result;
  }
}

const completeTelegramDeletion = LocalTelegramDeletionResult(
  databaseDeleted: true,
  encryptionKeyDeleted: true,
  cacheDeleted: true,
);

const completeSecretDeletion = SecretDeletionResult(
  deleted: {
    SecureSecret.devicePrivateKey,
    SecureSecret.tdlibDatabaseEncryptionKey,
    SecureSecret.internalAccessToken,
    SecureSecret.internalRefreshToken,
  },
  remaining: {},
);

const completeResult = AccountUnlinkResult(
  backendRevoked: true,
  telegramDeletion: completeTelegramDeletion,
  secretDeletion: completeSecretDeletion,
);

Widget host(DialogUnlink unlink) {
  return MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () =>
              showAccountUnlinkDialog(context: context, unlink: unlink),
          child: const Text('Buka unlink'),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('warning can be cancelled without destructive work', (
    tester,
  ) async {
    final unlink = DialogUnlink(completeResult);
    await tester.pumpWidget(host(unlink));

    await tester.tap(find.text('Buka unlink'));
    await tester.pumpAndSettle();

    expect(
      find.text('Disconnect this account from this device?'),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'Cloud chats, invoices, and payment history remain in your accounts.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(unlink.calls, 0);
    expect(find.byType(AccountUnlinkDialog), findsNothing);
  });

  testWidgets('destructive action passes explicit confirmation and closes', (
    tester,
  ) async {
    final unlink = DialogUnlink(completeResult);
    await tester.pumpWidget(host(unlink));
    await tester.tap(find.text('Buka unlink'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign out and clear this device'));
    await tester.pumpAndSettle();

    expect(unlink.calls, 1);
    expect(unlink.confirmed, isTrue);
    expect(find.byType(AccountUnlinkDialog), findsNothing);
  });

  testWidgets(
    'partial cleanup remains visible and is never reported complete',
    (tester) async {
      final unlink = DialogUnlink(
        const AccountUnlinkResult(
          backendRevoked: true,
          telegramDeletion: LocalTelegramDeletionResult(
            databaseDeleted: false,
            encryptionKeyDeleted: true,
            cacheDeleted: true,
          ),
          secretDeletion: completeSecretDeletion,
          errorCode: 'telegram_cleanup_incomplete',
        ),
      );
      await tester.pumpWidget(host(unlink));
      await tester.tap(find.text('Buka unlink'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sign out and clear this device'));
      await tester.pumpAndSettle();

      expect(find.byType(AccountUnlinkDialog), findsOneWidget);
      expect(find.textContaining('Sign-out is not finished.'), findsOneWidget);
      expect(
        find.textContaining(
          'Try again before signing in with another account.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'backend revoke failure lets the user continue after local cleanup',
    (tester) async {
      final unlink = DialogUnlink(
        const AccountUnlinkResult(
          backendRevoked: false,
          telegramDeletion: completeTelegramDeletion,
          secretDeletion: completeSecretDeletion,
          errorCode: 'backend_revoke_failed',
        ),
      );
      await tester.pumpWidget(host(unlink));
      await tester.tap(find.text('Buka unlink'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sign out and clear this device'));
      await tester.pumpAndSettle();

      expect(find.byType(AccountUnlinkDialog), findsOneWidget);
      expect(
        find.textContaining('Sanovabase could not confirm sign-out.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.byType(AccountUnlinkDialog), findsNothing);
    },
  );
}
