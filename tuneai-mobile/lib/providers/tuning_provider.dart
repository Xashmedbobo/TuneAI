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
  final Set<String> _selectedParts = {'Widebody', 'Custom Forged Wheels'};
  String _customPrompt = '';

  TuningState _state = TuningState.idle;
  GenerationRequest? _currentRequest;
  String? _errorMessage;
  List<GenerationRequest> _history = [];
  bool _isLoadingHistory = false;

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

  Future<void> _loadStyles() async {
    try {
      _styles = await _apiService.getTuningStyles();
      if (_styles.isNotEmpty) {
        _selectedStyle = _styles.first;
      }
      notifyListeners();
    } catch (_) {
      // Fallback to static styles from constants if offline
      _styles = TuneAIConstants.tuningStyles
          .map((s) => TuningStyle(id: s.toLowerCase().replaceAll(' ', '_'), name: s, description: s, category: 'General', promptEnhancement: s))
          .toList();
      _selectedStyle = _styles.first;
      notifyListeners();
    }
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
    if (_selectedStyle == null) return null;

    _state = TuningState.submitting;
    _errorMessage = null;
    notifyListeners();

    try {
      final targetPartsString = _selectedParts.isEmpty ? null : _selectedParts.join(', ');
      final request = await _apiService.generateTuning(
        carProjectId: project.id,
        prompt: _customPrompt.isEmpty
            ? 'Aggressive aerodynamic package, lowered stance, custom forged wheels, and clean studio reflections.'
            : _customPrompt,
        style: _selectedStyle!.name,
        targetParts: targetPartsString,
      );

      _currentRequest = request;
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

  void markGenerationIncomplete(String message) {
    _errorMessage = message;
    _state = TuningState.failed;
    notifyListeners();
  }

  Future<void> fetchHistory() async {
    _isLoadingHistory = true;
    notifyListeners();

    try {
      _history = await _apiService.getTuningHistory();
    } catch (_) {
    } finally {
      _isLoadingHistory = false;
      notifyListeners();
    }
  }

  Future<bool> toggleFavorite(String imageId) async {
    try {
      return await _apiService.toggleFavorite(imageId);
    } catch (_) {
      return false;
    }
  }
}
