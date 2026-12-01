import 'telegram_client_port.dart';

abstract interface class LocalTelegramIdentityReader {
  Future<int> currentTelegramUserId();
}

final class TelegramClientIdentityReader
    implements LocalTelegramIdentityReader {
  TelegramClientIdentityReader(this._client);

  final TelegramClientPort _client;

  @override
  Future<int> currentTelegramUserId() async => (await _client.getMe()).userId;
}
