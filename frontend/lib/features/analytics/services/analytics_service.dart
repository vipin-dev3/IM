import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../../../core/config/app_config.dart';
import '../../../core/demo/demo_store.dart';

class AnalyticsService {
  final String _baseUrl = '${AppConfig.baseUrl}/analytics';
  final _storage = const FlutterSecureStorage();

  Future<Map<String, String>> _headers() async {
    final token = await _storage.read(key: 'jwt_token');
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<List<Map<String, dynamic>>> getAuditLogs() async {
    if (DemoStore.instance.isDemoMode) {
      return List<Map<String, dynamic>>.from(DemoStore.instance.auditLogs);
    }

    final response = await http.get(Uri.parse('$_baseUrl/audit-logs'), headers: await _headers());
    if (response.statusCode == 200) {
      return List<Map<String, dynamic>>.from(jsonDecode(response.body));
    }
    return [];
  }

  Future<List<Map<String, dynamic>>> getGstSummary() async {
    if (DemoStore.instance.isDemoMode) {
      return DemoStore.instance.computeGstSummary();
    }

    final response = await http.get(Uri.parse('$_baseUrl/gst-summary'), headers: await _headers());
    if (response.statusCode == 200) {
      return List<Map<String, dynamic>>.from(jsonDecode(response.body));
    }
    return [];
  }
}
