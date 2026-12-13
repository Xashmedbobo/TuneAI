import 'package:flutter_test/flutter_test.dart';
import 'package:tuneai_mobile/models/generation_request.dart';

void main() {
  test('parses failed OpenAI missing-key response without inventing success', () {
    final request = GenerationRequest.fromJson({
      'id': 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee',
      'carProjectId': '11111111-1111-1111-1111-111111111111',
      'userId': '22222222-2222-2222-2222-222222222222',
      'prompt': 'widebody',
      'style': 'sport',
      'resolution': '1024x1024',
      'requestMode': 'ImageToImageEdit',
      'status': 'Failed',
      'openAiModel': 'gpt-image-2.5-sunburst',
      'errorCode': 'API_KEY_MISSING',
      'errorMessage': 'OpenAI API key is not configured on the server.',
      'creditsCost': 1,
      'createdAtUtc': '2026-10-28T00:00:00Z',
      'completedAtUtc': '2026-10-28T00:00:01Z',
      'generatedImageIds': <String>[],
    });

    expect(request.isFailed, isTrue);
    expect(request.isCompleted, isFalse);
    expect(request.errorCode, 'API_KEY_MISSING');
    expect(request.generatedImageIds, isEmpty);
  });

  test('completed requests expose generated image ids', () {
    final request = GenerationRequest.fromJson({
      'id': 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee',
      'carProjectId': '11111111-1111-1111-1111-111111111111',
      'userId': '22222222-2222-2222-2222-222222222222',
      'prompt': 'widebody',
      'style': 'sport',
      'status': 'Completed',
      'openAiModel': 'gpt-image-2.5-sunburst',
      'creditsCost': 1,
      'createdAtUtc': '2026-10-28T00:00:00Z',
      'generatedImageIds': ['33333333-3333-3333-3333-333333333333'],
    });

    expect(request.isCompleted, isTrue);
    expect(request.generatedImageIds, hasLength(1));
    expect(request.favoriteImageIds, isEmpty);
  });

  test('favoriteImageIds drive isImageFavorite', () {
    const imageId = '33333333-3333-3333-3333-333333333333';
    final request = GenerationRequest.fromJson({
      'id': 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee',
      'carProjectId': '11111111-1111-1111-1111-111111111111',
      'userId': '22222222-2222-2222-2222-222222222222',
      'prompt': 'widebody',
      'style': 'sport',
      'status': 'Completed',
      'openAiModel': 'gpt-image-2.5-sunburst',
      'creditsCost': 1,
      'createdAtUtc': '2026-10-28T00:00:00Z',
      'generatedImageIds': [imageId],
      'favoriteImageIds': [imageId],
    });

    expect(request.isImageFavorite(imageId), isTrue);
    expect(request.isImageFavorite('00000000-0000-0000-0000-000000000000'), isFalse);
  });
}
