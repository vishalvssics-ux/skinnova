import 'package:flutter/foundation.dart';
import 'package:flutter_skinova_/services/api_service.dart';

/// Manages dermatologists directory search and filtering from API.
class DoctorProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _doctors = [];
  bool _isLoading = false;
  String _selectedVisitFilter = 'All';
  String _searchQuery = '';
  String? _errorMessage;

  List<Map<String, dynamic>> get doctors => _doctors;
  bool get isLoading => _isLoading;
  String get selectedVisitFilter => _selectedVisitFilter;
  String get searchQuery => _searchQuery;
  String? get errorMessage => _errorMessage;

  Future<void> loadDoctors({String? query, String? visitFilter}) async {
    if (query != null) {
      _searchQuery = query.trim();
    }
    if (visitFilter != null) {
      _selectedVisitFilter = visitFilter;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await ApiService.getDoctors(
        query: _searchQuery,
        visitType: _selectedVisitFilter == 'All' ? null : _selectedVisitFilter,
      );
      final raw = res['doctors'];
      _doctors = raw is List
          ? raw
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : [];
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
