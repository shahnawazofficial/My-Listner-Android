import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:my_listener/core/ai/ai_action.dart';
import 'package:my_listener/data/ai/openai_service.dart' show AIServiceException;

/// Calls the Google Gemini generateContent REST API
class GeminiService {
  const GeminiService({required this.apiKey});

  final String apiKey;

  static const _model = 'gemini-2.0-flash';
  static String get _endpoint =>
      'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent';

  Future<String> run({
    required AIAction action,
    required String title,
    required String content,
  }) async {
    if (apiKey.isEmpty) {
      throw const AIServiceException('Gemini API key is not configured.');
    }

    final prompt = action.buildPrompt(title, content);

    final response = await http
        .post(
          Uri.parse('$_endpoint?key=$apiKey'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'contents': [
              {
                'parts': [
                  {'text': prompt},
                ],
              },
            ],
            'generationConfig': {
              'temperature': 0.7,
              'maxOutputTokens': 2048,
            },
          }),
        )
        .timeout(const Duration(seconds: 60));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final text = data['candidates']?[0]?['content']?['parts']?[0]?['text']
              as String? ??
          '';
      return text.trim();
    } else if (response.statusCode == 400) {
      final body = jsonDecode(response.body);
      final msg = body['error']?['message'] ?? 'Bad request.';
      throw AIServiceException('Gemini: $msg');
    } else if (response.statusCode == 403) {
      throw const AIServiceException(
          'Invalid Gemini API key or permission denied.');
    } else if (response.statusCode == 429) {
      throw const AIServiceException(
          'Gemini rate limit reached. Please wait a moment.');
    } else {
      final body = jsonDecode(response.body);
      final msg = body['error']?['message'] ?? 'Unexpected error.';
      throw AIServiceException('Gemini: $msg');
    }
  }
}
