import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';

import 'api_config.dart';
import 'session_manager.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiService {
  ApiService._();

  static const Duration _timeout = Duration(seconds: 25);

  static Map<String, String> _headers({bool jsonBody = true}) {
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (jsonBody) {
      headers['Content-Type'] = 'application/json';
    }
    final token = SessionManager.instance.token;
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  static Uri _uri(String path, [Map<String, String?>? query]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final rawUri = Uri.parse('${ApiConfig.apiBaseUrl}$cleanPath');
    if (query == null || query.isEmpty) return rawUri;

    final filtered = <String, String>{};
    query.forEach((key, value) {
      if (value != null && value.isNotEmpty) {
        filtered[key] = value;
      }
    });
    if (filtered.isEmpty) return rawUri;
    return rawUri.replace(queryParameters: filtered);
  }

  static Map<String, dynamic> _decodeResponse(http.Response response) {
    Map<String, dynamic> body = {};
    if (response.body.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          body = decoded;
        }
      } catch (_) {
        body = {'message': response.body};
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }

    final message = (body['message'] as String?) ??
        'Request failed with status ${response.statusCode}';
    throw ApiException(message, statusCode: response.statusCode);
  }

  static Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() requestFn,
  ) async {
    try {
      final response = await requestFn().timeout(_timeout);
      return _decodeResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(
        'Server connection timed out (${ApiConfig.serverOrigin}). Ensure the Skinova backend is running.',
      );
    } catch (e) {
      throw ApiException(
        'Unable to reach Skinova server (${ApiConfig.serverOrigin}). Ensure the Node/MongoDB backend is running.',
      );
    }
  }

  static MediaType _guessMediaType(String filename) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.png')) return MediaType('image', 'png');
    if (lower.endsWith('.webp')) return MediaType('image', 'webp');
    if (lower.endsWith('.heic')) return MediaType('image', 'heic');
    if (lower.endsWith('.heif')) return MediaType('image', 'heif');
    return MediaType('image', 'jpeg');
  }

  // ===========================================================================
  // 1. AUTHENTICATION & PASSWORD RECOVERY
  // ===========================================================================

  static Future<Map<String, dynamic>> register({
    required String fullName,
    required String email,
    required String password,
    required String confirmPassword,
    required bool agreedToDisclaimer,
  }) async {
    final data = await _send(
      () => http.post(
        _uri('/auth/register'),
        headers: _headers(),
        body: jsonEncode({
          'fullName': fullName.trim(),
          'email': email.trim(),
          'password': password,
          'confirmPassword': confirmPassword,
          'agreedToDisclaimer': agreedToDisclaimer,
        }),
      ),
    );

    final token = data['token'] as String?;
    final user = data['user'];
    if (token != null && user is Map) {
      await SessionManager.instance.saveSession(
        token: token,
        user: Map<String, dynamic>.from(user),
      );
    }
    return data;
  }

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final data = await _send(
      () => http.post(
        _uri('/auth/login'),
        headers: _headers(),
        body: jsonEncode({
          'email': email.trim(),
          'password': password,
        }),
      ),
    );

    final token = data['token'] as String?;
    final user = data['user'];
    if (token != null && user is Map) {
      await SessionManager.instance.saveSession(
        token: token,
        user: Map<String, dynamic>.from(user),
      );
    }
    return data;
  }

  static Future<Map<String, dynamic>> forgotPassword({
    required String email,
  }) {
    return _send(
      () => http.post(
        _uri('/auth/forgot-password'),
        headers: _headers(),
        body: jsonEncode({'email': email.trim()}),
      ),
    );
  }

  static Future<Map<String, dynamic>> resetPassword({
    required String token,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final data = await _send(
      () => http.post(
        _uri('/auth/reset-password'),
        headers: _headers(),
        body: jsonEncode({
          'token': token.trim(),
          'newPassword': newPassword,
          'confirmPassword': confirmPassword,
        }),
      ),
    );

    final authToken = data['token'] as String?;
    final user = data['user'];
    if (authToken != null && user is Map) {
      await SessionManager.instance.saveSession(
        token: authToken,
        user: Map<String, dynamic>.from(user),
      );
    }
    return data;
  }

  static Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final data = await _send(
      () => http.put(
        _uri('/auth/change-password'),
        headers: _headers(),
        body: jsonEncode({
          'currentPassword': currentPassword,
          'newPassword': newPassword,
          'confirmPassword': confirmPassword,
        }),
      ),
    );

    final newToken = data['token'] as String?;
    if (newToken != null && SessionManager.instance.user != null) {
      await SessionManager.instance.saveSession(
        token: newToken,
        user: SessionManager.instance.user!,
      );
    }
    return data;
  }

  static Future<void> logout() async {
    try {
      if (SessionManager.instance.isLoggedIn) {
        await http
            .post(_uri('/auth/logout'), headers: _headers())
            .timeout(const Duration(seconds: 5));
      }
    } catch (_) {
      // Always clear local session regardless of network state
    } finally {
      await SessionManager.instance.clearSession();
    }
  }

  // ===========================================================================
  // 2. HOME DASHBOARD & NOTIFICATIONS
  // ===========================================================================

  static Future<Map<String, dynamic>> getHomeDashboard() {
    return _send(() => http.get(_uri('/home/dashboard'), headers: _headers()));
  }

  static Future<Map<String, dynamic>> getNotifications() {
    return _send(() => http.get(_uri('/notifications'), headers: _headers()));
  }

  static Future<Map<String, dynamic>> markNotificationRead(String id) {
    return _send(
      () => http.patch(_uri('/notifications/$id/read'), headers: _headers()),
    );
  }

  static Future<Map<String, dynamic>> markAllNotificationsRead() {
    return _send(
      () => http.patch(_uri('/notifications/read-all'), headers: _headers()),
    );
  }

  static Future<Map<String, dynamic>> deleteNotification(String id) {
    return _send(
      () => http.delete(_uri('/notifications/$id'), headers: _headers()),
    );
  }

  // ===========================================================================
  // 3. SKIN SCAN, AI ANALYSIS, HISTORY & COMPARE SCANS
  // ===========================================================================

  static Future<Map<String, dynamic>> checkImageQuality(
    XFile imageFile, {
    bool discardAfterCheck = true,
  }) async {
    try {
      final request = http.MultipartRequest('POST', _uri('/scans/quality-check'));
      request.headers.addAll(_headers(jsonBody: false));
      request.fields['discardAfterCheck'] = discardAfterCheck.toString();

      final bytes = await imageFile.readAsBytes();
      final filename = imageFile.name.isNotEmpty ? imageFile.name : 'scan.jpg';
      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          bytes,
          filename: filename,
          contentType: _guessMediaType(filename),
        ),
      );

      final streamed = await request.send().timeout(_timeout);
      final response = await http.Response.fromStream(streamed);
      return _decodeResponse(response);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(
        'Unable to reach Skinova server (${ApiConfig.serverOrigin}) for image quality check.',
      );
    }
  }

  static Future<Map<String, dynamic>> analyzeScan({
    required XFile imageFile,
    String? location,
    String? notes,
  }) async {
    try {
      final request = http.MultipartRequest('POST', _uri('/scans/analyze'));
      request.headers.addAll(_headers(jsonBody: false));
      if (location != null && location.trim().isNotEmpty) {
        request.fields['location'] = location.trim();
      }
      if (notes != null && notes.trim().isNotEmpty) {
        request.fields['notes'] = notes.trim();
      }

      final bytes = await imageFile.readAsBytes();
      final filename = imageFile.name.isNotEmpty ? imageFile.name : 'scan.jpg';
      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          bytes,
          filename: filename,
          contentType: _guessMediaType(filename),
        ),
      );

      final streamed = await request.send().timeout(_timeout);
      final response = await http.Response.fromStream(streamed);
      return _decodeResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException('AI analysis request timed out. Please try again.');
    } catch (_) {
      throw ApiException(
        'Unable to connect to Skinova server (${ApiConfig.serverOrigin}).',
      );
    }
  }

  static Future<Map<String, dynamic>> getAssessments({
    String? riskLevel,
    String? location,
    bool? bookmarked,
  }) {
    return _send(
      () => http.get(
        _uri('/assessments', {
          'riskLevel': riskLevel,
          'location': location,
          'bookmarked': bookmarked == true ? 'true' : null,
        }),
        headers: _headers(),
      ),
    );
  }

  static Future<Map<String, dynamic>> getRecentAssessment() {
    return _send(
      () => http.get(_uri('/assessments/recent'), headers: _headers()),
    );
  }

  static Future<Map<String, dynamic>> getAssessmentById(String id) {
    return _send(
      () => http.get(_uri('/assessments/$id'), headers: _headers()),
    );
  }

  static Future<Map<String, dynamic>> updateAssessment(
    String id, {
    String? location,
    String? notes,
    String? title,
  }) {
    final payload = <String, dynamic>{};
    if (location != null) payload['location'] = location;
    if (notes != null) payload['notes'] = notes;
    if (title != null) payload['title'] = title;

    return _send(
      () => http.patch(
        _uri('/assessments/$id'),
        headers: _headers(),
        body: jsonEncode(payload),
      ),
    );
  }

  static Future<Map<String, dynamic>> toggleBookmark(
    String id, {
    bool? isBookmarked,
  }) {
    return _send(
      () => http.patch(
        _uri('/assessments/$id/bookmark'),
        headers: _headers(),
        body: jsonEncode({
          if (isBookmarked != null) 'isBookmarked': isBookmarked,
        }),
      ),
    );
  }

  static Future<Map<String, dynamic>> deleteAssessment(String id) {
    return _send(
      () => http.delete(_uri('/assessments/$id'), headers: _headers()),
    );
  }

  static Future<Map<String, dynamic>> compareScans({
    String? previousAssessmentId,
    String? currentAssessmentId,
    String? location,
  }) {
    return _send(
      () => http.post(
        _uri('/scans/compare'),
        headers: _headers(),
        body: jsonEncode({
          if (previousAssessmentId != null)
            'previousAssessmentId': previousAssessmentId,
          if (currentAssessmentId != null)
            'currentAssessmentId': currentAssessmentId,
          if (location != null) 'location': location,
        }),
      ),
    );
  }

  // ===========================================================================
  // 4. DOCTORS & APPOINTMENTS
  // ===========================================================================

  static Future<Map<String, dynamic>> getDoctors({
    String? query,
    String? category,
    String? visitType,
  }) {
    return _send(
      () => http.get(
        _uri('/doctors', {
          'q': query,
          'category': category,
          'visitType': visitType,
        }),
        headers: _headers(),
      ),
    );
  }

  static Future<Map<String, dynamic>> getDoctorById(String doctorId) {
    return _send(
      () => http.get(_uri('/doctors/$doctorId'), headers: _headers()),
    );
  }

  static Future<Map<String, dynamic>> getDoctorSlots(
    String doctorId,
    String date,
  ) {
    return _send(
      () => http.get(
        _uri('/doctors/$doctorId/slots', {'date': date}),
        headers: _headers(),
      ),
    );
  }

  static Future<Map<String, dynamic>> createAppointment({
    required String doctorId,
    required String visitType,
    required String appointmentDate,
    required String timeSlot,
    required bool shareAiReport,
    String? assessmentId,
    String? notes,
  }) {
    return _send(
      () => http.post(
        _uri('/appointments'),
        headers: _headers(),
        body: jsonEncode({
          'doctorId': doctorId,
          'visitType': visitType,
          'appointmentDate': appointmentDate,
          'timeSlot': timeSlot,
          'shareAiReport': shareAiReport,
          if (assessmentId != null) 'assessmentId': assessmentId,
          if (notes != null) 'notes': notes,
        }),
      ),
    );
  }

  static Future<Map<String, dynamic>> getAppointments({String? status}) {
    return _send(
      () => http.get(
        _uri('/appointments', {'status': status}),
        headers: _headers(),
      ),
    );
  }

  static Future<Map<String, dynamic>> getAppointmentById(String id) {
    return _send(
      () => http.get(_uri('/appointments/$id'), headers: _headers()),
    );
  }

  static Future<Map<String, dynamic>> updateAppointment(
    String id, {
    String? visitType,
    String? appointmentDate,
    String? timeSlot,
    bool? shareAiReport,
    String? assessmentId,
    String? notes,
  }) {
    return _send(
      () => http.patch(
        _uri('/appointments/$id'),
        headers: _headers(),
        body: jsonEncode({
          if (visitType != null) 'visitType': visitType,
          if (appointmentDate != null) 'appointmentDate': appointmentDate,
          if (timeSlot != null) 'timeSlot': timeSlot,
          if (shareAiReport != null) 'shareAiReport': shareAiReport,
          if (assessmentId != null) 'assessmentId': assessmentId,
          if (notes != null) 'notes': notes,
        }),
      ),
    );
  }

  static Future<Map<String, dynamic>> cancelAppointment(
    String id, {
    String? reason,
  }) {
    return _send(
      () => http.patch(
        _uri('/appointments/$id/cancel'),
        headers: _headers(),
        body: jsonEncode({if (reason != null) 'reason': reason}),
      ),
    );
  }

  // ===========================================================================
  // 5. SKIN EDUCATION (LEARN)
  // ===========================================================================

  static Future<Map<String, dynamic>> getEducation({String? section}) {
    return _send(
      () => http.get(
        _uri('/education', {'section': section}),
        headers: _headers(),
      ),
    );
  }

  static Future<Map<String, dynamic>> getDailySkinTip() {
    return _send(
      () => http.get(_uri('/education/daily-tip'), headers: _headers()),
    );
  }

  // ===========================================================================
  // 6. USER PROFILE, PREFERENCES, PRIVACY & FEEDBACK
  // ===========================================================================

  static Future<Map<String, dynamic>> getProfile() async {
    final data = await _send(
      () => http.get(_uri('/profile'), headers: _headers()),
    );
    final user = data['user'];
    if (user is Map) {
      await SessionManager.instance.updateUser(
        Map<String, dynamic>.from(user),
      );
    }
    return data;
  }

  static Future<Map<String, dynamic>> updateProfile({
    required String fullName,
    required String email,
    String? phone,
  }) async {
    final data = await _send(
      () => http.put(
        _uri('/profile'),
        headers: _headers(),
        body: jsonEncode({
          'fullName': fullName.trim(),
          'email': email.trim(),
          if (phone != null) 'phone': phone.trim(),
        }),
      ),
    );
    final user = data['user'];
    if (user is Map) {
      await SessionManager.instance.updateUser(
        Map<String, dynamic>.from(user),
      );
    }
    return data;
  }

  static Future<Map<String, dynamic>> updateNotificationPreferences({
    bool? assessmentNotification,
    bool? followupReminder,
  }) {
    return _send(
      () => http.patch(
        _uri('/profile/notifications'),
        headers: _headers(),
        body: jsonEncode({
          if (assessmentNotification != null)
            'assessmentNotification': assessmentNotification,
          if (followupReminder != null) 'followupReminder': followupReminder,
        }),
      ),
    );
  }

  static Future<Map<String, dynamic>> updatePrivacySettings({
    bool? shareDataForResearch,
    bool? storeImagesInCloud,
    bool? allowDoctorReportSharing,
  }) {
    return _send(
      () => http.patch(
        _uri('/profile/privacy'),
        headers: _headers(),
        body: jsonEncode({
          if (shareDataForResearch != null)
            'shareDataForResearch': shareDataForResearch,
          if (storeImagesInCloud != null)
            'storeImagesInCloud': storeImagesInCloud,
          if (allowDoctorReportSharing != null)
            'allowDoctorReportSharing': allowDoctorReportSharing,
        }),
      ),
    );
  }

  static Future<Map<String, dynamic>> exportUserData() {
    return _send(() => http.get(_uri('/profile/export'), headers: _headers()));
  }

  static Future<Map<String, dynamic>> deleteAccount() async {
    final data = await _send(
      () => http.delete(_uri('/profile'), headers: _headers()),
    );
    await SessionManager.instance.clearSession();
    return data;
  }

  static Future<Map<String, dynamic>> submitFeedback({
    required String message,
    String category = 'feedback',
    int? rating,
    String? subject,
  }) {
    return _send(
      () => http.post(
        _uri('/feedback'),
        headers: _headers(),
        body: jsonEncode({
          'category': category,
          if (rating != null) 'rating': rating,
          if (subject != null && subject.trim().isNotEmpty)
            'subject': subject.trim(),
          'message': message.trim(),
        }),
      ),
    );
  }

  static Future<Map<String, dynamic>> getMyFeedback() {
    return _send(() => http.get(_uri('/feedback'), headers: _headers()));
  }
}
