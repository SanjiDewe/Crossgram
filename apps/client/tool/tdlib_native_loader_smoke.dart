import 'dart:ffi';
import 'dart:io';

import 'package:sanovabase_client/src/telegram/infrastructure/td_json_ffi.dart';

void main(List<String> arguments) {
  if (arguments.length != 1) {
    throw ArgumentError('Expected the packaged TDLib framework binary path.');
  }

  final library = DynamicLibrary.open(arguments.single);
  final native = FfiTdJsonNativePort(library: library);
  final clientId = native.createClientId();
  if (clientId <= 0) {
    throw StateError('TDLib returned an invalid client ID: $clientId');
  }

  stdout.writeln(
    'Dart FFI loaded the packaged TDLib JSON C API (client ID $clientId).',
  );
}
