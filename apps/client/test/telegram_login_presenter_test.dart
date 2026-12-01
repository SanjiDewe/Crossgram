import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sanovabase_client/src/core/security/telegram_auth_port.dart';
import 'package:sanovabase_client/src/core/security/telegram_login_coordinator.dart';
import 'package:sanovabase_client/src/app/sanovabase_app.dart';
import 'package:sanovabase_client/src/features/auth/application/telegram_login_presenter.dart';
import 'package:sanovabase_client/src/features/auth/presentation/telegram_login_screen.dart';

final class FakeLoginWorkflow implements TelegramLoginWorkflow {
  @override
  TelegramLoginPhase phase = TelegramLoginPhase.idle;
  String? startError;
  String? callbackError;
  int starts = 0;
  int callbacks = 0;

  @override
  Future<void> start() async {
    starts += 1;
    if (startError case final error?) {
      phase = TelegramLoginPhase.failed;
      throw TelegramLoginFlowError(error);
    }
    phase = TelegramLoginPhase.awaitingCallback;
  }

  @override
  Future<DeviceSessionTokens> handleCallback(Uri callback) async {
    callbacks += 1;
    if (callbackError case final error?) {
      phase = TelegramLoginPhase.failed;
      throw TelegramLoginFlowError(error);
    }
    phase = TelegramLoginPhase.authenticated;
    return DeviceSessionTokens(
      accessToken: 'access',
      accessExpiresAt: DateTime.utc(2026, 11, 30, 1),
      refreshToken: 'refresh',
      refreshExpiresAt: DateTime.utc(2026, 12, 30),
    );
  }

  @override
  void cancel() {
    phase = TelegramLoginPhase.cancelled;
  }
}

void main() {
  test('presenter exposes phases without exposing tokens', () async {
    final workflow = FakeLoginWorkflow();
    final presenter = TelegramLoginPresenter(workflow);
    final phases = <TelegramLoginPhase>[];
    presenter.addListener(() => phases.add(presenter.state.phase));

    await presenter.start();
    expect(presenter.state.phase, TelegramLoginPhase.awaitingCallback);
    await presenter.handleCallback(
      Uri.parse('sanovabase://auth/callback?state=x&code=y'),
    );

    expect(presenter.state.phase, TelegramLoginPhase.authenticated);
    expect(workflow.starts, 1);
    expect(workflow.callbacks, 1);
    expect(phases, [
      TelegramLoginPhase.starting,
      TelegramLoginPhase.awaitingCallback,
      TelegramLoginPhase.completing,
      TelegramLoginPhase.authenticated,
    ]);
    expect(presenter.state.toString(), isNot(contains('access')));
    expect(presenter.state.toString(), isNot(contains('refresh')));
  });

  test(
    'presenter maps known failures to safe error codes and supports retry',
    () async {
      final workflow = FakeLoginWorkflow()
        ..startError = 'authorization_launch_failed';
      final presenter = TelegramLoginPresenter(workflow);
      await presenter.start();
      expect(presenter.state.phase, TelegramLoginPhase.failed);
      expect(presenter.state.errorCode, 'authorization_launch_failed');

      workflow.startError = null;
      await presenter.start();
      expect(presenter.state.phase, TelegramLoginPhase.awaitingCallback);
      expect(presenter.state.errorCode, isNull);
    },
  );

  testWidgets('login screen starts, waits for callback, and can cancel', (
    WidgetTester tester,
  ) async {
    final workflow = FakeLoginWorkflow();
    final presenter = TelegramLoginPresenter(workflow);
    await tester.pumpWidget(
      MaterialApp(home: TelegramLoginScreen(presenter: presenter)),
    );

    await tester.tap(find.text('Lanjutkan dengan Telegram'));
    await tester.pumpAndSettle();
    expect(find.text('Selesaikan login di browser'), findsOneWidget);
    expect(find.text('Batalkan'), findsOneWidget);

    await tester.tap(find.text('Batalkan'));
    await tester.pump();
    expect(find.text('Login dibatalkan'), findsOneWidget);
    expect(presenter.state.phase, TelegramLoginPhase.cancelled);
  });

  testWidgets('login screen renders a redacted identity mismatch error', (
    WidgetTester tester,
  ) async {
    final workflow = FakeLoginWorkflow()
      ..startError = 'telegram_identity_mismatch';
    final presenter = TelegramLoginPresenter(workflow);
    await tester.pumpWidget(
      MaterialApp(home: TelegramLoginScreen(presenter: presenter)),
    );
    await tester.tap(find.text('Lanjutkan dengan Telegram'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Akun Telegram lokal tidak cocok dengan akun yang diotorisasi.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('access'), findsNothing);
    expect(find.textContaining('refresh'), findsNothing);
  });

  testWidgets('app exposes login route only when a presenter is composed', (
    WidgetTester tester,
  ) async {
    final presenter = TelegramLoginPresenter(FakeLoginWorkflow());
    await tester.pumpWidget(SanovabaseApp(loginPresenter: presenter));

    expect(find.text('Hubungkan Telegram'), findsOneWidget);
    await tester.tap(find.text('Hubungkan Telegram'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk dengan akun Telegram Anda'), findsOneWidget);
  });
}
