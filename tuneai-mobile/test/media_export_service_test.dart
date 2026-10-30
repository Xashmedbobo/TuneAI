import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tuneai_mobile/services/media_export_service.dart';

void main() {
  const service = MediaExportService();

  test('saveImageBytes rejects empty payloads without writing files', () async {
    final result = await service.saveImageBytes(Uint8List(0));
    expect(result.success, isFalse);
    expect(result.message.toLowerCase(), contains('empty'));
  });

  test('shareImageBytes rejects empty payloads without opening share sheet', () async {
    final result = await service.shareImageBytes(Uint8List(0));
    expect(result.success, isFalse);
    expect(result.message.toLowerCase(), contains('empty'));
  });
}
