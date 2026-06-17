import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_listener/data/database/app_database.dart';
import 'package:my_listener/data/database/database_provider.dart';
import 'package:my_listener/domain/entities/book_entity.dart';
import 'package:my_listener/domain/repositories/book_repository.dart';
import 'package:my_listener/data/repositories/auth_repository_impl.dart';

class BookRepositoryImpl implements BookRepository {
  const BookRepositoryImpl(this._db, this._prefs);

  final AppDatabase _db;
  final SharedPreferences _prefs;

  @override
  Stream<List<BookEntity>> watchAllBooks() =>
      _db.watchAllBooks().map((rows) => rows.map(_mapBookToEntity).toList());

  @override
  Future<List<BookEntity>> getAllBooks() async {
    final rows = await _db.getAllBooks();
    return rows.map(_mapBookToEntity).toList();
  }

  @override
  Future<BookEntity?> getBookById(int id) async {
    final row = await _db.getBookById(id);
    if (row == null) return null;

    final chapters = await getChaptersForBook(id);
    return _mapBookToEntity(row).copyWith(chapters: chapters);
  }

  @override
  Future<int> createBook({required String title, String? description}) {
    return _db.insertBook(
      BooksCompanion.insert(
        title: title,
        description: Value(description),
        syncStatus: const Value('pending'),
      ),
    );
  }

  @override
  Future<bool> updateBook({required int id, required String title, String? description}) {
    return _db.updateBook(
      BooksCompanion(
        id: Value(id),
        title: Value(title),
        description: Value(description),
        syncStatus: const Value('pending'),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  @override
  Future<int> deleteBook(int id) async {
    // Queue deleted book ID
    final deleted = _prefs.getStringList('deleted_books') ?? [];
    final idStr = id.toString();
    if (!deleted.contains(idStr)) {
      deleted.add(idStr);
      await _prefs.setStringList('deleted_books', deleted);
    }

    // Also queue its chapters as deleted (safety)
    final chapters = await _db.getChaptersForBook(id);
    final deletedCh = _prefs.getStringList('deleted_chapters') ?? [];
    for (final ch in chapters) {
      final chIdStr = ch.id.toString();
      if (!deletedCh.contains(chIdStr)) {
        deletedCh.add(chIdStr);
      }
    }
    await _prefs.setStringList('deleted_chapters', deletedCh);

    return _db.deleteBook(id);
  }

  @override
  Future<List<BookChapterEntity>> getChaptersForBook(int bookId) async {
    final rows = await _db.getChaptersForBook(bookId);
    return rows.map(_mapChapterToEntity).toList();
  }

  @override
  Future<int> createChapter({
    required int bookId,
    required String title,
    required String content,
    required int orderIndex,
    int? originalEntryId,
  }) {
    return _db.insertChapter(
      BookChaptersCompanion.insert(
        bookId: bookId,
        title: title,
        content: content,
        orderIndex: orderIndex,
        originalEntryId: Value(originalEntryId),
        syncStatus: const Value('pending'),
      ),
    );
  }

  @override
  Future<bool> updateChapter({
    required int id,
    required String title,
    required String content,
    required int orderIndex,
  }) {
    return _db.updateChapter(
      BookChaptersCompanion(
        id: Value(id),
        title: Value(title),
        content: Value(content),
        orderIndex: Value(orderIndex),
        syncStatus: const Value('pending'),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  @override
  Future<int> deleteChapter(int id) async {
    // Queue deleted chapter ID
    final deleted = _prefs.getStringList('deleted_chapters') ?? [];
    final idStr = id.toString();
    if (!deleted.contains(idStr)) {
      deleted.add(idStr);
      await _prefs.setStringList('deleted_chapters', deleted);
    }
    return _db.deleteChapter(id);
  }

  @override
  Future<void> reorderChapters(int bookId, List<BookChapterEntity> chapters) async {
    // Queue old chapters as deleted since replaceBookChapters drops and recreates them
    final oldChapters = await _db.getChaptersForBook(bookId);
    final deleted = _prefs.getStringList('deleted_chapters') ?? [];
    for (final ch in oldChapters) {
      final idStr = ch.id.toString();
      if (!deleted.contains(idStr)) {
        deleted.add(idStr);
      }
    }
    await _prefs.setStringList('deleted_chapters', deleted);

    final companions = chapters.asMap().entries.map((e) {
      final index = e.key;
      final ch = e.value;
      return BookChaptersCompanion.insert(
        bookId: bookId,
        title: ch.title,
        content: ch.content,
        orderIndex: index,
        originalEntryId: Value(ch.originalEntryId),
        syncStatus: const Value('pending'),
      );
    }).toList();

    await _db.replaceBookChapters(bookId, companions);
  }

  // ─── Mappers ───────────────────────────────────────────────────────────────

  BookEntity _mapBookToEntity(Book row) => BookEntity(
        id: row.id,
        title: row.title,
        description: row.description,
        createdAt: row.createdAt,
      );

  BookChapterEntity _mapChapterToEntity(BookChapter row) => BookChapterEntity(
        id: row.id,
        bookId: row.bookId,
        title: row.title,
        content: row.content,
        orderIndex: row.orderIndex,
        originalEntryId: row.originalEntryId,
      );
}

// ─── Provider ─────────────────────────────────────────────────────────────────

final bookRepositoryProvider = Provider<BookRepository>((ref) {
  return BookRepositoryImpl(
    ref.watch(databaseProvider),
    ref.watch(sharedPreferencesProvider),
  );
});
