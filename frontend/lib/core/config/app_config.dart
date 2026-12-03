import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';

class AppConfig {
  static const String _hostIp = '10.0.2.2';
  static const String _envApiUrl = String.fromEnvironment('API_URL');
  static String? _customApiUrl;

  static void setCustomApiUrl(String url) {
    _customApiUrl = url.trim();
  }

  static String get baseUrl {
    if (_customApiUrl != null && _customApiUrl!.isNotEmpty) {
      return _customApiUrl!;
    }

    if (_envApiUrl.isNotEmpty) {
      return _envApiUrl;
    }

    if (kIsWeb) {
      final origin = Uri.base.origin;
      final hostWithoutScheme = origin.replaceFirst(RegExp(r'^https?://'), '');
      if (origin.contains(':3000') || (!hostWithoutScheme.contains(':') && !origin.contains('github.io'))) {
        return '$origin/api';
      }
      return 'http://localhost:3000/api';
    }

    try {
      if (Platform.isAndroid) {
        return 'http://$_hostIp:3000/api';
      }
    } catch (_) {
      // Fallback
    }

    return 'http://localhost:3000/api';
  }
}
