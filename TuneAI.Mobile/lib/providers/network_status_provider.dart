import 'package:flutter/foundation.dart';
import '../services/api_service.dart';

/// Tracks API reachability for offline banner / retry UX (no extra packages).
class NetworkStatusProvider extends ChangeNotifier {
  final ApiService _api;
  bool _isOffline = false;
  String? _lastError;
  bool _probing = false;

  NetworkStatusProvider(this._api) {
    _api.onNetworkEvent = _onNetworkEvent;
  }

  bool get isOffline => _isOffline;
  String? get lastError => _lastError;
  bool get isProbing => _probing;

  void _onNetworkEvent({required bool online, String? detail}) {
    if (online) {
      if (!_isOffline && _lastError == null) return;
      _isOffline = false;
      _lastError = null;
      notifyListeners();
      return;
    }
    if (_isOffline && _lastError == detail) return;
    _isOffline = true;
    _lastError = detail;
    notifyListeners();
  }

  Future<bool> probe() async {
    _probing = true;
    notifyListeners();
    try {
      final ok = await _api.pingHealth();
      _onNetworkEvent(online: ok, detail: ok ? null : 'Health check failed');
      return ok;
    } finally {
      _probing = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    if (_api.onNetworkEvent == _onNetworkEvent) {
      _api.onNetworkEvent = null;
    }
    super.dispose();
  }
}
