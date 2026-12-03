import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../../../core/config/app_config.dart';
import '../../../core/demo/demo_store.dart';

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
    if (DemoStore.instance.isDemoMode) {
      return Map<String, dynamic>.from(DemoStore.instance.storeProfile);
    }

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
      return {'_error': 'Connection error'};
    }
  }

  Future<Map<String, dynamic>?> createStore(Map<String, dynamic> storeData) async {
    if (DemoStore.instance.isDemoMode) {
      DemoStore.instance.storeProfile = {
        ...DemoStore.instance.storeProfile,
        ...storeData,
      };
      return {'store_id': 1, 'store': DemoStore.instance.storeProfile};
    }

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
      return {'error': 'Network error'};
    }
  }

  Future<bool> updateStore(Map<String, dynamic> storeData) async {
    if (DemoStore.instance.isDemoMode) {
      DemoStore.instance.storeProfile = {
        ...DemoStore.instance.storeProfile,
        ...storeData,
      };
      DemoStore.instance.addAuditLog(
        action: 'STORE_UPDATED',
        entityType: 'STORE',
        entityId: '1',
        details: 'Updated demo store profile for "${storeData['store_name']}"',
      );
      return true;
    }

    try {
      final response = await http.put(
        Uri.parse(_baseUrl),
        headers: await _headers(),
        body: jsonEncode(storeData),
      ).timeout(const Duration(seconds: 15));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}
