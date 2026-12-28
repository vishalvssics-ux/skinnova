import 'package:flutter/foundation.dart';
import 'package:flutter_skinova_/services/api_service.dart';
import 'package:flutter_skinova_/services/session_manager.dart';

/// Manages user profile, stats, preferences, appointments, and feedback via API.
class ProfileProvider extends ChangeNotifier {
  bool _assessmentNotification = true;
  bool _followupReminder = true;
  bool _shareDataForResearch = false;
  bool _storeImagesInCloud = true;
  bool _allowDoctorReportSharing = true;

  int _totalAssessments = 0;
  int _upcomingAppointments = 0;
  List<Map<String, dynamic>> _appointments = [];

  bool _isLoading = false;
  bool _isLoadingAppointments = false;
  String? _errorMessage;

  bool get assessmentNotification => _assessmentNotification;
  bool get followupReminder => _followupReminder;
  bool get shareDataForResearch => _shareDataForResearch;
  bool get storeImagesInCloud => _storeImagesInCloud;
  bool get allowDoctorReportSharing => _allowDoctorReportSharing;
  int get totalAssessments => _totalAssessments;
  int get upcomingAppointments => _upcomingAppointments;
  List<Map<String, dynamic>> get appointments => _appointments;
  bool get isLoading => _isLoading;
  bool get isLoadingAppointments => _isLoadingAppointments;
  String? get errorMessage => _errorMessage;

  void syncFromSession() {
    final user = SessionManager.instance.user;
    if (user == null) {
      _totalAssessments = 0;
      _upcomingAppointments = 0;
      _appointments = [];
      return;
    }

    final notif = user['notificationPreferences'];
    if (notif is Map) {
      _assessmentNotification = notif['assessmentNotification'] != false;
      _followupReminder = notif['followupReminder'] != false;
    }

    final privacy = user['privacySettings'];
    if (privacy is Map) {
      _shareDataForResearch = privacy['shareDataForResearch'] == true;
      _storeImagesInCloud = privacy['storeImagesInCloud'] != false;
      _allowDoctorReportSharing = privacy['allowDoctorReportSharing'] != false;
    }
  }

  Future<void> loadProfile() async {
    syncFromSession();
    if (!SessionManager.instance.isLoggedIn) {
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await ApiService.getProfile();
      syncFromSession();
      final stats = res['stats'];
      if (stats is Map) {
        _totalAssessments = (stats['totalAssessments'] as num?)?.toInt() ?? 0;
        _upcomingAppointments =
            (stats['upcomingAppointments'] as num?)?.toInt() ?? 0;
      }
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateProfile({
    required String fullName,
    required String email,
    required String phone,
  }) async {
    try {
      await ApiService.updateProfile(
        fullName: fullName,
        email: email,
        phone: phone,
      );
      syncFromSession();
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateNotifications({
    bool? assessment,
    bool? followup,
  }) async {
    final prevAssessment = _assessmentNotification;
    final prevFollowup = _followupReminder;
    if (assessment != null) _assessmentNotification = assessment;
    if (followup != null) _followupReminder = followup;
    notifyListeners();

    try {
      await ApiService.updateNotificationPreferences(
        assessmentNotification: assessment,
        followupReminder: followup,
      );
      syncFromSession();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _assessmentNotification = prevAssessment;
      _followupReminder = prevFollowup;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updatePrivacy({
    required bool shareResearch,
    required bool storeCloud,
    required bool allowDoctorSharing,
  }) async {
    final prevResearch = _shareDataForResearch;
    final prevCloud = _storeImagesInCloud;
    final prevDocShare = _allowDoctorReportSharing;

    _shareDataForResearch = shareResearch;
    _storeImagesInCloud = storeCloud;
    _allowDoctorReportSharing = allowDoctorSharing;
    notifyListeners();

    try {
      await ApiService.updatePrivacySettings(
        shareDataForResearch: shareResearch,
        storeImagesInCloud: storeCloud,
        allowDoctorReportSharing: allowDoctorSharing,
      );
      syncFromSession();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _shareDataForResearch = prevResearch;
      _storeImagesInCloud = prevCloud;
      _allowDoctorReportSharing = prevDocShare;
      notifyListeners();
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> loadAppointments() async {
    _isLoadingAppointments = true;
    notifyListeners();

    try {
      final res = await ApiService.getAppointments();
      final raw = res['appointments'];
      _appointments = raw is List
          ? raw
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : [];
      return _appointments;
    } finally {
      _isLoadingAppointments = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> rescheduleAppointment(
    String id,
    String newIsoDate,
  ) async {
    final upd = await ApiService.updateAppointment(
      id,
      appointmentDate: newIsoDate,
    );
    SessionManager.instance.notifyDataChanged();
    return upd;
  }

  Future<void> cancelAppointment(String id) async {
    await ApiService.cancelAppointment(id);
    SessionManager.instance.notifyDataChanged();
    await loadProfile();
  }

  Future<Map<String, dynamic>> exportData() async {
    return ApiService.exportUserData();
  }

  Future<List<Map<String, dynamic>>> getMyFeedback() async {
    final res = await ApiService.getMyFeedback();
    if (res['feedback'] is List) {
      return (res['feedback'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return [];
  }

  Future<Map<String, dynamic>> submitFeedback({
    required int rating,
    required String message,
  }) async {
    return ApiService.submitFeedback(
      rating: rating,
      message: message,
    );
  }

  Future<void> logout() async {
    await ApiService.logout();
    syncFromSession();
    notifyListeners();
  }

  Future<Map<String, dynamic>> deleteAccount() async {
    final res = await ApiService.deleteAccount();
    syncFromSession();
    notifyListeners();
    return res;
  }
}
