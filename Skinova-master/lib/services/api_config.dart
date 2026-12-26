import 'package:flutter/foundation.dart';

class ApiConfig {
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static String? _customServerOrigin;

  /// Sets an optional runtime override (e.g. `http://192.168.1.10:5000` for physical devices).
  static void setCustomOrigin(String? origin) {
    if (origin == null || origin.trim().isEmpty) {
      _customServerOrigin = null;
      return;
    }
    String cleaned = origin.trim();
    if (cleaned.endsWith('/')) {
      cleaned = cleaned.substring(0, cleaned.length - 1);
    }
    if (cleaned.endsWith('/api')) {
      cleaned = cleaned.substring(0, cleaned.length - 4);
    }
    _customServerOrigin = cleaned;
  }

  static String? get customOrigin => _customServerOrigin;

  /// Base server origin without `/api` (used for resolving `/uploads/...` images).
  static String get serverOrigin {
    if (_customServerOrigin != null && _customServerOrigin!.isNotEmpty) {
      return _customServerOrigin!;
    }
    if (_envBaseUrl.isNotEmpty) {
      String cleaned = _envBaseUrl.trim();
      if (cleaned.endsWith('/')) {
        cleaned = cleaned.substring(0, cleaned.length - 1);
      }
      if (cleaned.endsWith('/api')) {
        cleaned = cleaned.substring(0, cleaned.length - 4);
      }
      return cleaned;
    }
    if (kIsWeb) {
      return 'http://localhost:5000';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5000';
    }
    return 'http://localhost:5000';
  }

  /// Base API endpoint (`.../api`).
  static String get apiBaseUrl => '$serverOrigin/api';

  /// Converts a relative path like `/uploads/scan-123.jpg` into a full URL.
  static String resolveImageUrl(String? urlOrPath) {
    if (urlOrPath == null || urlOrPath.trim().isEmpty) {
      return '';
    }
    final trimmed = urlOrPath.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('/')) {
      return '$serverOrigin$trimmed';
    }
    return '$serverOrigin/$trimmed';
  }
}
