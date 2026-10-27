import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../core/constants.dart';
import '../models/app_notification.dart';
import '../models/car_project.dart';
import '../models/credit_package.dart';
import '../models/credit_transaction.dart';
import '../models/generation_request.dart';
import '../models/tuning_style.dart';
import '../models/user.dart';
import 'auth_storage.dart';

class ApiService {
  String baseUrl;
  final http.Client _client = http.Client();
  String? _cachedToken;

  ApiService({String? baseUrl})
      : baseUrl = baseUrl ??
            (!kIsWeb && Platform.isAndroid
                ? TuneAIConstants.defaultAndroidApiBaseUrl
                : TuneAIConstants.defaultLocalApiBaseUrl);

  String? get cachedToken => _cachedToken;

  void setAuthToken(String? token) {
    _cachedToken = token;
  }

  void updateBaseUrl(String newUrl) {
    if (newUrl.isNotEmpty) {
      baseUrl = newUrl.endsWith('/') ? newUrl.substring(0, newUrl.length - 1) : newUrl;
    }
  }

  Uri _uri(String path, [Map<String, dynamic>? queryParameters]) {
    final cleanPath = path.startsWith('/') ? path.substring(1) : path;
    return Uri.parse('$baseUrl/$cleanPath').replace(queryParameters: queryParameters);
  }

  Future<Map<String, String>> _headers({bool needsAuth = true}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (needsAuth) {
      final token = _cachedToken ?? await AuthStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        _cachedToken = token;
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  String getProjectImageUrl(String projectId) => '$baseUrl/carprojects/$projectId/image';
  String getGeneratedImageUrl(String imageId) => '$baseUrl/tuning/images/$imageId';

  Future<Uint8List> downloadImageBytes(String url) async {
    final uri = Uri.parse(url);
    final response = await _client.get(uri, headers: await _headers());
    if (response.statusCode == 200) {
      return response.bodyBytes;
    }
    throw Exception('Failed to download image (HTTP ${response.statusCode})');
  }

  Future<bool> logout() async {
    try {
      final response = await _client.post(
        _uri('auth/logout'),
        headers: await _headers(),
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // --- 1. AUTHENTICATION ---
  Future<Map<String, dynamic>> register(String email, String password, String displayName) async {
    final response = await _client.post(
      _uri('auth/register'),
      headers: await _headers(needsAuth: false),
      body: jsonEncode({
        'email': email,
        'password': password,
        'displayName': displayName,
      }),
    );

    final data = jsonDecode(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data as Map<String, dynamic>;
    }
    throw Exception(data['message'] ?? 'Registration failed.');
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await _client.post(
      _uri('auth/login'),
      headers: await _headers(needsAuth: false),
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    );

    final data = jsonDecode(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data as Map<String, dynamic>;
    }
    throw Exception(data['message'] ?? 'Login failed. Check your credentials.');
  }

  Future<UserProfile> getProfile() async {
    final response = await _client.get(
      _uri('auth/profile'),
      headers: await _headers(),
    );

    if (response.statusCode == 200) {
      return UserProfile.fromJson(jsonDecode(response.body));
    }
    throw Exception('Failed to load profile.');
  }

  Future<UserProfile> updateProfile({String? displayName, String? currentPassword, String? newPassword}) async {
    final response = await _client.put(
      _uri('auth/profile'),
      headers: await _headers(),
      body: jsonEncode({
        'displayName': displayName,
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      }),
    );

    if (response.statusCode == 200) {
      return UserProfile.fromJson(jsonDecode(response.body));
    }
    final data = jsonDecode(response.body);
    throw Exception(data['message'] ?? 'Failed to update profile.');
  }

  Future<bool> deleteAccount() async {
    final response = await _client.delete(
      _uri('auth/account'),
      headers: await _headers(),
    );
    return response.statusCode == 204 || response.statusCode == 200;
  }

  // --- 2. CAR PROJECTS (MY GARAGE) ---
  Future<List<CarProject>> getProjects({int page = 1, int pageSize = 30, bool includeArchived = false}) async {
    final response = await _client.get(
      _uri('carprojects', {
        'page': page.toString(),
        'pageSize': pageSize.toString(),
        'includeArchived': includeArchived.toString(),
      }),
      headers: await _headers(),
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final items = json['items'] as List<dynamic>? ?? [];
      return items.map((e) => CarProject.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to load car projects.');
  }

  Future<CarProject> getProject(String projectId) async {
    final response = await _client.get(
      _uri('carprojects/$projectId'),
      headers: await _headers(),
    );

    if (response.statusCode == 200) {
      return CarProject.fromJson(jsonDecode(response.body));
    }
    throw Exception('Project not found.');
  }

  Future<CarProject> createProject({
    required String title,
    required String make,
    required String model,
    int? year,
    String? notes,
  }) async {
    final response = await _client.post(
      _uri('carprojects'),
      headers: await _headers(),
      body: jsonEncode({
        'title': title,
        'make': make,
        'model': model,
        'year': year,
        'notes': notes,
      }),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      return CarProject.fromJson(jsonDecode(response.body));
    }
    throw Exception('Failed to create car project.');
  }

  Future<CarProject> updateProject(
    String projectId, {
    String? title,
    String? make,
    String? model,
    int? year,
    String? notes,
    bool? isArchived,
  }) async {
    final response = await _client.put(
      _uri('carprojects/$projectId'),
      headers: await _headers(),
      body: jsonEncode({
        'title': title,
        'make': make,
        'model': model,
        'year': year,
        'notes': notes,
        'isArchived': isArchived,
      }),
    );

    if (response.statusCode == 200) {
      return CarProject.fromJson(jsonDecode(response.body));
    }
    throw Exception('Failed to update project.');
  }

  Future<bool> deleteProject(String projectId) async {
    final response = await _client.delete(
      _uri('carprojects/$projectId'),
      headers: await _headers(),
    );
    return response.statusCode == 204 || response.statusCode == 200;
  }

  Future<bool> uploadProjectImage(String projectId, Uint8List bytes, String filename) async {
    final token = await AuthStorage.getAccessToken();
    final request = http.MultipartRequest('POST', _uri('carprojects/$projectId/image'));

    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    request.files.add(http.MultipartFile.fromBytes(
      'file',
      bytes,
      filename: filename,
    ));

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return true;
    }
    throw Exception('Failed to upload image. (${response.body})');
  }

  // --- 3. TUNING & AI GENERATIONS ---
  Future<List<TuningStyle>> getTuningStyles() async {
    final response = await _client.get(
      _uri('tuning/styles'),
      headers: await _headers(needsAuth: false),
    );

    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list.map((e) => TuningStyle.fromJson(e as Map<String, dynamic>)).toList();
    }
    return [];
  }

  Future<GenerationRequest> generateTuning({
    required String carProjectId,
    required String prompt,
    required String style,
    String? targetParts,
    String resolution = '1024x1024',
  }) async {
    final response = await _client.post(
      _uri('tuning/generate'),
      headers: await _headers(),
      body: jsonEncode({
        'carProjectId': carProjectId,
        'prompt': prompt,
        'style': style,
        'targetParts': targetParts,
        'resolution': resolution,
      }),
    );

    final data = jsonDecode(response.body);
    if (response.statusCode == 201 || response.statusCode == 200) {
      return GenerationRequest.fromJson(data);
    }
    throw Exception(data['message'] ?? 'Tuning generation failed.');
  }

  Future<GenerationRequest> getTuningRequest(String requestId) async {
    final response = await _client.get(
      _uri('tuning/requests/$requestId'),
      headers: await _headers(),
    );

    if (response.statusCode == 200) {
      return GenerationRequest.fromJson(jsonDecode(response.body));
    }
    throw Exception('Generation request not found.');
  }

  Future<List<GenerationRequest>> getTuningHistory({int page = 1, int pageSize = 30}) async {
    final response = await _client.get(
      _uri('tuning/history', {
        'page': page.toString(),
        'pageSize': pageSize.toString(),
      }),
      headers: await _headers(),
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final items = json['items'] as List<dynamic>? ?? [];
      return items.map((e) => GenerationRequest.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to load history.');
  }

  Future<bool> toggleFavorite(String imageId) async {
    final response = await _client.post(
      _uri('tuning/images/$imageId/favorite'),
      headers: await _headers(),
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      return json['isFavorite'] as bool? ?? false;
    }
    return false;
  }

  // --- 4. CREDITS & MONETIZATION ---
  Future<int> getCreditBalance() async {
    final response = await _client.get(
      _uri('credits/balance'),
      headers: await _headers(),
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      return json['availableCredits'] as int? ?? 0;
    }
    return 0;
  }

  Future<List<CreditTransactionModel>> getCreditTransactions({int page = 1, int pageSize = 30}) async {
    final response = await _client.get(
      _uri('credits/transactions', {
        'page': page.toString(),
        'pageSize': pageSize.toString(),
      }),
      headers: await _headers(),
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final items = json['items'] as List<dynamic>? ?? [];
      return items.map((e) => CreditTransactionModel.fromJson(e as Map<String, dynamic>)).toList();
    }
    return [];
  }

  Future<List<CreditPackage>> getCreditPackages() async {
    final response = await _client.get(
      _uri('credits/packages'),
      headers: await _headers(needsAuth: false),
    );

    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list.map((e) => CreditPackage.fromJson(e as Map<String, dynamic>)).toList();
    }
    return [];
  }

  Future<int> purchasePackage(String packageId, {String paymentProvider = 'Simulated'}) async {
    final response = await _client.post(
      _uri('credits/purchase'),
      headers: await _headers(),
      body: jsonEncode({
        'packageId': packageId,
        'paymentProvider': paymentProvider,
        'idempotencyKey': 'IDEM-${DateTime.now().millisecondsSinceEpoch}',
      }),
    );

    final data = jsonDecode(response.body);
    if (response.statusCode == 200) {
      return data['newBalance'] as int? ?? 0;
    }
    throw Exception(data['message'] ?? 'Purchase failed.');
  }

  // --- 5. NOTIFICATIONS ---
  Future<List<AppNotification>> getNotifications() async {
    final response = await _client.get(
      _uri('notifications'),
      headers: await _headers(),
    );

    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list.map((e) => AppNotification.fromJson(e as Map<String, dynamic>)).toList();
    }
    return [];
  }

  Future<bool> markNotificationAsRead(String id) async {
    final response = await _client.post(
      _uri('notifications/$id/read'),
      headers: await _headers(),
    );
    return response.statusCode == 200;
  }
}
