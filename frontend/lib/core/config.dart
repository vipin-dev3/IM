import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';

class AppConfig {
  // Set this to your computer's IPv4 address for physical mobile testing, or '10.0.2.2' for Android Emulators
  static const String _hostIp = '10.0.2.2';

  static String get baseUrl {
    // When running in a web browser
    if (kIsWeb) {
      final origin = Uri.base.origin;
      // If served directly by backend or production domain, use same origin
      if (origin.contains(':3000') || (!origin.contains(':') && origin.startsWith('http'))) {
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

