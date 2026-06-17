import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_listener/data/database/app_database.dart';
import 'package:my_listener/data/database/database_provider.dart';
import 'package:my_listener/domain/entities/entry_entity.dart';
import 'package:my_listener/domain/entities/mood.dart';
import 'package:my_listener/domain/repositories/entry_repository.dart';
import 'package:my_listener/data/repositories/auth_repository_impl.dart';

class EntryRepositoryImpl implements EntryRepository {
  const EntryRepositoryImpl(this._db, this._prefs);

  final AppDatabase _db;
  final SharedPreferences _prefs;

  @override
  Stream<List<EntryEntity>> watchAllEntries() =>
      _db.watchAllEntries().map((rows) => rows.map(_mapToEntity).toList());

  @override
  Future<List<EntryEntity>> getAllEntries() async {
    final rows = await _db.getAllEntries();
    return rows.map(_mapToEntity).toList();
  }

  @override
  Future<EntryEntity?> getEntryById(int id) async {
    final row = await _db.getEntryById(id);
    return row != null ? _mapToEntity(row) : null;
  }

  @override
  Future<int> createEntry({
    required String title,
    required String content,
    Mood? mood,
    DateTime? createdAt,
  }) {
    return _db.insertEntry(
      DiaryEntriesCompanion.insert(
        title: Value(title),
        content: Value(content),
        mood: Value(mood?.dbValue),
        createdAt: createdAt != null ? Value(createdAt) : const Value.absent(),
        syncStatus: const Value('pending'),
      ),
    );
  }

  @override
  Future<void> updateEntry({
    required int id,
    required String title,
    required String content,
    Mood? mood,
    bool clearMood = false,
    DateTime? createdAt,
  }) async {
    final now = DateTime.now();
    await _db.updateEntry(
      DiaryEntriesCompanion(
        id: Value(id),
        title: Value(title),
        content: Value(content),
        mood: clearMood ? const Value(null) : Value(mood?.dbValue),
        updatedAt: Value(now),
        createdAt: createdAt != null ? Value(createdAt) : const Value.absent(),
        syncStatus: const Value('pending'),
      ),
    );
  }

  @override
  Future<void> updateMood(int id, Mood? mood) async {
    await _db.updateEntryMood(id, mood?.dbValue);
  }

  @override
  Future<void> deleteEntry(int id) async {
    // Queue the deleted entry ID for cloud synchronization
    final deleted = _prefs.getStringList('deleted_entries') ?? [];
    final idStr = id.toString();
    if (!deleted.contains(idStr)) {
      deleted.add(idStr);
      await _prefs.setStringList('deleted_entries', deleted);
    }
    await _db.deleteEntry(id);
  }

  // ─── Mapper ───────────────────────────────────────────────────────────────

  EntryEntity _mapToEntity(DiaryEntry row) => EntryEntity(
        id: row.id,
        title: row.title,
        content: row.content,
        createdAt: row.createdAt,
        updatedAt: row.updatedAt,
        mood: Mood.fromString(row.mood),
      );
}

// ─── Provider ─────────────────────────────────────────────────────────────────

final entryRepositoryProvider = Provider<EntryRepository>((ref) {
  return EntryRepositoryImpl(
    ref.watch(databaseProvider),
    ref.watch(sharedPreferencesProvider),
  );
});
