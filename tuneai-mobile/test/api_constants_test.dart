import 'package:flutter_test/flutter_test.dart';
import 'package:tuneai_mobile/core/constants.dart';
import 'package:tuneai_mobile/services/api_service.dart';

void main() {
  test('default API base URLs target port 5000 without embedding tokens', () {
    // USB/physical Android + emulator with adb reverse use 127.0.0.1.
    // Emulator-only alias without reverse remains 10.0.2.2.
    expect(TuneAIConstants.defaultLocalApiBaseUrl, 'http://127.0.0.1:5000/api');
    expect(TuneAIConstants.defaultAndroidApiBaseUrl, 'http://127.0.0.1:5000/api');
    expect(TuneAIConstants.defaultUsbAndroidApiBaseUrl, 'http://127.0.0.1:5000/api');
    expect(TuneAIConstants.defaultAndroidEmulatorApiBaseUrl, 'http://10.0.2.2:5000/api');
    expect(TuneAIConstants.defaultLocalApiBaseUrl.contains('access_token'), isFalse);
    expect(TuneAIConstants.defaultAndroidApiBaseUrl.startsWith('http://'), isTrue);
  });

  test('image URLs do not include access_token query parameters', () {
    final api = ApiService(baseUrl: 'http://127.0.0.1:5000/api');
    final projectUrl = api.getProjectImageUrl('proj-1');
    final generatedUrl = api.getGeneratedImageUrl('img-1');

    expect(projectUrl, 'http://127.0.0.1:5000/api/carprojects/proj-1/image');
    expect(generatedUrl, 'http://127.0.0.1:5000/api/tuning/images/img-1');
    expect(projectUrl.contains('access_token'), isFalse);
    expect(generatedUrl.contains('access_token'), isFalse);
    expect(projectUrl.contains('Bearer'), isFalse);
  });
}
