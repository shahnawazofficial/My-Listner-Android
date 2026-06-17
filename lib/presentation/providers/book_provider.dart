import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_listener/core/ai/ai_action.dart';
import 'package:my_listener/domain/entities/book_entity.dart';
import 'package:my_listener/domain/entities/entry_entity.dart';
import 'package:my_listener/domain/repositories/book_repository.dart';
import 'package:my_listener/data/repositories/book_repository_impl.dart';
import 'package:my_listener/presentation/providers/ai_provider.dart';
import 'package:my_listener/data/ai/openai_service.dart';
import 'package:my_listener/data/ai/gemini_service.dart';

// ─── Reactive Stream of all books ─────────────────────────────────────────────

final booksStreamProvider = StreamProvider<List<BookEntity>>((ref) {
  return ref.watch(bookRepositoryProvider).watchAllBooks();
});

// ─── Selected Entries Provider ────────────────────────────────────────────────

final selectedEntriesProvider = StateProvider<Set<int>>((ref) => {});

// ─── Book Generator State ─────────────────────────────────────────────────────

enum BookGeneratorStatus { idle, generating, success, error }

class BookGeneratorState {
  const BookGeneratorState({
    this.status = BookGeneratorStatus.idle,
    this.progress = 0.0,
    this.progressMessage = '',
    this.generatedBookId,
    this.errorMessage,
  });

  final BookGeneratorStatus status;
  final double progress;
  final String progressMessage;
  final int? generatedBookId;
  final String? errorMessage;

  BookGeneratorState copyWith({
    BookGeneratorStatus? status,
    double? progress,
    String? progressMessage,
    int? generatedBookId,
    String? errorMessage,
  }) {
    return BookGeneratorState(
      status: status ?? this.status,
      progress: progress ?? this.progress,
      progressMessage: progressMessage ?? this.progressMessage,
      generatedBookId: generatedBookId ?? this.generatedBookId,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

// ─── Book Generator Notifier ──────────────────────────────────────────────────

class BookGeneratorNotifier extends StateNotifier<BookGeneratorState> {
  BookGeneratorNotifier(this._ref, this._repository) : super(const BookGeneratorState());

  final Ref _ref;
  final BookRepository _repository;

  Future<void> generateBook({
    required String title,
    String? description,
    required List<EntryEntity> entries,
  }) async {
    if (entries.isEmpty) {
      state = const BookGeneratorState(
        status: BookGeneratorStatus.error,
        errorMessage: 'Please select at least one entry to generate a book.',
      );
      return;
    }

    state = const BookGeneratorState(
      status: BookGeneratorStatus.generating,
      progress: 0.0,
      progressMessage: 'Initializing book creation...',
    );

    try {
      // 1. Create the book record in the database
      final bookId = await _repository.createBook(
        title: title,
        description: description,
      );

      // 2. Fetch active AI Provider keys and configuration
      final store = _ref.read(aiKeyStoreProvider);
      final provider = await store.getProvider();
      final String openAiKey = await store.getOpenAIKey() ?? '';
      final String geminiKey = await store.getGeminiKey() ?? '';

      // Check key presence before kicking off long calls
      if (provider == AIProviderType.openAI && openAiKey.isEmpty) {
        throw const AIServiceException(
            'OpenAI API key is missing. Please add it in Settings → AI Assistant.');
      } else if (provider == AIProviderType.gemini && geminiKey.isEmpty) {
        throw const AIServiceException(
            'Gemini API key is missing. Please add it in Settings → AI Assistant.');
      }

      // 3. Loop through entries and generate chapters
      // We process them sequentially so we can report clean progress
      for (int i = 0; i < entries.length; i++) {
        final entry = entries[i];
        final percent = (i) / entries.length;
        
        state = state.copyWith(
          progress: percent,
          progressMessage: 'Generating chapter ${i + 1} of ${entries.length}...\n"${entry.title.isNotEmpty ? entry.title : "Untitled"}"',
        );

        String chapterContent = '';

        if (provider == AIProviderType.openAI) {
          chapterContent = await OpenAIService(apiKey: openAiKey).run(
            action: AIAction.rewriteAsBookChapter,
            title: entry.title,
            content: entry.plainText,
          );
        } else {
          chapterContent = await GeminiService(apiKey: geminiKey).run(
            action: AIAction.rewriteAsBookChapter,
            title: entry.title,
            content: entry.plainText,
          );
        }

        // Generate chapter title based on entry title, fallback to "Chapter X"
        final chapterTitle = entry.title.trim().isNotEmpty
            ? entry.title.trim()
            : 'Chapter ${i + 1}';

        // Save chapter to database
        await _repository.createChapter(
          bookId: bookId,
          title: chapterTitle,
          content: chapterContent,
          orderIndex: i,
          originalEntryId: entry.id,
        );
      }

      state = BookGeneratorState(
        status: BookGeneratorStatus.success,
        progress: 1.0,
        progressMessage: 'Book generated successfully!',
        generatedBookId: bookId,
      );
    } on AIServiceException catch (e) {
      state = BookGeneratorState(
        status: BookGeneratorStatus.error,
        errorMessage: e.message,
      );
    } catch (e) {
      state = BookGeneratorState(
        status: BookGeneratorStatus.error,
        errorMessage: 'An unexpected error occurred during generation: $e',
      );
    }
  }

  void reset() {
    state = const BookGeneratorState();
  }
}

final bookGeneratorProvider =
    StateNotifierProvider.autoDispose<BookGeneratorNotifier, BookGeneratorState>((ref) {
  return BookGeneratorNotifier(ref, ref.watch(bookRepositoryProvider));
});

// ─── Single Book Detail Provider ──────────────────────────────────────────────

final bookDetailProvider =
    FutureProvider.family.autoDispose<BookEntity?, int>((ref, bookId) async {
  return ref.watch(bookRepositoryProvider).getBookById(bookId);
});

// ─── Chapter Management Actions Notifier ───────────────────────────────────────

class ChapterManager {
  ChapterManager(this._repository);
  final BookRepository _repository;

  Future<void> updateChapterTitleAndContent({
    required int id,
    required String title,
    required String content,
    required int orderIndex,
  }) async {
    await _repository.updateChapter(
      id: id,
      title: title,
      content: content,
      orderIndex: orderIndex,
    );
  }

  Future<void> addCustomChapter({
    required int bookId,
    required String title,
    required String content,
    required int orderIndex,
  }) async {
    await _repository.createChapter(
      bookId: bookId,
      title: title,
      content: content,
      orderIndex: orderIndex,
    );
  }

  Future<void> deleteChapter(int id) async {
    await _repository.deleteChapter(id);
  }

  Future<void> reorderChapters(int bookId, List<BookChapterEntity> chapters) async {
    await _repository.reorderChapters(bookId, chapters);
  }
}

final chapterManagerProvider = Provider<ChapterManager>((ref) {
  return ChapterManager(ref.watch(bookRepositoryProvider));
});
