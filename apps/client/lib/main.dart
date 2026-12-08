import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:sanovabase_client/src/app/sanovabase_runtime_host.dart';
import 'package:video_player_win/video_player_win_plugin.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isWindows) WindowsVideoPlayer.registerWith();
  runApp(const SanovabaseRuntimeHost());
}
