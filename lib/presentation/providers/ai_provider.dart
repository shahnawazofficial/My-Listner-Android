import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_listener/core/ai/ai_action.dart';
import 'package:my_listener/data/ai/ai_key_store.dart';
import 'package:my_listener/data/ai/gemini_service.dart';
import 'package:my_listener/data/ai/openai_service.dart';

// ─── Singleton store ──────────────────────────────────────────────────────────

final aiKeyStoreProvider = Provider<AIKeyStore>((ref) => AIKeyStore());

// ─── Settings providers ───────────────────────────────────────────────────────

/// Currently selected AI provider (loaded from secure storage)
final aiProviderTypeProvider =
    FutureProvider<AIProviderType>((ref) async {
  return ref.watch(aiKeyStoreProvider).getProvider();
});

// ─── AI State ─────────────────────────────────────────────────────────────────

enum AIStatus { idle, loading, success, error }

class AIState {
  const AIState({
    this.status = AIStatus.idle,
    this.action,
    this.result,
    this.error,
  });

  final AIStatus status;
  final AIAction? action;
  final String? result;
  final String? error;

  bool get isIdle => status == AIStatus.idle;
  bool get isLoading => status == AIStatus.loading;
  bool get hasResult => status == AIStatus.success && result != null;
  bool get hasError => status == AIStatus.error;

  AIState copyWith({
    AIStatus? status,
    AIAction? action,
    String? result,
    String? error,
  }) {
    return AIState(
      status: status ?? this.status,
      action: action ?? this.action,
      result: result ?? this.result,
      error: error ?? this.error,
    );
  }
}

// ─── AI Notifier ──────────────────────────────────────────────────────────────

class AINotifier extends StateNotifier<AIState> {
  AINotifier(this._ref) : super(const AIState());

  final Ref _ref;

  /// Execute an AI action. The original content is NEVER modified here.
  /// This only produces a result; the caller decides what to do with it.
  Future<void> run({
    required AIAction action,
    required String title,
    required String content,
  }) async {
    if (content.trim().isEmpty && title.trim().isEmpty) {
      state = const AIState(
        status: AIStatus.error,
        error: 'Please write something in your entry before using AI.',
      );
      return;
    }

    state = AIState(status: AIStatus.loading, action: action);

    try {
      final store = _ref.read(aiKeyStoreProvider);
      final provider = await store.getProvider();
      String result;

      if (provider == AIProviderType.openAI) {
        final key = await store.getOpenAIKey() ?? '';
        if (key.isEmpty) {
          throw const AIServiceException(
              'OpenAI API key not set. Go to Settings → AI Assistant to add it.');
        }
        result = await OpenAIService(apiKey: key)
            .run(action: action, title: title, content: content);
      } else {
        final key = await store.getGeminiKey() ?? '';
        if (key.isEmpty) {
          throw const AIServiceException(
              'Gemini API key not set. Go to Settings → AI Assistant to add it.');
        }
        result = await GeminiService(apiKey: key)
            .run(action: action, title: title, content: content);
      }

      state = AIState(
        status: AIStatus.success,
        action: action,
        result: result,
      );
    } on AIServiceException catch (e) {
      state = AIState(status: AIStatus.error, action: action, error: e.message);
    } catch (e) {
      state = AIState(
        status: AIStatus.error,
        action: action,
        error: 'Something went wrong. Check your internet connection.',
      );
    }
  }

  void reset() => state = const AIState();
}

final aiProvider =
    StateNotifierProvider.autoDispose<AINotifier, AIState>((ref) {
  return AINotifier(ref);
});

// ─── Settings Notifier (API key management) ───────────────────────────────────

class AISettingsNotifier extends StateNotifier<AsyncValue<void>> {
  AISettingsNotifier(this._store) : super(const AsyncValue.data(null));

  final AIKeyStore _store;

  Future<void> saveOpenAIKey(String key) async {
    state = const AsyncValue.loading();
    try {
      await _store.setOpenAIKey(key);
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> saveGeminiKey(String key) async {
    state = const AsyncValue.loading();
    try {
      await _store.setGeminiKey(key);
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> setProvider(AIProviderType type) => _store.setProvider(type);
}

final aiSettingsProvider =
    StateNotifierProvider<AISettingsNotifier, AsyncValue<void>>((ref) {
  return AISettingsNotifier(ref.watch(aiKeyStoreProvider));
});
