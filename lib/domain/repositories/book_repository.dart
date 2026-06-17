import 'package:my_listener/domain/entities/book_entity.dart';

abstract class BookRepository {
  Stream<List<BookEntity>> watchAllBooks();
  Future<List<BookEntity>> getAllBooks();
  Future<BookEntity?> getBookById(int id);
  Future<int> createBook({required String title, String? description});
  Future<bool> updateBook({required int id, required String title, String? description});
  Future<int> deleteBook(int id);

  Future<List<BookChapterEntity>> getChaptersForBook(int bookId);
  Future<int> createChapter({
    required int bookId,
    required String title,
    required String content,
    required int orderIndex,
    int? originalEntryId,
  });
  Future<bool> updateChapter({
    required int id,
    required String title,
    required String content,
    required int orderIndex,
  });
  Future<int> deleteChapter(int id);
  Future<void> reorderChapters(int bookId, List<BookChapterEntity> chapters);
}
