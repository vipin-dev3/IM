import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../core/config.dart';

class AiResponse {
  final String answer;
  final List<dynamic> data;
  final String? query;

  AiResponse({required this.answer, required this.data, this.query});

  factory AiResponse.fromJson(Map<String, dynamic> json) {
    return AiResponse(
      answer: json['answer'] ?? 'No response received.',
      data: json['data'] ?? [],
      query: json['query'],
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
        throw Exception(data['error'] ?? 'Failed to get response from AI Assistant');
      }
    } catch (e) {
      if (e is http.ClientException) {
        throw Exception('Network error. Please check your connection.');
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
        throw Exception(data['error'] ?? 'Failed to get product suggestions');
      }
    } catch (e) {
      rethrow;
    }
  }
}
