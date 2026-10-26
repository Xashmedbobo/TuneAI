import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../core/constants.dart';
import '../models/car_project.dart';
import '../models/generation_request.dart';

class TuneAIApiClient {
  final String baseUrl;

  TuneAIApiClient({String? baseUrl})
      : baseUrl = baseUrl ??
            (!kIsWeb && Platform.isAndroid
                ? TuneAIConstants.defaultAndroidApiBaseUrl
                : TuneAIConstants.defaultLocalApiBaseUrl);

  Uri _uri(String path, [Map<String, dynamic>? queryParameters]) {
    final cleanPath = path.startsWith('/') ? path.substring(1) : path;
    return Uri.parse('$baseUrl/$cleanPath').replace(queryParameters: queryParameters);
  }

  String getProjectImageUrl(String projectId) {
    return '$baseUrl/carprojects/$projectId/image';
  }

  String getGeneratedImageUrl(String imageId) {
    return '$baseUrl/generationrequests/images/$imageId';
  }

  Future<bool> checkHealth() async {
    final client = HttpClient();
    try {
      final request = await client.getUrl(_uri('health'));
      final response = await request.close();
      return response.statusCode == HttpStatus.ok;
    } catch (_) {
      return false;
    } finally {
      client.close();
    }
  }

  Future<List<CarProject>> getProjects([String? userId]) async {
    final client = HttpClient();
    try {
      final queryParams = userId != null ? {'userId': userId} : null;
      final request = await client.getUrl(_uri('carprojects', queryParams));
      final response = await request.close();

      if (response.statusCode != HttpStatus.ok) {
        throw Exception('Failed to load projects: HTTP ${response.statusCode}');
      }

      final responseBody = await response.transform(utf8.decoder).join();
      final List<dynamic> list = jsonDecode(responseBody) as List<dynamic>;
      return list.map((item) => CarProject.fromJson(item as Map<String, dynamic>)).toList();
    } finally {
      client.close();
    }
  }

  Future<GenerationRequest> submitGenerationRequest({
    required String userId,
    required String carProjectId,
    required String prompt,
    required String style,
    String? targetParts,
  }) async {
    final client = HttpClient();
    try {
      final request = await client.postUrl(_uri('generationrequests'));
      request.headers.contentType = ContentType.json;

      final payload = jsonEncode({
        'userId': userId,
        'carProjectId': carProjectId,
        'prompt': prompt,
        'style': style,
        'targetParts': targetParts,
      });

      request.write(payload);
      final response = await request.close();
      final responseBody = await response.transform(utf8.decoder).join();

      if (response.statusCode != HttpStatus.created && response.statusCode != HttpStatus.ok) {
        throw Exception('Generation failed: $responseBody');
      }

      final json = jsonDecode(responseBody) as Map<String, dynamic>;
      return GenerationRequest.fromJson(json);
    } finally {
      client.close();
    }
  }
}
