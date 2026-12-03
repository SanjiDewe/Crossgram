import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sanovabase_client/src/telegram/infrastructure/td_json_ffi.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Flutter FFI loads the packaged TDLib JSON C API', (
    tester,
  ) async {
    final native = FfiTdJsonNativePort();

    expect(native.createClientId(), greaterThan(0));
  });
}
