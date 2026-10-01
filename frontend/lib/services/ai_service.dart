import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../core/config.dart';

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
    final token = await _secureStorage.read(key: 'jwt_token');
    if (token == null) throw Exception('Not authenticated');

    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/ai/suggest-product'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'productName': productName}),
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return data;
      } else {
        throw Exception(data['error'] ?? 'Failed to get suggestions');
      }
    } catch (e) {
      rethrow;
    }
  }
}

