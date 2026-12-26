import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'api_config.dart';

/// Manages JWT token, logged-in user profile, and local file persistence.
class SessionManager extends ChangeNotifier {
  SessionManager._();

  static final SessionManager instance = SessionManager._();

  String? _token;
  Map<String, dynamic>? _user;
  bool _initialized = false;

  String? get token => _token;
  Map<String, dynamic>? get user => _user;
  bool get isLoggedIn => _token != null && _token!.isNotEmpty;
  bool get isInitialized => _initialized;

  String get userName => (_user?['fullName'] as String?)?.trim().isNotEmpty == true
      ? (_user!['fullName'] as String)
      : 'Guest User';

  String get userEmail => (_user?['email'] as String?) ?? '';

  Future<File?> _getSessionFile() async {
    if (kIsWeb) return null;
    try {
      final dir = await getApplicationSupportDirectory();
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return File('${dir.path}${Platform.pathSeparator}skinova_session.json');
    } catch (_) {
      return null;
    }
  }

  Future<void> init() async {
    if (_initialized) return;
    try {
      final file = await _getSessionFile();
      if (file != null && await file.exists()) {
        final raw = await file.readAsString();
        if (raw.trim().isNotEmpty) {
          final decoded = jsonDecode(raw);
          if (decoded is Map<String, dynamic>) {
            _token = decoded['token'] as String?;
            if (decoded['user'] is Map) {
              _user = Map<String, dynamic>.from(decoded['user'] as Map);
            }
            final savedOrigin = decoded['customOrigin'] as String?;
            if (savedOrigin != null && savedOrigin.isNotEmpty) {
              ApiConfig.setCustomOrigin(savedOrigin);
            }
          }
        }
      }
    } catch (_) {
      // Ignore corrupt cache and start clean
    } finally {
      _initialized = true;
      notifyListeners();
    }
  }

  Future<void> saveSession({
    required String token,
    required Map<String, dynamic> user,
  }) async {
    _token = token;
    _user = Map<String, dynamic>.from(user);
    await _persist();
    notifyListeners();
  }

  Future<void> updateUser(Map<String, dynamic> user) async {
    _user = Map<String, dynamic>.from(user);
    await _persist();
    notifyListeners();
  }

  Future<void> setCustomServerOrigin(String? origin) async {
    ApiConfig.setCustomOrigin(origin);
    await _persist();
    notifyListeners();
  }

  Future<void> clearSession() async {
    _token = null;
    _user = null;
    await _persist();
    notifyListeners();
  }

  /// Broadcasts data mutations (new scan, bookmark, deleted scan, booked visit) across tabs.
  void notifyDataChanged() {
    notifyListeners();
  }

  Future<void> _persist() async {
    try {
      final file = await _getSessionFile();
      if (file == null) return;
      final payload = jsonEncode({
        'token': _token,
        'user': _user,
        'customOrigin': ApiConfig.customOrigin,
      });
      await file.writeAsString(payload);
    } catch (_) {
      // Best-effort persistence
    }
  }
}
