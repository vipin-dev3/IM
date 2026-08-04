import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/config.dart';

class StoreService {
  final String _baseUrl = '${AppConfig.baseUrl}/store';
  final _storage = const FlutterSecureStorage();

  Future<Map<String, String>> _headers() async {
    final token = await _storage.read(key: 'jwt_token');
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>?> getStore() async {
    try {
      final response = await http.get(Uri.parse(_baseUrl), headers: await _headers()).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      if (response.statusCode == 404) {
        return {'_notFound': true};
      }
      return {'_error': 'Failed to load store: ${response.statusCode}'};
    } catch (e) {
      print('Get store error: $e');
      return {'_error': 'Connection error'};
    }
  }

  Future<Map<String, dynamic>?> createStore(Map<String, dynamic> storeData) async {
    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: await _headers(),
        body: jsonEncode(storeData),
      ).timeout(const Duration(seconds: 15));
      if (response.statusCode == 201 || response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {'error': jsonDecode(response.body)['error'] ?? 'Registration failed'};
    } catch (e) {
      print('Create store error: $e');
      return {'error': 'Network error'};
    }
  }

  Future<bool> updateStore(Map<String, dynamic> storeData) async {
    try {
      final response = await http.put(
        Uri.parse(_baseUrl),
        headers: await _headers(),
        body: jsonEncode(storeData),
      ).timeout(const Duration(seconds: 15));
      return response.statusCode == 200;
    } catch (e) {
      print('Update store error: $e');
      return false;
    }
  }
}
