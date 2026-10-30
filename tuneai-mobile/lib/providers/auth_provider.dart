import 'package:flutter/material.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../services/auth_storage.dart';

enum AuthStatus { uninitialized, authenticated, unauthenticated, loading }

class AuthProvider extends ChangeNotifier {
  final ApiService _apiService;
  AuthStatus _status = AuthStatus.uninitialized;
  UserProfile? _currentUser;
  String? _errorMessage;
  Future<void>? _initFuture;

  AuthProvider(this._apiService) {
    _initFuture = _initialize();
  }

  AuthStatus get status => _status;
  UserProfile? get currentUser => _currentUser;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _status == AuthStatus.authenticated && _currentUser != null;
  bool get isReady => _status != AuthStatus.uninitialized;

  /// Await until the first session restore / custom API URL load completes.
  Future<void> ensureInitialized() => _initFuture ?? Future.value();

  Future<void> _initialize() async {
    try {
      final customUrl = await AuthStorage.getCustomApiBaseUrl();
      if (customUrl != null && customUrl.isNotEmpty) {
        _apiService.updateBaseUrl(customUrl);
      }

      final token = await AuthStorage.getAccessToken();
      final savedUser = await AuthStorage.getUser();

      if (token != null && savedUser != null) {
        _apiService.setAuthToken(token);
        _currentUser = savedUser;
        _status = AuthStatus.authenticated;
        notifyListeners();

        try {
          final freshProfile = await _apiService.getProfile();
          _currentUser = freshProfile;
          await AuthStorage.saveUser(freshProfile);
          notifyListeners();
        } catch (_) {
          // Access token may be expired — attempt refresh once.
          final refreshed = await _apiService.refreshSession();
          if (refreshed != null) {
            _currentUser = UserProfile.fromJson(refreshed['user'] as Map<String, dynamic>);
            _status = AuthStatus.authenticated;
            notifyListeners();
          } else {
            await AuthStorage.clearAuthData();
            _apiService.setAuthToken(null);
            _currentUser = null;
            _status = AuthStatus.unauthenticated;
            notifyListeners();
          }
        }
      } else {
        _apiService.setAuthToken(null);
        _status = AuthStatus.unauthenticated;
        notifyListeners();
      }
    } catch (_) {
      _apiService.setAuthToken(null);
      _status = AuthStatus.unauthenticated;
      notifyListeners();
    }
  }

  Future<bool> register(String email, String password, String displayName) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _apiService.register(email, password, displayName);
      final accessToken = res['accessToken'] as String;
      final refreshToken = res['refreshToken'] as String;
      final user = UserProfile.fromJson(res['user'] as Map<String, dynamic>);

      await AuthStorage.saveAuthData(
        accessToken: accessToken,
        refreshToken: refreshToken,
        user: user,
      );

      _apiService.setAuthToken(accessToken);
      _currentUser = user;
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return false;
    }
  }

  Future<bool> login(String email, String password) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _apiService.login(email, password);
      final accessToken = res['accessToken'] as String;
      final refreshToken = res['refreshToken'] as String;
      final user = UserProfile.fromJson(res['user'] as Map<String, dynamic>);

      await AuthStorage.saveAuthData(
        accessToken: accessToken,
        refreshToken: refreshToken,
        user: user,
      );

      _apiService.setAuthToken(accessToken);
      _currentUser = user;
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateProfile({String? displayName, String? currentPassword, String? newPassword}) async {
    try {
      final updated = await _apiService.updateProfile(
        displayName: displayName,
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      _currentUser = updated;
      await AuthStorage.saveUser(updated);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  void updateCreditsLocally(int newCredits) {
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(availableCredits: newCredits);
      AuthStorage.saveUser(_currentUser!);
      notifyListeners();
    }
  }

  Future<void> logout() async {
    try {
      await _apiService.logout();
    } catch (_) {}
    await AuthStorage.clearAuthData();
    _apiService.setAuthToken(null);
    _currentUser = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<bool> deleteAccount() async {
    try {
      final success = await _apiService.deleteAccount();
      if (success) {
        await logout();
      }
      return success;
    } catch (_) {
      return false;
    }
  }
}
