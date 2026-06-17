// ignore_for_file: avoid_public_member_api_docs
import 'package:drift/drift.dart';

// ─── TABLES ───────────────────────────────────────────────────────────────────

/// Users table – stores local auth credentials
class Users extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get email => text().unique()();
  /// Stored as a hex-encoded hash – never plain text
  TextColumn get passwordHash => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// DiaryEntries table – core journaling data
/// Indexed on: title (LIKE search), mood (filter), createdAt (date range)
@TableIndex(name: 'idx_diary_entries_mood', columns: {#mood})
@TableIndex(name: 'idx_diary_entries_created_at', columns: {#createdAt})
class DiaryEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title =>
      text().withLength(min: 0, max: 200).withDefault(const Constant(''))();
  TextColumn get content => text().withDefault(const Constant(''))();
  /// Nullable mood — stores the Mood enum name (e.g. 'happy', 'sad')
  TextColumn get mood => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  
  // Syncing metadata
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();
}

/// Attachments table – stores references to locally-saved photos
/// Each row links a photo filename (stored in the app's documents dir) to an entry.
class Attachments extends Table {
  IntColumn get id => integer().autoIncrement()();
  /// Foreign key to the parent diary entry
  IntColumn get entryId => integer().references(DiaryEntries, #id)();
  /// Filename only (e.g. "uuid.jpg") — full path reconstructed at runtime
  TextColumn get fileName => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  // Syncing metadata
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();
  TextColumn get cloudUrl => text().nullable()();
}

/// Tags table – user-defined labels for entries
class Tags extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 30).unique()();
  /// Hex color string, e.g. '#6366F1'
  TextColumn get colorHex =>
      text().withDefault(const Constant('#6366F1'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  // Syncing metadata
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();
}

/// EntryTags junction table – many-to-many between DiaryEntries and Tags
/// Indexed on both FK columns for fast lookups in both directions.
@TableIndex(name: 'idx_entry_tags_entry_id', columns: {#entryId})
@TableIndex(name: 'idx_entry_tags_tag_id', columns: {#tagId})
class EntryTags extends Table {
  IntColumn get entryId => integer().references(DiaryEntries, #id)();
  IntColumn get tagId => integer().references(Tags, #id)();

  @override
  Set<Column> get primaryKey => {entryId, tagId};

  // Syncing metadata
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// Books table — stores generated book metadata
class Books extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  TextColumn get description => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  // Syncing metadata
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();
}

/// BookChapters table — chapters belonging to a generated book
@TableIndex(name: 'idx_book_chapters_book_id', columns: {#bookId})
class BookChapters extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookId => integer().references(Books, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  TextColumn get content => text()();
  IntColumn get orderIndex => integer()();
  IntColumn get originalEntryId => integer().nullable().references(DiaryEntries, #id, onDelete: KeyAction.setNull)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  // Syncing metadata
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();
}
