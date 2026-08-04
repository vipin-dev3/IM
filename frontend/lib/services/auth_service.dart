import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../core/config.dart';

class AuthSession {
  const AuthSession({required this.email, this.id, this.storeId});

  final String email;
  final int? id;
  final int? storeId;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      email: json['email']?.toString() ?? '',
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
      storeId: json['store_id'] is int ? json['store_id'] : int.tryParse(json['store_id']?.toString() ?? ''),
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

  Future<void> signUpWithEmailAndPassword({
    required String email,
    required String password,
    String? fullName,
    String? languageCode,
  }) async {
    try {
      final response = await _httpClient.post(
        Uri.parse('$_baseUrl/auth/signup'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'fullName': fullName ?? '',
          'email': email.trim(),
          'password': password,
        }),
      ).timeout(const Duration(seconds: 10));

      final data = _decodeResponse(response.body);

      if (response.statusCode == 429) {
        throw const AuthServiceException(
          'Too many attempts. Please try again in a few minutes.',
          code: 'too-many-requests',
        );
      }

      if (response.statusCode != 201) {
        throw AuthServiceException(
          data['error']?.toString() ?? 'Registration failed. Please try again.',
        );
      }
    } on AuthServiceException {
      rethrow;
    } catch (_) {
      throw const AuthServiceException(
        'Network error. Please check your connection and try again.',
      );
    }
  }

  Future<AuthSession> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) {
    return _authenticate(
      endpoint: '/auth/login',
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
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
      
      // If refresh fails (token revoked or expired), sign out
      await signOut();
      return false;
    } catch (e) {
      // Don't sign out on network error, just return false so the UI can retry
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
  }) async {
    try {
      final response = await _httpClient.post(
        Uri.parse('$_baseUrl$endpoint'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email.trim(),
          'password': password,
        }),
      ).timeout(const Duration(seconds: 10)); // Added timeout to prevent hanging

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
