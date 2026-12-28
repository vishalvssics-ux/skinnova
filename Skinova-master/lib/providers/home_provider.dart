import 'package:flutter/foundation.dart';
import 'package:flutter_skinova_/services/api_service.dart';

/// Manages Home dashboard data, daily skin tip, and notifications from API.
class HomeProvider extends ChangeNotifier {
  String _greeting = '';
  int _unreadNotificationsCount = 0;
  Map<String, dynamic>? _recentAssessment;
  Map<String, dynamic>? _dailySkinTip;
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = false;
  bool _isLoadingNotifications = false;
  String? _errorMessage;

  String get greeting =>
      _greeting.isNotEmpty ? _greeting : _computeLocalGreeting();
  int get unreadNotificationsCount => _unreadNotificationsCount;
  Map<String, dynamic>? get recentAssessment => _recentAssessment;
  Map<String, dynamic>? get dailySkinTip => _dailySkinTip;
  List<Map<String, dynamic>> get notifications => _notifications;
  bool get isLoading => _isLoading;
  bool get isLoadingNotifications => _isLoadingNotifications;
  String? get errorMessage => _errorMessage;

  String _computeLocalGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning,';
    if (hour < 17) return 'Good afternoon,';
    return 'Good evening,';
  }

  Future<void> loadDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await ApiService.getHomeDashboard();
      _greeting = (data['greeting'] as String?) ?? _computeLocalGreeting();
      _unreadNotificationsCount =
          (data['unreadNotificationsCount'] as num?)?.toInt() ?? 0;
      _recentAssessment = data['recentAssessment'] is Map
          ? Map<String, dynamic>.from(data['recentAssessment'] as Map)
          : null;
      _dailySkinTip = data['dailySkinTip'] is Map
          ? Map<String, dynamic>.from(data['dailySkinTip'] as Map)
          : null;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _greeting = _computeLocalGreeting();
    } catch (_) {
      _errorMessage = 'Unable to load dashboard data.';
      _greeting = _computeLocalGreeting();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<List<Map<String, dynamic>>> loadNotifications() async {
    _isLoadingNotifications = true;
    notifyListeners();

    try {
      final res = await ApiService.getNotifications();
      if (res['notifications'] is List) {
        _notifications = (res['notifications'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      } else {
        _notifications = [];
      }
      _unreadNotificationsCount =
          _notifications.where((n) => n['isRead'] != true).length;
      return _notifications;
    } finally {
      _isLoadingNotifications = false;
      notifyListeners();
    }
  }

  Future<void> markAllNotificationsRead() async {
    await ApiService.markAllNotificationsRead();
    for (final item in _notifications) {
      item['isRead'] = true;
    }
    _unreadNotificationsCount = 0;
    notifyListeners();
  }

  Future<void> deleteNotification(String id) async {
    if (id.isEmpty) return;
    await ApiService.deleteNotification(id);
    _notifications.removeWhere((n) => (n['_id'] ?? '').toString() == id);
    _unreadNotificationsCount =
        _notifications.where((n) => n['isRead'] != true).length;
    notifyListeners();
  }
}
