import 'package:flutter/foundation.dart';
import 'package:flutter_skinova_/services/api_service.dart';

/// Manages dermatological education content loaded from the Skinova API.
class EducationProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _abcdeGuide = [];
  String _sunTitle = '';
  String _sunDescription = '';
  List<Map<String, dynamic>> _conditions = [];
  List<Map<String, dynamic>> _faqs = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<Map<String, dynamic>> get abcdeGuide => _abcdeGuide;
  String get sunTitle => _sunTitle;
  String get sunDescription => _sunDescription;
  List<Map<String, dynamic>> get conditions => _conditions;
  List<Map<String, dynamic>> get faqs => _faqs;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadEducation() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await ApiService.getEducation();
      final edu = res['education'];
      if (edu is! Map) {
        _errorMessage = 'Education content is unavailable.';
        return;
      }

      if (edu['abcdeGuide'] is List) {
        _abcdeGuide = (edu['abcdeGuide'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }

      if (edu['sunProtection'] is List &&
          (edu['sunProtection'] as List).isNotEmpty) {
        final list = (edu['sunProtection'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        final cardItem = list.length > 1 ? list[1] : list.first;
        _sunTitle = (cardItem['title'] ?? '').toString();
        _sunDescription = (cardItem['description'] ?? '').toString();
      }

      if (edu['conditions'] is List) {
        _conditions = (edu['conditions'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }

      if (edu['faqs'] is List) {
        _faqs = (edu['faqs'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Unable to load educational guides.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
