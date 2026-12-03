import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/auth/services/auth_service.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'auth_service_test.mocks.dart';

@GenerateMocks([FlutterSecureStorage, http.Client])
void main() {
  group('AuthSession Logic', () {
    test('AuthSession.fromJson should parse correctly', () {
      final json = {
        'id': 1,
        'email': 'test@example.com',
        'full_name': 'Test User',
        'role': 'owner',
        'store_id': 5,
      };
      
      final session = AuthSession.fromJson(json);
      
      expect(session.id, 1);
      expect(session.email, 'test@example.com');
      expect(session.storeId, 5);
    });
  });

  group('AuthService Structure', () {
    late MockFlutterSecureStorage mockStorage;
    late MockClient mockClient;

    setUp(() {
      mockStorage = MockFlutterSecureStorage();
      mockClient = MockClient();
      
      // Stub the initial load call in constructor
      when(mockStorage.read(key: anyNamed('key'))).thenAnswer((_) async => null);
    });

    test('Service instance should be valid', () async {
      final authService = AuthService(
        secureStorage: mockStorage,
        httpClient: mockClient,
      );
      expect(authService, isNotNull);
      expect(authService.authStateChanges, isNotNull);
    });
  });
}
