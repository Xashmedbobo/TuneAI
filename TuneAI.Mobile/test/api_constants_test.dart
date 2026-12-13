import 'package:flutter_test/flutter_test.dart';
import 'package:tuneai_mobile/core/constants.dart';
import 'package:tuneai_mobile/services/api_service.dart';

void main() {
  test('default API base URLs target Azure production without embedding tokens', () {
    // App default points at Azure ACI; local presets remain for USB / emulator / LAN.
    expect(
      TuneAIConstants.defaultApiBaseUrl,
      'http://tuneai-api-3042.centralus.azurecontainer.io:8080/api',
    );
    expect(
      TuneAIConstants.defaultAndroidApiBaseUrl,
      TuneAIConstants.defaultApiBaseUrl,
    );
    expect(
      TuneAIConstants.productionApiBaseUrl,
      'http://tuneai-api-3042.centralus.azurecontainer.io:8080/api',
    );
    expect(TuneAIConstants.defaultLocalApiBaseUrl, 'http://127.0.0.1:5000/api');
    expect(TuneAIConstants.defaultUsbAndroidApiBaseUrl, 'http://127.0.0.1:5000/api');
    expect(TuneAIConstants.defaultAndroidEmulatorApiBaseUrl, 'http://10.0.2.2:5000/api');
    expect(TuneAIConstants.defaultLocalApiBaseUrl.contains('access_token'), isFalse);
    expect(TuneAIConstants.defaultApiBaseUrl.startsWith('http://'), isTrue);
    expect(TuneAIConstants.isStaleLocalDevApiUrl('http://127.0.0.1:5000/api'), isTrue);
    expect(TuneAIConstants.isStaleLocalDevApiUrl('http://10.0.2.2:5000/api'), isTrue);
    expect(TuneAIConstants.isStaleLocalDevApiUrl(TuneAIConstants.productionApiBaseUrl), isFalse);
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
