import 'dart:io';
import 'package:flutter/foundation.dart';

class AppConfig {
  // IMPORTANT: Set this to your computer's IPv4 address for physical mobile testing
  // Use '10.0.2.2' for Android Emulators
  static const String _hostIp = 'YOUR_COMPUTER_IP';

  static String get baseUrl {
    // kIsWeb is true when running on Chrome/Web
    if (kIsWeb) {
      return 'http://localhost:3000/api';
    }
    
    if (Platform.isAndroid) {
      // If you are on an emulator, use 10.0.2.2. 
      // If you are on a physical device, use $_hostIp.
      // CHANGE THIS to toggle between them.
      return 'http://$_hostIp:3000/api'; 
    }
    
    // For iOS simulators or Desktop apps
    return 'http://localhost:3000/api';
  }
}
