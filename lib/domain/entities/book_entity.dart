class BookChapterEntity {
  const BookChapterEntity({
    required this.id,
    required this.bookId,
    required this.title,
    required this.content,
    required this.orderIndex,
    this.originalEntryId,
  });

  final int id;
  final int bookId;
  final String title;
  final String content;
  final int orderIndex;
  final int? originalEntryId;

  BookChapterEntity copyWith({
    int? id,
    int? bookId,
    String? title,
    String? content,
    int? orderIndex,
    int? originalEntryId,
  }) {
    return BookChapterEntity(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      title: title ?? this.title,
      content: content ?? this.content,
      orderIndex: orderIndex ?? this.orderIndex,
      originalEntryId: originalEntryId ?? this.originalEntryId,
    );
  }
}

class BookEntity {
  const BookEntity({
    required this.id,
    required this.title,
    this.description,
    required this.createdAt,
    this.chapters = const [],
  });

  final int id;
  final String title;
  final String? description;
  final DateTime createdAt;
  final List<BookChapterEntity> chapters;

  BookEntity copyWith({
    int? id,
    String? title,
    String? description,
    DateTime? createdAt,
    List<BookChapterEntity>? chapters,
  }) {
    return BookEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      chapters: chapters ?? this.chapters,
    );
  }
}
