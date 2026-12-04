import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../../../core/config/app_config.dart';
import '../../../core/demo/demo_store.dart';

class AiResponse {
  final String answer;
  final List<dynamic> data;
  final String? query;
  final String? context;
  final bool chartable;
  final String visualType;
  final List<String> reasoning;

  AiResponse({
    required this.answer,
    required this.data,
    this.query,
    this.context,
    this.chartable = false,
    this.visualType = 'table',
    this.reasoning = const [],
  });

  factory AiResponse.fromJson(Map<String, dynamic> json) {
    final isChartable = json['chartable'] ?? false;
    final vType = json['visualType'] ?? (isChartable ? 'chart' : 'table');

    return AiResponse(
      answer: json['answer'] ?? 'No response received.',
      data: json['data'] ?? [],
      query: json['query'],
      context: json['context'],
      chartable: isChartable,
      visualType: vType,
      reasoning: List<String>.from(json['reasoning'] ?? []),
    );
  }
}

class AiService {
  final String _baseUrl = AppConfig.baseUrl;
  final _secureStorage = const FlutterSecureStorage();

  Future<AiResponse> queryAssistant(String prompt) async {
    if (DemoStore.instance.isDemoMode) {
      return _queryDemoEngine(prompt);
    }

    final token = await _secureStorage.read(key: 'jwt_token');
    if (token == null) throw Exception('Not authenticated');

    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/ai/query'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'prompt': prompt}),
      ).timeout(const Duration(seconds: 30));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return AiResponse.fromJson(data);
      } else {
        final errMsg = data['detail'] != null ? '${data['error']}: ${data['detail']}' : (data['error'] ?? 'Failed to get response from AI Assistant');
        throw Exception(errMsg);
      }
    } catch (e) {
      if (e is http.ClientException) {
        throw Exception('Network error. Ensure the backend is reachable.');
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> suggestProduct(String productName) async {
    if (DemoStore.instance.isDemoMode) {
      final lower = productName.toLowerCase();
      String category = 'Electronics';
      String sub = 'Mobile Phones';
      String mat = 'Metal';
      if (lower.contains('shirt') || lower.contains('shoe') || lower.contains('tee')) {
        category = 'Apparel & Clothing';
        sub = lower.contains('shoe') ? 'Shoes & Sandals' : 'Shirts & T-Shirts';
        mat = 'Cotton';
      } else if (lower.contains('coffee') || lower.contains('tea') || lower.contains('drink')) {
        category = 'Beverages';
        sub = 'Tea & Coffee';
        mat = 'Glass';
      } else if (lower.contains('pen') || lower.contains('book') || lower.contains('journal')) {
        category = 'Stationery';
        sub = 'Notebooks';
        mat = 'Paper';
      }
      return {'category': category, 'sub_category': sub, 'material': mat};
    }

    final token = await _secureStorage.read(key: 'jwt_token');
    if (token == null) throw Exception('Not authenticated');

    final response = await http.post(
      Uri.parse('$_baseUrl/ai/suggest-product'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'productName': productName}),
    ).timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);
    if (response.statusCode == 200) return data;
    throw Exception(data['error'] ?? 'Failed to get suggestions');
  }

  AiResponse _queryDemoEngine(String prompt) {
    final q = prompt.toLowerCase();
    final demo = DemoStore.instance;

    if (q.contains('low') || q.contains('less than') || q.contains('reorder')) {
      final lowItems = demo.products.where((p) {
        final qty = int.tryParse(p['total_quantity']?.toString() ?? '') ?? 0;
        return qty < 10;
      }).map((p) => {
        'product_name': p['product_name'],
        'sku': p['sku'],
        'quantity': p['total_quantity'],
      }).toList();

      return AiResponse(
        answer: 'Found ${lowItems.length} catalog SKUs currently holding fewer than 10 units in stock.',
        context: 'Demo BI Engine • Filter: stock < 10 units',
        visualType: 'chart',
        chartable: true,
        data: lowItems,
      );
    }

    if (q.contains('capital') || q.contains('category') || q.contains('valuation')) {
      final Map<String, double> byCat = {};
      for (final p in demo.products) {
        final cat = p['category_id']?.toString() ?? 'Other';
        final qty = int.tryParse(p['total_quantity']?.toString() ?? '') ?? 0;
        final cost = double.tryParse(p['cost']?.toString() ?? '') ?? 0.0;
        byCat[cat] = (byCat[cat] ?? 0.0) + (qty * cost);
      }
      final rows = byCat.entries
          .map((e) => {'category': e.key, 'capital_amount': e.value.toStringAsFixed(0)})
          .toList();

      return AiResponse(
        answer: 'Here is the tied-up inventory capital breakdown across ${rows.length} active categories.',
        context: 'Demo BI Engine • Grouped by category_id',
        visualType: 'chart',
        chartable: true,
        data: rows,
      );
    }

    if (q.contains('top') || q.contains('selling') || q.contains('sales') || q.contains('revenue')) {
      final Map<String, int> qtySold = {};
      double totalRevenue = 0;
      for (final inv in demo.invoices) {
        totalRevenue += double.tryParse(inv['total_amount']?.toString() ?? '') ?? 0;
        for (final li in (inv['items'] as List)) {
          final name = li['product_name']?.toString() ?? 'Item';
          qtySold[name] = (qtySold[name] ?? 0) + (int.tryParse(li['qty']?.toString() ?? '') ?? 0);
        }
      }
      final rows = qtySold.entries
          .map((e) => {'product_name': e.key, 'total_qty': e.value})
          .toList()
        ..sort((a, b) => (b['total_qty'] as int).compareTo(a['total_qty'] as int));

      return AiResponse(
        answer: 'Total recorded invoice revenue is ₹${totalRevenue.toStringAsFixed(2)} across ${demo.invoices.length} invoices.',
        context: 'Demo Insights Engine • Ranked by units cleared at Billing Desk',
        visualType: 'chart',
        chartable: true,
        data: rows,
      );
    }

    final catalogRows = demo.products
        .map((p) => {
              'product_name': p['product_name'],
              'brand': p['brand'],
              'mrp': p['mrp'],
              'stock': p['total_quantity'],
            })
        .toList();

    return AiResponse(
      answer: 'Showing live catalog overview (${catalogRows.length} active SKUs in NexaMart Demo).',
      context: 'Demo BI Engine • Full Catalog Query',
      visualType: 'table',
      chartable: false,
      data: catalogRows,
    );
  }
}
