import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../../../core/config/app_config.dart';
import '../../../core/demo/demo_store.dart';

class SupplierService {
  final String _baseUrl = '${AppConfig.baseUrl}/suppliers';
  final _storage = const FlutterSecureStorage();

  Future<Map<String, String>> _headers() async {
    final token = await _storage.read(key: 'jwt_token');
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<List<Map<String, dynamic>>> getSuppliers() async {
    if (DemoStore.instance.isDemoMode) {
      return List<Map<String, dynamic>>.from(DemoStore.instance.suppliers);
    }

    final response = await http.get(Uri.parse(_baseUrl), headers: await _headers());
    if (response.statusCode == 200) {
      return List<Map<String, dynamic>>.from(jsonDecode(response.body));
    }
    throw Exception('Failed to load suppliers (${response.statusCode})');
  }

  Future<void> createSupplier(Map<String, dynamic> payload) async {
    if (DemoStore.instance.isDemoMode) {
      final newSup = {
        'id': DemoStore.instance.suppliers.length + 1,
        'supplier_code': 'SUP-${100 + DemoStore.instance.suppliers.length + 1}',
        ...payload,
        'po_count': 0,
        'total_purchased': 0.0,
      };
      DemoStore.instance.suppliers.insert(0, newSup);
      DemoStore.instance.addAuditLog(
        action: 'SUPPLIER_CREATED',
        entityType: 'SUPPLIER',
        entityId: newSup['supplier_code']?.toString(),
        details: 'Added vendor "${payload['name']}"',
      );
      return;
    }

    final response = await http.post(
      Uri.parse(_baseUrl),
      headers: await _headers(),
      body: jsonEncode(payload),
    );
    if (response.statusCode != 201) {
      throw Exception(jsonDecode(response.body)['error'] ?? 'Failed to add supplier');
    }
  }

  Future<void> deleteSupplier(int id) async {
    if (DemoStore.instance.isDemoMode) {
      DemoStore.instance.suppliers.removeWhere((s) => s['id'] == id);
      return;
    }

    final response = await http.delete(Uri.parse('$_baseUrl/$id'), headers: await _headers());
    if (response.statusCode != 200) {
      throw Exception('Failed to delete supplier');
    }
  }

  Future<List<Map<String, dynamic>>> getPurchaseOrders() async {
    if (DemoStore.instance.isDemoMode) {
      return List<Map<String, dynamic>>.from(DemoStore.instance.purchaseOrders);
    }

    final response = await http.get(Uri.parse('$_baseUrl/purchase-orders'), headers: await _headers());
    if (response.statusCode == 200) {
      return List<Map<String, dynamic>>.from(jsonDecode(response.body));
    }
    throw Exception('Failed to load purchase orders');
  }

  Future<void> createPurchaseOrder(Map<String, dynamic> payload) async {
    if (DemoStore.instance.isDemoMode) {
      final items = List<Map<String, dynamic>>.from(payload['items'] ?? []);
      final total = items.fold<double>(
        0.0,
        (sum, i) => sum + ((int.tryParse(i['qty'].toString()) ?? 0) * (double.tryParse(i['unit_cost'].toString()) ?? 0)),
      );
      final poId = 'PO-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
      DemoStore.instance.purchaseOrders.insert(0, {
        'po_id': poId,
        'supplier_id': payload['supplier_id'],
        'resolved_supplier_name': payload['supplier_name'] ?? 'Vendor',
        'status': 'PENDING',
        'total_amount': total,
        'notes': payload['notes'] ?? '',
        'created_at': DateTime.now().toIso8601String(),
        'items': items,
      });
      DemoStore.instance.addAuditLog(
        action: 'PO_CREATED',
        entityType: 'PURCHASE_ORDER',
        entityId: poId,
        details: 'Issued PO $poId to ${payload['supplier_name']} (₹${total.toStringAsFixed(2)})',
      );
      return;
    }

    final response = await http.post(
      Uri.parse('$_baseUrl/purchase-orders'),
      headers: await _headers(),
      body: jsonEncode(payload),
    );
    if (response.statusCode != 201) {
      throw Exception(jsonDecode(response.body)['error'] ?? 'Failed to create purchase order');
    }
  }

  Future<void> receivePurchaseOrder(String poId) async {
    if (DemoStore.instance.isDemoMode) {
      DemoStore.instance.receivePurchaseOrder(poId);
      return;
    }

    final response = await http.post(
      Uri.parse('$_baseUrl/purchase-orders/$poId/receive'),
      headers: await _headers(),
    );
    if (response.statusCode != 200) {
      throw Exception(jsonDecode(response.body)['error'] ?? 'Failed to receive PO');
    }
  }
}
