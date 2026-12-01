import 'package:material_ui/material_ui.dart';

import '../../../core/security/telegram_login_coordinator.dart';

final class TelegramLoginViewState {
  const TelegramLoginViewState({required this.phase, this.errorCode});

  const TelegramLoginViewState.idle() : this(phase: TelegramLoginPhase.idle);

  final TelegramLoginPhase phase;
  final String? errorCode;
}

final class TelegramLoginPresenter extends ChangeNotifier {
  TelegramLoginPresenter(this._workflow);

  final TelegramLoginWorkflow _workflow;
  TelegramLoginViewState _state = const TelegramLoginViewState.idle();

  TelegramLoginViewState get state => _state;

  Future<void> start() async {
    _setState(const TelegramLoginViewState(phase: TelegramLoginPhase.starting));
    try {
      await _workflow.start();
      _setState(TelegramLoginViewState(phase: _workflow.phase));
    } on TelegramLoginFlowError catch (error) {
      _setState(
        TelegramLoginViewState(
          phase: TelegramLoginPhase.failed,
          errorCode: error.code,
        ),
      );
    } on Object {
      _setState(
        const TelegramLoginViewState(
          phase: TelegramLoginPhase.failed,
          errorCode: 'login_failed',
        ),
      );
    }
  }

  Future<void> handleCallback(Uri callback) async {
    if (_state.phase != TelegramLoginPhase.awaitingCallback) return;
    _setState(
      const TelegramLoginViewState(phase: TelegramLoginPhase.completing),
    );
    try {
      await _workflow.handleCallback(callback);
      _setState(TelegramLoginViewState(phase: _workflow.phase));
    } on TelegramLoginFlowError catch (error) {
      _setState(
        TelegramLoginViewState(
          phase: TelegramLoginPhase.failed,
          errorCode: error.code,
        ),
      );
    } on Object {
      _setState(
        const TelegramLoginViewState(
          phase: TelegramLoginPhase.failed,
          errorCode: 'login_failed',
        ),
      );
    }
  }

  void cancel() {
    _workflow.cancel();
    _setState(TelegramLoginViewState(phase: _workflow.phase));
  }

  void _setState(TelegramLoginViewState value) {
    _state = value;
    notifyListeners();
  }
}
