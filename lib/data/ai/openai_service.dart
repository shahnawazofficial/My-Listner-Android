import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:my_listener/core/ai/ai_action.dart';

/// Calls the OpenAI Chat Completions API
class OpenAIService {
  const OpenAIService({required this.apiKey});

  final String apiKey;

  static const _model = 'gpt-4o-mini';
  static const _endpoint = 'https://api.openai.com/v1/chat/completions';

  Future<String> run({
    required AIAction action,
    required String title,
    required String content,
  }) async {
    if (apiKey.isEmpty) {
      throw const AIServiceException('OpenAI API key is not configured.');
    }

    final prompt = action.buildPrompt(title, content);

    final response = await http
        .post(
          Uri.parse(_endpoint),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $apiKey',
          },
          body: jsonEncode({
            'model': _model,
            'messages': [
              {'role': 'user', 'content': prompt},
            ],
            'temperature': 0.7,
            'max_tokens': 2048,
          }),
        )
        .timeout(const Duration(seconds: 60));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final text =
          data['choices'][0]['message']['content'] as String? ?? '';
      return text.trim();
    } else if (response.statusCode == 401) {
      throw const AIServiceException('Invalid OpenAI API key.');
    } else if (response.statusCode == 429) {
      throw const AIServiceException(
          'OpenAI rate limit reached. Please wait a moment.');
    } else {
      final body = jsonDecode(response.body);
      final msg = body['error']?['message'] ?? 'Unexpected error.';
      throw AIServiceException('OpenAI: $msg');
    }
  }
}

class AIServiceException implements Exception {
  const AIServiceException(this.message);
  final String message;

  @override
  String toString() => message;
}
