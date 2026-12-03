import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../../../core/config/app_config.dart';
import '../../../core/demo/demo_store.dart';

class CustomerService {
  final String _baseUrl = '${AppConfig.baseUrl}/customers';
  final _storage = const FlutterSecureStorage();

  Future<Map<String, String>> _headers() async {
    final token = await _storage.read(key: 'jwt_token');
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<List<Map<String, dynamic>>> getCustomers() async {
    if (DemoStore.instance.isDemoMode) {
      return List<Map<String, dynamic>>.from(DemoStore.instance.customers);
    }

    final response = await http.get(Uri.parse(_baseUrl), headers: await _headers());
    if (response.statusCode == 200) {
      return List<Map<String, dynamic>>.from(jsonDecode(response.body));
    }
    throw Exception('Failed to load customers');
  }

  Future<void> createCustomer(Map<String, dynamic> payload) async {
    if (DemoStore.instance.isDemoMode) {
      final code = 'CUST-${(DemoStore.instance.customers.length + 1).toString().padLeft(3, '0')}';
      DemoStore.instance.customers.insert(0, {
        'id': DemoStore.instance.customers.length + 1,
        'customer_code': code,
        ...payload,
        'loyalty_points': 0,
        'credit_balance': double.tryParse(payload['credit_balance']?.toString() ?? '') ?? 0.0,
        'total_spent': 0.0,
        'order_count': 0,
      });
      DemoStore.instance.addAuditLog(
        action: 'CUSTOMER_CREATED',
        entityType: 'CUSTOMER',
        entityId: code,
        details: 'Registered CRM profile for "${payload['name']}"',
      );
      return;
    }

    final response = await http.post(
      Uri.parse(_baseUrl),
      headers: await _headers(),
      body: jsonEncode(payload),
    );
    if (response.statusCode != 201) {
      throw Exception(jsonDecode(response.body)['error'] ?? 'Failed to add customer');
    }
  }

  Future<void> updateCustomer(int id, Map<String, dynamic> payload) async {
    if (DemoStore.instance.isDemoMode) {
      final idx = DemoStore.instance.customers.indexWhere((c) => c['id'] == id);
      if (idx >= 0) {
        DemoStore.instance.customers[idx] = {
          ...DemoStore.instance.customers[idx],
          ...payload,
        };
        DemoStore.instance.addAuditLog(
          action: 'CUSTOMER_UPDATED',
          entityType: 'CUSTOMER',
          entityId: DemoStore.instance.customers[idx]['customer_code']?.toString(),
          details: 'Updated credit/loyalty ledger for "${payload['name']}"',
        );
      }
      return;
    }

    final response = await http.put(
      Uri.parse('$_baseUrl/$id'),
      headers: await _headers(),
      body: jsonEncode(payload),
    );
    if (response.statusCode != 200) {
      throw Exception(jsonDecode(response.body)['error'] ?? 'Failed to update customer');
    }
  }

  Future<List<Map<String, dynamic>>> getCustomerOrders(int id, String customerName) async {
    if (DemoStore.instance.isDemoMode) {
      return DemoStore.instance.invoices
          .where((inv) => inv['customer_id']?.toString().toLowerCase() == customerName.toLowerCase())
          .toList();
    }

    final response = await http.get(Uri.parse('$_baseUrl/$id/orders'), headers: await _headers());
    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      return List<Map<String, dynamic>>.from(decoded['orders'] ?? []);
    }
    throw Exception('Failed to load order history');
  }
}
