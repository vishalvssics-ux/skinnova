import 'package:flutter/foundation.dart';
import 'package:flutter_skinova_/services/api_service.dart';
import 'package:flutter_skinova_/services/session_manager.dart';

/// Manages scan assessment history, single assessment details, and scan comparison.
class AssessmentProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _assessments = [];
  final Set<String> _selectedForCompare = {};
  bool _isLoading = false;
  String _activeFilter = 'All';
  String? _errorMessage;

  Map<String, dynamic>? _currentAssessment;
  bool _isLoadingDetail = false;
  bool _isTogglingBookmark = false;

  Map<String, dynamic>? _comparison;
  bool _isComparing = false;
  String? _compareError;

  List<Map<String, dynamic>> get assessments => _assessments;
  Set<String> get selectedForCompare => _selectedForCompare;
  bool get isLoading => _isLoading;
  String get activeFilter => _activeFilter;
  String? get errorMessage => _errorMessage;

  Map<String, dynamic>? get currentAssessment => _currentAssessment;
  bool get isLoadingDetail => _isLoadingDetail;
  bool get isTogglingBookmark => _isTogglingBookmark;

  Map<String, dynamic>? get comparison => _comparison;
  bool get isComparing => _isComparing;
  String? get compareError => _compareError;

  Future<void> loadAssessments({String? filter}) async {
    if (filter != null) {
      _activeFilter = filter;
    }

    if (!SessionManager.instance.isLoggedIn) {
      _assessments = [];
      _selectedForCompare.clear();
      _isLoading = false;
      _errorMessage = null;
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await ApiService.getAssessments(
        bookmarked: _activeFilter == 'Bookmarked' ? true : null,
        riskLevel: (_activeFilter == 'High Risk' ||
                _activeFilter == 'Moderate Risk' ||
                _activeFilter == 'Low Risk')
            ? _activeFilter
            : null,
      );
      final rawList = res['assessments'];
      _assessments = rawList is List
          ? rawList
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : [];
      _selectedForCompare.removeWhere(
        (id) => !_assessments.any((a) => a['_id']?.toString() == id),
      );
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void toggleCompareSelection(String id) {
    if (id.isEmpty) return;
    if (_selectedForCompare.contains(id)) {
      _selectedForCompare.remove(id);
    } else if (_selectedForCompare.length < 2) {
      _selectedForCompare.add(id);
    }
    notifyListeners();
  }

  void clearCompareSelection() {
    _selectedForCompare.clear();
    notifyListeners();
  }

  Future<bool> toggleBookmark(String id) async {
    if (id.isEmpty) return false;
    _isTogglingBookmark = true;
    notifyListeners();

    try {
      final res = await ApiService.toggleBookmark(id);
      if (res['assessment'] is Map) {
        final updated = Map<String, dynamic>.from(res['assessment'] as Map);
        _syncAssessmentInLists(updated);
      }
      SessionManager.instance.notifyDataChanged();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _isTogglingBookmark = false;
      notifyListeners();
    }
  }

  Future<bool> updateAssessment(
    String id, {
    required String location,
    required String notes,
  }) async {
    try {
      final res = await ApiService.updateAssessment(
        id,
        location: location,
        notes: notes,
      );
      if (res['assessment'] is Map) {
        final updated = Map<String, dynamic>.from(res['assessment'] as Map);
        _syncAssessmentInLists(updated);
      }
      SessionManager.instance.notifyDataChanged();
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteAssessment(String id) async {
    try {
      await ApiService.deleteAssessment(id);
      _assessments.removeWhere((a) => (a['_id'] ?? '').toString() == id);
      _selectedForCompare.remove(id);
      if ((_currentAssessment?['_id'] ?? '').toString() == id) {
        _currentAssessment = null;
      }
      SessionManager.instance.notifyDataChanged();
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    }
  }

  void setCurrentAssessment(Map<String, dynamic>? assessment) {
    _currentAssessment =
        assessment != null ? Map<String, dynamic>.from(assessment) : null;
  }

  Future<void> refreshAssessmentById(String id) async {
    if (id.isEmpty || !SessionManager.instance.isLoggedIn) return;
    _isLoadingDetail = true;
    notifyListeners();

    try {
      final res = await ApiService.getAssessmentById(id);
      if (res['assessment'] is Map) {
        _currentAssessment =
            Map<String, dynamic>.from(res['assessment'] as Map);
        _syncAssessmentInLists(_currentAssessment!);
      }
    } catch (_) {
      // Keep snapshot if offline
    } finally {
      _isLoadingDetail = false;
      notifyListeners();
    }
  }

  Future<void> loadRecentAsCurrent() async {
    if (!SessionManager.instance.isLoggedIn) return;
    _isLoadingDetail = true;
    notifyListeners();

    try {
      final res = await ApiService.getRecentAssessment();
      if (res['assessment'] is Map) {
        _currentAssessment =
            Map<String, dynamic>.from(res['assessment'] as Map);
      }
    } catch (_) {
      // Handled by UI
    } finally {
      _isLoadingDetail = false;
      notifyListeners();
    }
  }

  Future<void> loadComparison({
    String? previousAssessmentId,
    String? currentAssessmentId,
  }) async {
    _isComparing = true;
    _compareError = null;
    _comparison = null;
    notifyListeners();

    try {
      final res = await ApiService.compareScans(
        previousAssessmentId: previousAssessmentId,
        currentAssessmentId: currentAssessmentId,
      );
      _comparison = res['comparison'] is Map
          ? Map<String, dynamic>.from(res['comparison'] as Map)
          : null;
    } on ApiException catch (e) {
      _compareError = e.message;
    } finally {
      _isComparing = false;
      notifyListeners();
    }
  }

  void _syncAssessmentInLists(Map<String, dynamic> updated) {
    final updatedId = (updated['_id'] ?? '').toString();
    if (updatedId.isEmpty) return;
    if ((_currentAssessment?['_id'] ?? '').toString() == updatedId) {
      _currentAssessment = updated;
    }
    final idx = _assessments.indexWhere(
      (a) => (a['_id'] ?? '').toString() == updatedId,
    );
    if (idx != -1) {
      _assessments[idx] = updated;
    }
  }
}
