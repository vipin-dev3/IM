import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/config/app_config.dart';

void main() {
  group('AppConfig Verification', () {
    test('baseUrl should return a valid URL string', () {
      final url = AppConfig.baseUrl;
      expect(url, isNotEmpty);
      expect(url, startsWith('http'));
      expect(url, contains(':3000/api'));
    });
  });
}
