import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../models/car_project.dart';
import '../models/generation_request.dart';
import '../models/tuning_style.dart';
import '../services/api_service.dart';

enum TuningState { idle, submitting, polling, completed, failed }

class TuningProvider extends ChangeNotifier {
  final ApiService _apiService;

  List<TuningStyle> _styles = [];
  TuningStyle? _selectedStyle;
  final Set<String> _selectedParts = {};
  String _customPrompt = '';

  TuningState _state = TuningState.idle;
  GenerationRequest? _currentRequest;
  String? _errorMessage;
  List<GenerationRequest> _history = [];
  bool _isLoadingHistory = false;
  String? _historyError;

  TuningProvider(this._apiService) {
    _loadStyles();
  }

  List<TuningStyle> get styles => _styles;
  TuningStyle? get selectedStyle => _selectedStyle;
  Set<String> get selectedParts => _selectedParts;
  String get customPrompt => _customPrompt;
  TuningState get state => _state;
  GenerationRequest? get currentRequest => _currentRequest;
  String? get errorMessage => _errorMessage;
  List<GenerationRequest> get history => _history;
  bool get isLoadingHistory => _isLoadingHistory;
  String? get historyError => _historyError;

  Future<void> _loadStyles() async {
    try {
      final remote = await _apiService.getTuningStyles();
      if (remote.isNotEmpty) {
        _styles = remote;
        _selectedStyle = _styles.first;
        notifyListeners();
        return;
      }
    } catch (_) {
      // Fall through to offline catalog with backend-aligned ids.
    }
    _applyOfflineStyleCatalog();
  }

  void _applyOfflineStyleCatalog() {
    _styles = TuneAIConstants.styleCatalog
        .map(
          (entry) => TuningStyle(
            id: entry['id']!,
            name: entry['name']!,
            description: entry['desc']!,
            category: entry['tag']!,
            promptEnhancement: entry['name']!,
          ),
        )
        .toList();
    _selectedStyle = _styles.isNotEmpty ? _styles.first : null;
    notifyListeners();
  }

  /// Resolve a backend style id (or legacy display name) to a user-facing label.
  String styleDisplayName(String? styleIdOrName) {
    if (styleIdOrName == null || styleIdOrName.trim().isEmpty) return '';
    final key = styleIdOrName.trim();
    for (final style in _styles) {
      if (style.id == key || style.name == key) return style.name;
    }
    for (final entry in TuneAIConstants.styleCatalog) {
      if (entry['id'] == key || entry['name'] == key) return entry['name']!;
    }
    return key;
  }

  Future<void> ensureStylesLoaded() async {
    if (_styles.isNotEmpty && _selectedStyle != null) return;
    await _loadStyles();
  }

  void setStyle(TuningStyle style) {
    _selectedStyle = style;
    notifyListeners();
  }

  void togglePart(String part) {
    if (_selectedParts.contains(part)) {
      _selectedParts.remove(part);
    } else {
      _selectedParts.add(part);
    }
    notifyListeners();
  }

  void setCustomPrompt(String prompt) {
    _customPrompt = prompt;
    notifyListeners();
  }

  void resetTuningStudio() {
    _state = TuningState.idle;
    _currentRequest = null;
    _errorMessage = null;
    notifyListeners();
  }

  Future<GenerationRequest?> startTuningGeneration(CarProject project) async {
    if (_selectedStyle == null) {
      await ensureStylesLoaded();
    }
    if (_selectedStyle == null) {
      _errorMessage = 'Tuning styles are unavailable. Check your connection and try again.';
      _state = TuningState.failed;
      notifyListeners();
      return null;
    }

    _state = TuningState.submitting;
    _errorMessage = null;
    notifyListeners();

    try {
      final targetPartsString = _selectedParts.isEmpty ? null : _selectedParts.join(', ');
      var request = await _apiService.generateTuning(
        carProjectId: project.id,
        prompt: _customPrompt.isEmpty
            ? 'Aggressive aerodynamic package, lowered stance, custom forged wheels, and clean studio reflections.'
            : _customPrompt,
        // Prefer stable style id so backend PromptEnhancement lookup matches.
        style: _selectedStyle!.id,
        targetParts: targetPartsString,
      );

      _currentRequest = request;

      // Async API returns Processing/Pending — poll until terminal state.
      if (request.isProcessing) {
        _state = TuningState.polling;
        notifyListeners();
        request = await _pollUntilComplete(request.id);
        _currentRequest = request;
      }

      if (!request.isCompleted || request.generatedImageIds.isEmpty) {
        _errorMessage = request.errorMessage?.isNotEmpty == true
            ? request.errorMessage!
            : 'Generation did not complete with an image (status: ${request.status}).';
        _state = TuningState.failed;
        notifyListeners();
        return request;
      }

      _state = TuningState.completed;
      _history.insert(0, request);
      notifyListeners();
      return request;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _state = TuningState.failed;
      notifyListeners();
      return null;
    }
  }

  Future<GenerationRequest> _pollUntilComplete(String requestId) async {
    const maxAttempts = 90; // ~3 minutes at 2s interval
    const interval = Duration(seconds: 2);

    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      await Future.delayed(interval);
      final latest = await _apiService.getTuningRequest(requestId);
      _currentRequest = latest;
      notifyListeners();

      if (latest.isCompleted || latest.isFailed) {
        return latest;
      }
    }

    return GenerationRequest(
      id: requestId,
      carProjectId: _currentRequest?.carProjectId ?? '',
      userId: _currentRequest?.userId ?? '',
      prompt: _currentRequest?.prompt ?? '',
      style: _currentRequest?.style ?? '',
      targetParts: _currentRequest?.targetParts,
      resolution: _currentRequest?.resolution ?? '1024x1024',
      requestMode: _currentRequest?.requestMode ?? 'ImageToImageEdit',
      status: 'Failed',
      openAiModel: _currentRequest?.openAiModel ?? '',
      errorCode: 'CLIENT_POLL_TIMEOUT',
      errorMessage: 'Timed out waiting for the server to finish generation.',
      creditsCost: _currentRequest?.creditsCost ?? 1,
      createdAtUtc: _currentRequest?.createdAtUtc ?? DateTime.now(),
      completedAtUtc: DateTime.now(),
    );
  }

  void markGenerationIncomplete(String message) {
    _errorMessage = message;
    _state = TuningState.failed;
    notifyListeners();
  }

  Future<void> fetchHistory() async {
    _isLoadingHistory = true;
    _historyError = null;
    notifyListeners();

    try {
      _history = await _apiService.getTuningHistory();
    } catch (e) {
      _historyError = e.toString().replaceAll('Exception: ', '');
    } finally {
      _isLoadingHistory = false;
      notifyListeners();
    }
  }

  Future<bool> toggleFavorite(String imageId) async {
    try {
      final isFavorite = await _apiService.toggleFavorite(imageId);
      _syncFavoriteLocally(imageId, isFavorite);
      notifyListeners();
      return isFavorite;
    } catch (_) {
      return false;
    }
  }

  void _syncFavoriteLocally(String imageId, bool isFavorite) {
    GenerationRequest patch(GenerationRequest r) {
      final favs = List<String>.from(r.favoriteImageIds);
      if (isFavorite) {
        if (!favs.contains(imageId)) favs.add(imageId);
      } else {
        favs.remove(imageId);
      }
      return GenerationRequest(
        id: r.id,
        carProjectId: r.carProjectId,
        userId: r.userId,
        prompt: r.prompt,
        style: r.style,
        targetParts: r.targetParts,
        resolution: r.resolution,
        requestMode: r.requestMode,
        status: r.status,
        openAiModel: r.openAiModel,
        errorCode: r.errorCode,
        errorMessage: r.errorMessage,
        creditsCost: r.creditsCost,
        createdAtUtc: r.createdAtUtc,
        completedAtUtc: r.completedAtUtc,
        generatedImageIds: r.generatedImageIds,
        favoriteImageIds: favs,
      );
    }

    if (_currentRequest != null) {
      _currentRequest = patch(_currentRequest!);
    }
    _history = _history.map((r) {
      if (r.generatedImageIds.contains(imageId)) return patch(r);
      return r;
    }).toList();
  }
}
