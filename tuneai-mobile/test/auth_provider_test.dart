import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tuneai_mobile/providers/auth_provider.dart';
import 'package:tuneai_mobile/services/api_service.dart';
import 'package:tuneai_mobile/services/auth_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AuthStorage.useInsecurePrefsFallback = true;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    AuthStorage.useInsecurePrefsFallback = false;
  });

  test('AuthProvider starts uninitialized then settles to unauthenticated without tokens', () async {
    final api = ApiService(baseUrl: 'http://localhost:5000/api');
    final auth = AuthProvider(api);

    expect(auth.status, AuthStatus.uninitialized);
    await auth.ensureInitialized();

    expect(auth.isReady, isTrue);
    expect(auth.isAuthenticated, isFalse);
    expect(auth.status, AuthStatus.unauthenticated);
  });

  test('stale emulator-only API URL is migrated to USB loopback', () async {
    SharedPreferences.setMockInitialValues({
      'tuneai_custom_api_base_url': 'http://10.0.2.2:5000/api',
    });

    final api = ApiService(baseUrl: 'http://localhost:5000/api');
    final auth = AuthProvider(api);
    await auth.ensureInitialized();

    expect(api.baseUrl, 'http://127.0.0.1:5000/api');
  });

  test('custom LAN API base URL from storage is kept', () async {
    SharedPreferences.setMockInitialValues({
      'tuneai_custom_api_base_url': 'http://192.168.0.24:5000/api',
    });

    final api = ApiService(baseUrl: 'http://localhost:5000/api');
    final auth = AuthProvider(api);
    await auth.ensureInitialized();

    expect(api.baseUrl, 'http://192.168.0.24:5000/api');
  });
}
