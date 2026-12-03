import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../../../core/config/app_config.dart';
import '../../../core/demo/demo_store.dart';

class AuthSession {
  const AuthSession({required this.email, this.id, this.storeId, this.isDemo = false});

  final String email;
  final int? id;
  final int? storeId;
  final bool isDemo;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      email: json['email']?.toString() ?? '',
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
      storeId: json['store_id'] is int ? json['store_id'] : int.tryParse(json['store_id']?.toString() ?? ''),
      isDemo: json['is_demo'] == true,
    );
  }
}

class AuthService {
  AuthService({
    FlutterSecureStorage? secureStorage,
    http.Client? httpClient,
    String? baseUrl,
  }) : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
       _httpClient = httpClient ?? http.Client(),
       _baseUrl = baseUrl ?? AppConfig.baseUrl {
    _loadStoredSession();
  }

  final FlutterSecureStorage _secureStorage;
  final http.Client _httpClient;
  final String _baseUrl;
  final _sessionController = StreamController<AuthSession?>.broadcast();

  AuthSession? _currentSession;

  Stream<AuthSession?> get authStateChanges => _sessionController.stream;

  AuthSession? get currentSession => _currentSession;

  void signInAsDemo() {
    DemoStore.instance.enterDemoMode();
    _setSession(const AuthSession(
      email: 'demo-owner@nexamart.io',
      id: 999,
      storeId: 1,
      isDemo: true,
    ));
  }

  Future<AuthSession> signUpWithEmailAndPassword({
    required String email,
    required String password,
    String? fullName,
    String? languageCode,
  }) {
    DemoStore.instance.exitDemoMode();
    return _authenticate(
      endpoint: '/auth/signup',
      email: email,
      password: password,
      fullName: fullName,
    );
  }

  Future<AuthSession> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) {
    DemoStore.instance.exitDemoMode();
    return _authenticate(
      endpoint: '/auth/login',
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    DemoStore.instance.exitDemoMode();
    await _secureStorage.delete(key: 'jwt_token');
    await _secureStorage.delete(key: 'refresh_token');
    await _secureStorage.delete(key: 'auth_email');
    await _secureStorage.delete(key: 'store_id');
    _setSession(null);
  }

  Future<void> dispose() async {
    await _sessionController.close();
    _httpClient.close();
  }

  Future<bool> refreshSession() async {
    if (_currentSession?.isDemo == true || DemoStore.instance.isDemoMode) return true;

    final refreshToken = await _secureStorage.read(key: 'refresh_token');
    if (refreshToken == null || refreshToken.isEmpty) {
      await signOut();
      return false;
    }

    try {
      final response = await _httpClient.post(
        Uri.parse('$_baseUrl/auth/refresh'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refreshToken': refreshToken}),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = _decodeResponse(response.body);
        final newAccessToken = data['accessToken']?.toString();
        if (newAccessToken != null && newAccessToken.isNotEmpty) {
          await _secureStorage.write(key: 'jwt_token', value: newAccessToken);
          return true;
        }
      }

      await signOut();
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<void> _loadStoredSession() async {
    final token = await _secureStorage.read(key: 'jwt_token');
    final email = await _secureStorage.read(key: 'auth_email');
    final storeIdStr = await _secureStorage.read(key: 'store_id');
    final storeId = storeIdStr != null ? int.tryParse(storeIdStr) : null;

    if (token != null && token.isNotEmpty) {
      _setSession(AuthSession(email: email ?? '', storeId: storeId));
    } else {
      _setSession(null);
    }
  }

  Future<AuthSession> _authenticate({
    required String endpoint,
    required String email,
    required String password,
    String? fullName,
  }) async {
    try {
      final response = await _httpClient.post(
        Uri.parse('$_baseUrl$endpoint'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email.trim(),
          'password': password,
          if (fullName != null && fullName.isNotEmpty) 'fullName': fullName,
        }),
      ).timeout(const Duration(seconds: 10));

      final data = _decodeResponse(response.body);

      if (response.statusCode == 429) {
        throw const AuthServiceException(
          'Too many attempts. Please try again in a few minutes.',
          code: 'too-many-requests',
        );
      }

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw AuthServiceException(
          data['error']?.toString() ?? 'Authentication failed. Please try again.',
        );
      }

      final token = data['token']?.toString() ?? data['accessToken']?.toString();
      final refreshToken = data['refreshToken']?.toString();

      if (token == null || token.isEmpty) {
        throw const AuthServiceException(
          'Authentication failed. Please try again.',
        );
      }

      final user = data['user'] is Map<String, dynamic>
          ? data['user'] as Map<String, dynamic>
          : <String, dynamic>{};
      final sessionEmail = user['email']?.toString() ?? email.trim();
      final storeId = user['store_id'] != null ? int.tryParse(user['store_id'].toString()) : null;

      await _secureStorage.write(key: 'jwt_token', value: token);
      if (refreshToken != null) {
        await _secureStorage.write(key: 'refresh_token', value: refreshToken);
      }
      await _secureStorage.write(key: 'auth_email', value: sessionEmail);
      if (storeId != null) {
        await _secureStorage.write(key: 'store_id', value: storeId.toString());
      } else {
        await _secureStorage.delete(key: 'store_id');
      }

      final session = AuthSession(email: sessionEmail, storeId: storeId);
      _setSession(session);
      return session;
    } on AuthServiceException {
      rethrow;
    } catch (_) {
      throw const AuthServiceException(
        'Network error. Please check your connection and try again.',
      );
    }
  }

  Map<String, dynamic> _decodeResponse(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
      return <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  void _setSession(AuthSession? session) {
    _currentSession = session;
    _sessionController.add(session);
  }

  Future<void> updateStoreId(int storeId, String? newToken) async {
    if (_currentSession == null) return;
    await _secureStorage.write(key: 'store_id', value: storeId.toString());
    if (newToken != null) {
      await _secureStorage.write(key: 'jwt_token', value: newToken);
    }
    _setSession(AuthSession(email: _currentSession!.email, storeId: storeId));
  }
}

class AuthServiceException implements Exception {
  const AuthServiceException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}
