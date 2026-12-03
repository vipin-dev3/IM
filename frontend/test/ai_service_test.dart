import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/ai/services/ai_service.dart';

void main() {
  group('AiService Structure', () {
    test('Service initialization', () {
      final service = AiService();
      expect(service, isNotNull);
    });

    test('AiResponse mapping', () {
      final json = {
        'answer': 'Hello',
        'data': [{'id': 1}],
        'query': 'SELECT *'
      };
      final response = AiResponse.fromJson(json);
      expect(response.answer, 'Hello');
      expect(response.data.length, 1);
      expect(response.query, 'SELECT *');
    });

    test('AiResponse handle empty data', () {
      final json = {
        'answer': 'No results',
        'data': [],
        'query': null
      };
      final response = AiResponse.fromJson(json);
      expect(response.answer, 'No results');
      expect(response.data, isEmpty);
      expect(response.query, isNull);
    });
  });
}
