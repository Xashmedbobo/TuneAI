import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user.dart';

class AuthStorage {
  static const String _keyAccessToken = 'tuneai_access_token';
  static const String _keyRefreshToken = 'tuneai_refresh_token';
  static const String _keyUser = 'tuneai_current_user';
  static const String _keyOnboardingCompleted = 'tuneai_onboarding_completed';
  static const String _keyCustomApiBaseUrl = 'tuneai_custom_api_base_url';
  static const String _keyLocaleCode = 'tuneai_locale_code';
  static const String _keyThemeMode = 'tuneai_theme_mode';
  static const String _keyPushDeviceToken = 'tuneai_push_device_token';

  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions.defaultOptions,
  );

  /// Unit tests / environments without a secure-storage plugin channel.
  @visibleForTesting
  static bool useInsecurePrefsFallback = false;

  static Future<void> saveAuthData({
    required String accessToken,
    required String refreshToken,
    required UserProfile user,
  }) async {
    await _writeSecret(_keyAccessToken, accessToken);
    await _writeSecret(_keyRefreshToken, refreshToken);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUser, jsonEncode(user.toJson()));
  }

  static Future<String?> getAccessToken() async => _readSecret(_keyAccessToken);

  static Future<String?> getRefreshToken() async => _readSecret(_keyRefreshToken);

  static Future<UserProfile?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString(_keyUser);
    if (userJson == null) return null;
    try {
      return UserProfile.fromJson(jsonDecode(userJson) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveUser(UserProfile user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUser, jsonEncode(user.toJson()));
  }

  static Future<bool> isOnboardingCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyOnboardingCompleted) ?? false;
  }

  static Future<void> setOnboardingCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOnboardingCompleted, true);
  }

  static Future<String?> getCustomApiBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyCustomApiBaseUrl);
  }

  static Future<void> setCustomApiBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCustomApiBaseUrl, url);
  }

  static Future<void> clearCustomApiBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyCustomApiBaseUrl);
  }

  static Future<String?> getLocaleCode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyLocaleCode);
  }

  static Future<void> setLocaleCode(String code) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLocaleCode, code);
  }

  static Future<String?> getThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyThemeMode);
  }

  static Future<void> setThemeMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyThemeMode, mode);
  }

  /// Stable local device id used until real FCM/APNs tokens are wired.
  static Future<String> getOrCreatePushDeviceToken() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_keyPushDeviceToken);
    if (existing != null && existing.isNotEmpty) return existing;
    final token =
        'local-${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(1 << 32)}';
    await prefs.setString(_keyPushDeviceToken, token);
    return token;
  }

  static Future<String?> getPushDeviceToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyPushDeviceToken);
  }

  static Future<void> clearAuthData() async {
    await _deleteSecret(_keyAccessToken);
    await _deleteSecret(_keyRefreshToken);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyAccessToken);
    await prefs.remove(_keyRefreshToken);
    await prefs.remove(_keyUser);
  }

  static Future<void> _writeSecret(String key, String value) async {
    if (useInsecurePrefsFallback) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, value);
      return;
    }

    try {
      await _secureStorage.write(key: key, value: value);
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(key);
    } on MissingPluginException {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, value);
    }
  }

  static Future<String?> _readSecret(String key) async {
    if (useInsecurePrefsFallback) {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(key);
    }

    try {
      final secureValue = await _secureStorage.read(key: key);
      if (secureValue != null && secureValue.isNotEmpty) {
        return secureValue;
      }

      // One-time migration from older SharedPreferences plaintext tokens.
      final prefs = await SharedPreferences.getInstance();
      final legacy = prefs.getString(key);
      if (legacy != null && legacy.isNotEmpty) {
        await _secureStorage.write(key: key, value: legacy);
        await prefs.remove(key);
        return legacy;
      }
      return null;
    } on MissingPluginException {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(key);
    }
  }

  static Future<void> _deleteSecret(String key) async {
    if (useInsecurePrefsFallback) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(key);
      return;
    }

    try {
      await _secureStorage.delete(key: key);
    } on MissingPluginException {
      // ignore — prefs cleanup still runs in clearAuthData
    }
  }
}
