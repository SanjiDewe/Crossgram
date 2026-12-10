import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

abstract interface class ChatShellPreferences {
  Future<double?> readChatListWidth();

  Future<void> writeChatListWidth(double width);
}

/// Best-effort persistence for non-secret chat-shell layout preferences.
final class FileChatShellPreferences implements ChatShellPreferences {
  static const _fileName = 'sanovabase_ui_preferences.json';

  Future<File> _file() async {
    final directory = await getApplicationSupportDirectory();
    await directory.create(recursive: true);
    return File('${directory.path}${Platform.pathSeparator}$_fileName');
  }

  @override
  Future<double?> readChatListWidth() async {
    try {
      final file = await _file();
      if (!await file.exists()) return null;
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map<String, dynamic>) return null;
      final value = decoded['chat_list_width'];
      if (value is num && value.isFinite) return value.toDouble();
    } on Object {
      // Layout persistence must never prevent the Telegram shell from opening.
    }
    return null;
  }

  @override
  Future<void> writeChatListWidth(double width) async {
    try {
      final file = await _file();
      final temporary = File('${file.path}.tmp');
      await temporary.writeAsString(
        jsonEncode(<String, Object>{'chat_list_width': width}),
        flush: true,
      );
      await temporary.rename(file.path);
    } on Object {
      // Best effort only; the next session will use the default width.
    }
  }
}
