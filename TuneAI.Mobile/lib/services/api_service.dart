import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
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
  static const Duration _defaultTimeout = Duration(seconds: 30);
  static const Duration _uploadTimeout = Duration(seconds: 90);
  static const Duration _generationTimeout = Duration(seconds: 150);

  String baseUrl;
  final http.Client _client = http.Client();
  String? _cachedToken;

  /// Wired by [NetworkStatusProvider] for offline banner.
  void Function({required bool online, String? detail})? onNetworkEvent;

  ApiService({String? baseUrl})
      : baseUrl = baseUrl ?? TuneAIConstants.defaultApiBaseUrl;

  String? get cachedToken => _cachedToken;

  void setAuthToken(String? token) {
    _cachedToken = token;
  }

  void updateBaseUrl(String newUrl) {
    if (newUrl.isNotEmpty) {
      baseUrl = newUrl.endsWith('/') ? newUrl.substring(0, newUrl.length - 1) : newUrl;
    }
  }

  Future<http.Response> _withTimeout(
    Future<http.Response> future, {
    Duration timeout = _defaultTimeout,
  }) {
    return future.timeout(
      timeout,
      onTimeout: () => throw Exception(
        'Request timed out after ${timeout.inSeconds}s. Check your internet connection.',
      ),
    );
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

  /// Grid/list thumbnail (server max-edge JPEG). Use full URLs for detail/result screens.
  String getProjectImageThumbUrl(String projectId, {int size = 256}) =>
      '$baseUrl/carprojects/$projectId/image/thumb?size=$size';
  String getGeneratedImageThumbUrl(String imageId, {int size = 256}) =>
      '$baseUrl/tuning/images/$imageId/thumb?size=$size';

  Future<Uint8List> downloadImageBytes(String url) async {
    final uri = Uri.parse(url);
    final response = await _sendAuthorized(
      (headers) => _client.get(uri, headers: headers),
    );
    if (response.statusCode == 200) {
      return response.bodyBytes;
    }
    if (response.statusCode == 401) {
      throw Exception('Session expired. Please sign in again.');
    }
    if (response.statusCode == 404) {
      throw Exception('Image not found.');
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

  /// Rotates refresh/access tokens. Returns null if the refresh token is invalid.
  Future<Map<String, dynamic>?> refreshSession() async {
    final refreshToken = await AuthStorage.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      return null;
    }

    final response = await _client.post(
      _uri('auth/refresh'),
      headers: await _headers(needsAuth: false),
      body: jsonEncode({'refreshToken': refreshToken}),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final accessToken = data['accessToken'] as String?;
      final newRefresh = data['refreshToken'] as String?;
      final userJson = data['user'] as Map<String, dynamic>?;
      if (accessToken == null || newRefresh == null || userJson == null) {
        return null;
      }
      final user = UserProfile.fromJson(userJson);
      await AuthStorage.saveAuthData(
        accessToken: accessToken,
        refreshToken: newRefresh,
        user: user,
      );
      setAuthToken(accessToken);
      return data;
    }
    return null;
  }

  Future<http.Response> _sendAuthorized(
    Future<http.Response> Function(Map<String, String> headers) send, {
    bool allowRefresh = true,
    Duration timeout = _defaultTimeout,
  }) async {
    try {
      var response = await _withTimeout(send(await _headers()), timeout: timeout);
      if (response.statusCode == 401 && allowRefresh) {
        final refreshed = await refreshSession();
        if (refreshed != null) {
          response = await _withTimeout(send(await _headers()), timeout: timeout);
        }
      }
      if (response.statusCode >= 200 && response.statusCode < 500) {
        _markOnline();
      }
      return response;
    } on SocketException catch (e) {
      _markOffline(e);
      throw Exception(_unreachableApiMessage(e));
    } on http.ClientException catch (e) {
      _markOffline(e);
      throw Exception(_unreachableApiMessage(e));
    } on HandshakeException catch (e) {
      _markOffline(e);
      throw Exception(_unreachableApiMessage(e));
    } on TimeoutException catch (e) {
      _markOffline(e);
      rethrow;
    }
  }

  String _unreachableApiMessage(Object error) {
    if (kDebugMode) {
      debugPrint('API unreachable: $error');
    }
    return 'OFFLINE: Cannot reach the server. Check your internet connection.';
  }

  void _markOnline() => onNetworkEvent?.call(online: true);

  void _markOffline(Object error) =>
      onNetworkEvent?.call(online: false, detail: error.toString());

  Future<T> _guardNetwork<T>(Future<T> Function() action) async {
    try {
      final result = await action();
      _markOnline();
      return result;
    } on SocketException catch (e) {
      _markOffline(e);
      throw Exception(_unreachableApiMessage(e));
    } on http.ClientException catch (e) {
      _markOffline(e);
      throw Exception(_unreachableApiMessage(e));
    } on HandshakeException catch (e) {
      _markOffline(e);
      throw Exception(_unreachableApiMessage(e));
    } on TimeoutException catch (e) {
      _markOffline(e);
      rethrow;
    } catch (e) {
      final msg = e.toString();
      if (msg.contains('timed out') || msg.contains('OFFLINE:')) {
        _markOffline(e);
      }
      rethrow;
    }
  }

  Future<bool> pingHealth() async {
    final detail = await getHealthDetail();
    return detail != null && detail['status'] != null;
  }

  /// Parses GET /api/health (DB + OpenAI readiness). Returns null when unreachable.
  Future<Map<String, dynamic>?> getHealthDetail() async {
    try {
      final response = await _withTimeout(
        _client.get(_uri('health'), headers: await _headers(needsAuth: false)),
        timeout: const Duration(seconds: 8),
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }
      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) return data;
      return null;
    } catch (_) {
      return null;
    }
  }

  // --- 1. AUTHENTICATION ---
  Future<Map<String, dynamic>> register(String email, String password, String displayName) async {
    return _guardNetwork(() async {
      final response = await _withTimeout(_client.post(
        _uri('auth/register'),
        headers: await _headers(needsAuth: false),
        body: jsonEncode({
          'email': email,
          'password': password,
          'displayName': displayName,
        }),
      ));

      final data = jsonDecode(response.body);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return data as Map<String, dynamic>;
      }
      throw Exception(data['message'] ?? 'Registration failed.');
    });
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    return _guardNetwork(() async {
      final response = await _withTimeout(_client.post(
        _uri('auth/login'),
        headers: await _headers(needsAuth: false),
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      ));

      final data = jsonDecode(response.body);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return data as Map<String, dynamic>;
      }
      throw Exception(data['message'] ?? 'Login failed. Check your credentials.');
    });
  }

  Future<Map<String, dynamic>> forgotPassword(String email) async {
    return _guardNetwork(() async {
      final response = await _withTimeout(_client.post(
        _uri('auth/forgot-password'),
        headers: await _headers(needsAuth: false),
        body: jsonEncode({'email': email}),
      ));
      final data = jsonDecode(response.body);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return data as Map<String, dynamic>;
      }
      throw Exception(data['message'] ?? 'Could not start password reset.');
    });
  }

  Future<void> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    return _guardNetwork(() async {
      final response = await _withTimeout(_client.post(
        _uri('auth/reset-password'),
        headers: await _headers(needsAuth: false),
        body: jsonEncode({
          'email': email,
          'token': token,
          'newPassword': newPassword,
        }),
      ));
      final data = jsonDecode(response.body);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return;
      }
      throw Exception(data['message'] ?? 'Password reset failed.');
    });
  }

  Future<UserProfile> getProfile() async {
    final response = await _sendAuthorized(
      (headers) => _client.get(_uri('auth/profile'), headers: headers),
    );

    if (response.statusCode == 200) {
      return UserProfile.fromJson(jsonDecode(response.body));
    }
    if (response.statusCode == 401) {
      throw Exception('Session expired. Please sign in again.');
    }
    throw Exception('Failed to load profile.');
  }

  Future<UserProfile> updateProfile({String? displayName, String? currentPassword, String? newPassword}) async {
    final response = await _sendAuthorized(
      (headers) => _client.put(
        _uri('auth/profile'),
        headers: headers,
        body: jsonEncode({
          'displayName': displayName,
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        }),
      ),
    );

    if (response.statusCode == 200) {
      return UserProfile.fromJson(jsonDecode(response.body));
    }
    final data = jsonDecode(response.body);
    throw Exception(data['message'] ?? 'Failed to update profile.');
  }

  Future<bool> deleteAccount() async {
    final response = await _sendAuthorized(
      (headers) => _client.delete(_uri('auth/account'), headers: headers),
    );
    if (response.statusCode == 204 || response.statusCode == 200) {
      return true;
    }
    String message = 'Failed to delete account.';
    try {
      final data = jsonDecode(response.body);
      if (data is Map && data['message'] is String) {
        message = data['message'] as String;
      }
    } catch (_) {}
    throw Exception(message);
  }

  // --- 2. CAR PROJECTS (MY GARAGE) ---
  Future<List<CarProject>> getProjects({int page = 1, int pageSize = 30, bool includeArchived = false}) async {
    final response = await _sendAuthorized(
      (headers) => _client.get(
        _uri('carprojects', {
          'page': page.toString(),
          'pageSize': pageSize.toString(),
          'includeArchived': includeArchived.toString(),
        }),
        headers: headers,
      ),
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final items = json['items'] as List<dynamic>? ?? [];
      return items.map((e) => CarProject.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to load car projects.');
  }

  Future<CarProject> getProject(String projectId) async {
    final response = await _sendAuthorized(
      (headers) => _client.get(_uri('carprojects/$projectId'), headers: headers),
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
    final response = await _sendAuthorized(
      (headers) => _client.post(
        _uri('carprojects'),
        headers: headers,
        body: jsonEncode({
          'title': title,
          'make': make,
          'model': model,
          'year': year,
          'notes': notes,
        }),
      ),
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
    final response = await _sendAuthorized(
      (headers) => _client.put(
        _uri('carprojects/$projectId'),
        headers: headers,
        body: jsonEncode({
          'title': title,
          'make': make,
          'model': model,
          'year': year,
          'notes': notes,
          'isArchived': isArchived,
        }),
      ),
    );

    if (response.statusCode == 200) {
      return CarProject.fromJson(jsonDecode(response.body));
    }
    throw Exception('Failed to update project.');
  }

  Future<bool> deleteProject(String projectId) async {
    final response = await _sendAuthorized(
      (headers) => _client.delete(_uri('carprojects/$projectId'), headers: headers),
    );
    return response.statusCode == 204 || response.statusCode == 200;
  }

  MediaType _guessImageMediaType(String filename, Uint8List bytes) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.png')) return MediaType('image', 'png');
    if (lower.endsWith('.webp')) return MediaType('image', 'webp');
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg') || lower.endsWith('.jfif')) {
      return MediaType('image', 'jpeg');
    }

    if (bytes.length >= 3 && bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
      return MediaType('image', 'jpeg');
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return MediaType('image', 'png');
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return MediaType('image', 'webp');
    }

    return MediaType('image', 'jpeg');
  }

  String _uploadErrorMessage(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['message'] != null) {
        return decoded['message'].toString();
      }
    } catch (_) {
      // Fall through to generic message.
    }
    return 'Failed to upload image.';
  }

  Future<bool> uploadProjectImage(String projectId, Uint8List bytes, String filename) async {
    Future<http.Response> sendUpload() async {
      final token = _cachedToken ?? await AuthStorage.getAccessToken();
      final request = http.MultipartRequest('POST', _uri('carprojects/$projectId/image'));
      request.headers['Accept'] = 'application/json';
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      final safeName = filename.trim().isEmpty ? 'vehicle.jpg' : filename.trim();
      request.files.add(http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: safeName,
        contentType: _guessImageMediaType(safeName, bytes),
      ));
      final streamedResponse = await request.send().timeout(_uploadTimeout);
      return http.Response.fromStream(streamedResponse);
    }

    var response = await sendUpload();
    if (response.statusCode == 401) {
      final refreshed = await refreshSession();
      if (refreshed != null) {
        response = await sendUpload();
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return true;
    }
    throw Exception(_uploadErrorMessage(response));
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
    throw Exception('Failed to load tuning styles (HTTP ${response.statusCode}).');
  }

  Future<GenerationRequest> generateTuning({
    required String carProjectId,
    required String prompt,
    required String style,
    String? targetParts,
    String? resolution,
  }) async {
    final payload = <String, dynamic>{
      'carProjectId': carProjectId,
      'prompt': prompt,
      'style': style,
      'targetParts': targetParts,
    };
    // Omit resolution so the server matches the uploaded photo size.
    if (resolution != null && resolution.isNotEmpty) {
      payload['resolution'] = resolution;
    }

    final response = await _sendAuthorized(
      (headers) => _client.post(
        _uri('tuning/generate'),
        headers: headers,
        body: jsonEncode(payload),
      ),
      timeout: _generationTimeout,
    );

    Map<String, dynamic>? data;
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) data = decoded;
      } catch (_) {}
    }

    // 202 Accepted = async enqueue; 201/200 kept for compatibility.
    if (response.statusCode == 202 || response.statusCode == 201 || response.statusCode == 200) {
      if (data == null) throw Exception('Tuning generation returned an empty response.');
      return GenerationRequest.fromJson(data);
    }
    if (response.statusCode == 402) {
      throw Exception(data?['message']?.toString() ?? 'Insufficient credits.');
    }
    if (response.statusCode == 409) {
      final activeId = data?['activeRequestId']?.toString();
      final message = data?['message']?.toString() ?? 'A generation is already in progress.';
      throw Exception(activeId != null && activeId.isNotEmpty ? '$message (active: $activeId)' : message);
    }
    throw Exception(data?['message']?.toString() ?? 'Tuning generation failed (HTTP ${response.statusCode}).');
  }

  Future<GenerationRequest> getTuningRequest(String requestId) async {
    final response = await _sendAuthorized(
      (headers) => _client.get(_uri('tuning/requests/$requestId'), headers: headers),
    );

    if (response.statusCode == 200) {
      return GenerationRequest.fromJson(jsonDecode(response.body));
    }
    throw Exception('Generation request not found.');
  }

  Future<List<GenerationRequest>> getTuningHistory({int page = 1, int pageSize = 30}) async {
    final response = await _sendAuthorized(
      (headers) => _client.get(
        _uri('tuning/history', {
          'page': page.toString(),
          'pageSize': pageSize.toString(),
        }),
        headers: headers,
      ),
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final items = json['items'] as List<dynamic>? ?? [];
      return items.map((e) => GenerationRequest.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to load history.');
  }

  Future<bool> toggleFavorite(String imageId) async {
    final response = await _sendAuthorized(
      (headers) => _client.post(_uri('tuning/images/$imageId/favorite'), headers: headers),
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      return json['isFavorite'] as bool? ?? false;
    }
    return false;
  }

  // --- 4. CREDITS & MONETIZATION ---
  Future<int> getCreditBalance() async {
    final response = await _sendAuthorized(
      (headers) => _client.get(_uri('credits/balance'), headers: headers),
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      return json['availableCredits'] as int? ?? 0;
    }
    if (response.statusCode == 401) {
      throw Exception('Session expired. Please sign in again.');
    }
    throw Exception('Failed to load credit balance (HTTP ${response.statusCode}).');
  }

  Future<List<CreditTransactionModel>> getCreditTransactions({int page = 1, int pageSize = 30}) async {
    final response = await _sendAuthorized(
      (headers) => _client.get(
        _uri('credits/transactions', {
          'page': page.toString(),
          'pageSize': pageSize.toString(),
        }),
        headers: headers,
      ),
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final items = json['items'] as List<dynamic>? ?? [];
      return items.map((e) => CreditTransactionModel.fromJson(e as Map<String, dynamic>)).toList();
    }
    if (response.statusCode == 401) {
      throw Exception('Session expired. Please sign in again.');
    }
    throw Exception('Failed to load credit transactions (HTTP ${response.statusCode}).');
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

  Future<int> purchasePackage(
    String packageId, {
    String paymentProvider = 'Simulated',
    String? idempotencyKey,
    String? externalTransactionId,
  }) async {
    final response = await _sendAuthorized(
      (headers) => _client.post(
        _uri('credits/purchase'),
        headers: headers,
        body: jsonEncode({
          'packageId': packageId,
          'paymentProvider': paymentProvider,
          'idempotencyKey': idempotencyKey ?? 'IDEM-$packageId-${DateTime.now().microsecondsSinceEpoch}',
          if (externalTransactionId != null && externalTransactionId.isNotEmpty)
            'externalTransactionId': externalTransactionId,
        }),
      ),
    );

    final data = jsonDecode(response.body);
    if (response.statusCode == 200) {
      return data['newBalance'] as int? ?? 0;
    }
    throw Exception(data['message'] ?? 'Purchase failed.');
  }

  // --- 5. NOTIFICATIONS ---
  Future<List<AppNotification>> getNotifications() async {
    final response = await _sendAuthorized(
      (headers) => _client.get(_uri('notifications'), headers: headers),
    );

    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list.map((e) => AppNotification.fromJson(e as Map<String, dynamic>)).toList();
    }
    return [];
  }

  Future<bool> markNotificationAsRead(String id) async {
    final response = await _sendAuthorized(
      (headers) => _client.post(_uri('notifications/$id/read'), headers: headers),
    );
    return response.statusCode == 200;
  }

  Future<void> registerPushDeviceToken(String deviceToken, {String platform = 'unknown'}) async {
    final response = await _sendAuthorized(
      (headers) => _client.post(
        _uri('notifications/device-token'),
        headers: headers,
        body: jsonEncode({
          'deviceToken': deviceToken,
          'platform': platform,
        }),
      ),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final data = jsonDecode(response.body);
      throw Exception(data['message'] ?? 'Failed to register push device.');
    }
  }

  Future<void> unregisterPushDeviceToken(String deviceToken) async {
    try {
      await _sendAuthorized(
        (headers) => _client.delete(
          _uri('notifications/device-token', {'deviceToken': deviceToken}),
          headers: headers,
        ),
      );
    } catch (_) {}
  }
}
