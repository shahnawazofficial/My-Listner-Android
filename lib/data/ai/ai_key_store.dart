import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:my_listener/core/ai/ai_action.dart';

/// Manages secure storage and retrieval of AI API keys and provider preference
class AIKeyStore {
  AIKeyStore() : _storage = const FlutterSecureStorage(
        aOptions: AndroidOptions(encryptedSharedPreferences: false),
      );

  final FlutterSecureStorage _storage;

  static const _openAIKeyPath = 'ai_openai_api_key';
  static const _geminiKeyPath = 'ai_gemini_api_key';
  static const _providerPath = 'ai_provider_type';

  Future<String?> getOpenAIKey() => _storage.read(key: _openAIKeyPath);
  Future<String?> getGeminiKey() => _storage.read(key: _geminiKeyPath);

  Future<void> setOpenAIKey(String key) =>
      _storage.write(key: _openAIKeyPath, value: key.trim());

  Future<void> setGeminiKey(String key) =>
      _storage.write(key: _geminiKeyPath, value: key.trim());

  Future<void> clearOpenAIKey() => _storage.delete(key: _openAIKeyPath);
  Future<void> clearGeminiKey() => _storage.delete(key: _geminiKeyPath);

  Future<AIProviderType> getProvider() async {
    final raw = await _storage.read(key: _providerPath);
    if (raw == AIProviderType.gemini.name) return AIProviderType.gemini;
    return AIProviderType.openAI;
  }

  Future<void> setProvider(AIProviderType type) =>
      _storage.write(key: _providerPath, value: type.name);
}
