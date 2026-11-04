import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';

class AppConfig {
  // Set this to your computer's IPv4 address for physical mobile testing, or '10.0.2.2' for Android Emulators
  static const String _hostIp = '10.0.2.2';

  // Support compile-time environment variable (--dart-define=API_URL=https://...)
  static const String _envApiUrl = String.fromEnvironment('API_URL');
  static String? _customApiUrl;

  static void setCustomApiUrl(String url) {
    _customApiUrl = url.trim();
  }

  static String get baseUrl {
    // 1. Explicit runtime override
    if (_customApiUrl != null && _customApiUrl!.isNotEmpty) {
      return _customApiUrl!;
    }

    // 2. Compile-time flag passed via --dart-define=API_URL=...
    if (_envApiUrl.isNotEmpty) {
      return _envApiUrl;
    }

    // 3. When running in a web browser
    if (kIsWeb) {
      final origin = Uri.base.origin;
      // If served directly by backend or production domain, use same origin
      final hostWithoutScheme = origin.replaceFirst(RegExp(r'^https?://'), '');
      if (origin.contains(':3000') || (!hostWithoutScheme.contains(':') && !origin.contains('github.io'))) {
        return '$origin/api';
      }
      // If running via Flutter dev server (different port), target backend on 3000
      return 'http://localhost:3000/api';
    }
    
    // Android Device / Emulator
    try {
      if (Platform.isAndroid) {
        return 'http://$_hostIp:3000/api';
      }
    } catch (_) {
      // Fallback
    }
    
    // Desktop apps or iOS
    return 'http://localhost:3000/api';
  }
}

