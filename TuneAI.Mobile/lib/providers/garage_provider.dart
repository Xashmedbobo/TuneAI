import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/car_project.dart';
import '../services/api_service.dart';

class GarageProvider extends ChangeNotifier {
  final ApiService _apiService;
  List<CarProject> _projects = [];
  bool _isLoading = false;
  String? _errorMessage;
  CarProject? _selectedProject;

  GarageProvider(this._apiService);

  List<CarProject> get projects => _projects;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Latest project snapshot from the garage list, or [fallback] if not loaded yet.
  CarProject projectById(String id, {required CarProject fallback}) {
    for (final project in _projects) {
      if (project.id == id) return project;
    }
    if (_selectedProject?.id == id) return _selectedProject!;
    return fallback;
  }

  Future<void> fetchProjects({bool includeArchived = true}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Always load archived rows so garage Active/Archived tabs stay correct after refresh.
      _projects = await _apiService.getProjects(includeArchived: includeArchived);
      if (_selectedProject != null) {
        final match = _projects.where((p) => p.id == _selectedProject!.id);
        if (match.isNotEmpty) {
          _selectedProject = match.first;
        } else if (_selectedProject!.isArchived && !includeArchived) {
          _selectedProject = _projects.isNotEmpty ? _projects.first : null;
        }
      } else if (_projects.isNotEmpty) {
        final active = _projects.where((p) => !p.isArchived).toList();
        _selectedProject = active.isNotEmpty ? active.first : _projects.first;
      }
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<CarProject?> createProject({
    required String title,
    required String make,
    required String model,
    int? year,
    String? notes,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final newProject = await _apiService.createProject(
        title: title,
        make: make,
        model: model,
        year: year,
        notes: notes,
      );
      _projects.insert(0, newProject);
      _selectedProject = newProject;
      return newProject;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> uploadProjectPhoto(String projectId, Uint8List imageBytes, String filename) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _apiService.uploadProjectImage(projectId, imageBytes, filename);
      // Refresh project to get updated photo metadata
      final updated = await _apiService.getProject(projectId);
      final index = _projects.indexWhere((p) => p.id == projectId);
      if (index != -1) {
        _projects[index] = updated;
      }
      if (_selectedProject?.id == projectId) {
        _selectedProject = updated;
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateProject(
    String projectId, {
    String? title,
    String? make,
    String? model,
    int? year,
    String? notes,
    bool? isArchived,
  }) async {
    try {
      final updated = await _apiService.updateProject(
        projectId,
        title: title,
        make: make,
        model: model,
        year: year,
        notes: notes,
        isArchived: isArchived,
      );
      final index = _projects.indexWhere((p) => p.id == projectId);
      if (index != -1) {
        _projects[index] = updated;
      }
      if (_selectedProject?.id == projectId) {
        _selectedProject = updated;
      }
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteProject(String projectId) async {
    try {
      final success = await _apiService.deleteProject(projectId);
      if (success) {
        _projects.removeWhere((p) => p.id == projectId);
        if (_selectedProject?.id == projectId) {
          _selectedProject = _projects.isNotEmpty ? _projects.first : null;
        }
        notifyListeners();
      }
      return success;
    } catch (_) {
      return false;
    }
  }
}
