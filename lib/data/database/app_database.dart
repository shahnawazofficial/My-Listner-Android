import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:my_listener/core/constants/app_constants.dart';
import 'package:my_listener/data/database/tables.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Users, DiaryEntries, Attachments, Tags, EntryTags, Books, BookChapters])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => AppConstants.databaseVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.createTable(diaryEntries);
          }
          if (from < 3) {
            await m.createTable(attachments);
          }
          if (from < 4) {
            await m.addColumn(diaryEntries, diaryEntries.mood);
          }
          if (from < 5) {
            // v4 → v5: tags, entry_tags, and performance indexes
            await m.createTable(tags);
            await m.createTable(entryTags);
            await customStatement(
                'CREATE INDEX IF NOT EXISTS idx_diary_entries_mood ON diary_entries(mood)');
            await customStatement(
                'CREATE INDEX IF NOT EXISTS idx_diary_entries_created_at ON diary_entries(created_at)');
            await customStatement(
                'CREATE INDEX IF NOT EXISTS idx_entry_tags_entry_id ON entry_tags(entry_id)');
            await customStatement(
                'CREATE INDEX IF NOT EXISTS idx_entry_tags_tag_id ON entry_tags(tag_id)');
          }
          if (from < 6) {
            // v5 → v6: users, books, book_chapters, and index
            // Fix the audit finding: ensure the users table is created during upgrade
            await m.createTable(users);
            await m.createTable(books);
            await m.createTable(bookChapters);
            await customStatement(
                'CREATE INDEX IF NOT EXISTS idx_book_chapters_book_id ON book_chapters(book_id)');
          }
          if (from < 7) {
            // v6 → v7: Sync metadata addition
            await _addColumnSafe(m, diaryEntries, diaryEntries.syncStatus);
            await _addColumnSafe(m, diaryEntries, diaryEntries.lastSyncedAt);

            await _addColumnSafe(m, attachments, attachments.syncStatus);
            await _addColumnSafe(m, attachments, attachments.lastSyncedAt);
            await _addColumnSafe(m, attachments, attachments.cloudUrl);
            await _addColumnSafe(m, attachments, attachments.updatedAt);

            await _addColumnSafe(m, tags, tags.syncStatus);
            await _addColumnSafe(m, tags, tags.lastSyncedAt);
            await _addColumnSafe(m, tags, tags.updatedAt);

            await _addColumnSafe(m, entryTags, entryTags.syncStatus);
            await _addColumnSafe(m, entryTags, entryTags.lastSyncedAt);
            await _addColumnSafe(m, entryTags, entryTags.updatedAt);

            await _addColumnSafe(m, books, books.syncStatus);
            await _addColumnSafe(m, books, books.lastSyncedAt);
            await _addColumnSafe(m, books, books.updatedAt);

            await _addColumnSafe(m, bookChapters, bookChapters.syncStatus);
            await _addColumnSafe(m, bookChapters, bookChapters.lastSyncedAt);
            await _addColumnSafe(m, bookChapters, bookChapters.updatedAt);
          }
        },
      );

  // ─── Users ────────────────────────────────────────────────────────────────

  Future<User?> getUserByEmail(String email) =>
      (select(users)..where((t) => t.email.equals(email))).getSingleOrNull();

  Future<int> insertUser(UsersCompanion companion) => into(users).insert(companion);

  Future<User?> getUserById(int id) =>
      (select(users)..where((t) => t.id.equals(id))).getSingleOrNull();

  // ─── Diary Entries ────────────────────────────────────────────────────────

  Stream<List<DiaryEntry>> watchAllEntries() =>
      (select(diaryEntries)..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch();

  Future<List<DiaryEntry>> getAllEntries() =>
      (select(diaryEntries)..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).get();

  Future<DiaryEntry?> getEntryById(int id) =>
      (select(diaryEntries)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<int> insertEntry(DiaryEntriesCompanion companion) =>
      into(diaryEntries).insert(companion);

  Future<bool> updateEntry(DiaryEntriesCompanion companion) =>
      update(diaryEntries).replace(companion);

  Future<int> updateEntryMood(int id, String? mood) =>
      (update(diaryEntries)..where((t) => t.id.equals(id)))
          .write(DiaryEntriesCompanion(
            mood: Value(mood),
            syncStatus: const Value('pending'),
            updatedAt: Value(DateTime.now()),
          ));

  Future<int> deleteEntry(int id) =>
      (delete(diaryEntries)..where((t) => t.id.equals(id))).go();

  // ─── Search ───────────────────────────────────────────────────────────────

  /// Full-featured search: text (title+content), mood filter, date range,
  /// optional tag filter (applied post-query for simplicity).
  Future<List<DiaryEntry>> searchEntries({
    String? query,
    String? moodFilter,
    DateTime? dateFrom,
    DateTime? dateTo,
    int? tagId,
  }) async {
    final q = select(diaryEntries);
    q.where((t) {
      Expression<bool> cond = const Constant(true);

      if (query != null && query.isNotEmpty) {
        final pattern = '%$query%';
        cond = cond & (t.title.like(pattern) | t.content.like(pattern));
      }
      if (moodFilter != null) {
        cond = cond & t.mood.equals(moodFilter);
      }
      if (dateFrom != null) {
        cond = cond & t.createdAt.isBiggerOrEqualValue(dateFrom);
      }
      if (dateTo != null) {
        // include the full day
        final endOfDay = DateTime(dateTo.year, dateTo.month, dateTo.day, 23, 59, 59);
        cond = cond & t.createdAt.isSmallerOrEqualValue(endOfDay);
      }
      return cond;
    });
    q.orderBy([(t) => OrderingTerm.desc(t.createdAt)]);

    List<DiaryEntry> results = await q.get();

    // Tag filter (fast because entry_tags is indexed on both FKs)
    if (tagId != null) {
      final taggedIds = await (select(entryTags)
            ..where((t) => t.tagId.equals(tagId)))
          .get()
          .then((rows) => rows.map((r) => r.entryId).toSet());
      results = results.where((e) => taggedIds.contains(e.id)).toList();
    }

    return results;
  }

  // ─── Attachments ──────────────────────────────────────────────────────────

  Stream<List<Attachment>> watchAttachmentsForEntry(int entryId) =>
      (select(attachments)
            ..where((t) => t.entryId.equals(entryId))
            ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
          .watch();

  Future<List<Attachment>> getAttachmentsForEntry(int entryId) =>
      (select(attachments)
            ..where((t) => t.entryId.equals(entryId))
            ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
          .get();

  Future<int> insertAttachment(AttachmentsCompanion companion) =>
      into(attachments).insert(companion);

  Future<int> deleteAttachment(int id) =>
      (delete(attachments)..where((t) => t.id.equals(id))).go();

  Future<int> deleteAttachmentsForEntry(int entryId) =>
      (delete(attachments)..where((t) => t.entryId.equals(entryId))).go();

  // ─── Tags ─────────────────────────────────────────────────────────────────

  Stream<List<Tag>> watchAllTags() =>
      (select(tags)..orderBy([(t) => OrderingTerm.asc(t.name)])).watch();

  Future<List<Tag>> getAllTags() =>
      (select(tags)..orderBy([(t) => OrderingTerm.asc(t.name)])).get();

  Future<Tag?> getTagById(int id) =>
      (select(tags)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<int> insertTag(TagsCompanion companion) =>
      into(tags).insert(companion);

  Future<bool> updateTag(TagsCompanion companion) =>
      update(tags).replace(companion);

  Future<int> deleteTag(int id) =>
      (delete(tags)..where((t) => t.id.equals(id))).go();

  // ─── EntryTags (junction) ─────────────────────────────────────────────────

  /// Watch all tags for a specific entry — reactive stream
  Stream<List<Tag>> watchTagsForEntry(int entryId) {
    final query = select(tags).join([
      innerJoin(entryTags, entryTags.tagId.equalsExp(tags.id)),
    ])
      ..where(entryTags.entryId.equals(entryId))
      ..orderBy([OrderingTerm.asc(tags.name)]);
    return query.watch().map(
          (rows) => rows.map((r) => r.readTable(tags)).toList(),
        );
  }

  /// Get all tags for a specific entry — one-shot
  Future<List<Tag>> getTagsForEntry(int entryId) {
    final query = select(tags).join([
      innerJoin(entryTags, entryTags.tagId.equalsExp(tags.id)),
    ])
      ..where(entryTags.entryId.equals(entryId))
      ..orderBy([OrderingTerm.asc(tags.name)]);
    return query
        .get()
        .then((rows) => rows.map((r) => r.readTable(tags)).toList());
  }

  /// Add a tag to an entry (no-op if already exists due to PK)
  Future<void> addTagToEntry(int entryId, int tagId) =>
      into(entryTags).insertOnConflictUpdate(
        EntryTagsCompanion.insert(
          entryId: entryId,
          tagId: tagId,
          syncStatus: const Value('pending'),
          updatedAt: Value(DateTime.now()),
        ),
      );

  /// Remove a tag from an entry
  Future<int> removeTagFromEntry(int entryId, int tagId) =>
      (delete(entryTags)
            ..where((t) =>
                t.entryId.equals(entryId) & t.tagId.equals(tagId)))
          .go();

  /// Delete all tag assignments for an entry (on entry delete)
  Future<int> deleteEntryTagsForEntry(int entryId) =>
      (delete(entryTags)..where((t) => t.entryId.equals(entryId))).go();

  // ─── Books & Chapters ──────────────────────────────────────────────────────

  Stream<List<Book>> watchAllBooks() =>
      (select(books)..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch();

  Future<List<Book>> getAllBooks() =>
      (select(books)..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).get();

  Future<Book?> getBookById(int id) =>
      (select(books)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<int> insertBook(BooksCompanion companion) =>
      into(books).insert(companion);

  Future<bool> updateBook(BooksCompanion companion) =>
      update(books).replace(companion);

  Future<int> deleteBook(int id) =>
      (delete(books)..where((t) => t.id.equals(id))).go();

  Future<List<BookChapter>> getChaptersForBook(int bookId) =>
      (select(bookChapters)
            ..where((t) => t.bookId.equals(bookId))
            ..orderBy([(t) => OrderingTerm.asc(t.orderIndex)]))
          .get();

  Future<int> insertChapter(BookChaptersCompanion companion) =>
      into(bookChapters).insert(companion);

  Future<bool> updateChapter(BookChaptersCompanion companion) =>
      update(bookChapters).replace(companion);

  Future<int> deleteChapter(int id) =>
      (delete(bookChapters)..where((t) => t.id.equals(id))).go();

  /// Deletes all chapters for a book and inserts new ones (used when organizing/reordering)
  Future<void> replaceBookChapters(int bookId, List<BookChaptersCompanion> companions) async {
    await transaction(() async {
      await (delete(bookChapters)..where((t) => t.bookId.equals(bookId))).go();
      for (final companion in companions) {
        await into(bookChapters).insert(companion);
      }
    });
  }

  // ─── Connection ───────────────────────────────────────────────────────────

  static QueryExecutor _openConnection() {
    return driftDatabase(name: AppConstants.databaseName);
  }

  Future<void> _addColumnSafe(Migrator m, TableInfo table, GeneratedColumn column) async {
    try {
      await m.addColumn(table, column);
    } catch (e) {
      if (!e.toString().contains('duplicate column name') && !e.toString().contains('already exists')) {
        rethrow;
      }
    }
  }
}
