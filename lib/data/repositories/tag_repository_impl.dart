import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_listener/data/database/app_database.dart';
import 'package:my_listener/data/database/database_provider.dart';
import 'package:my_listener/domain/entities/tag_entity.dart';
import 'package:my_listener/domain/repositories/tag_repository.dart';
import 'package:my_listener/data/repositories/auth_repository_impl.dart';

// ─── Provider ─────────────────────────────────────────────────────────────────

final tagRepositoryProvider = Provider<TagRepository>((ref) {
  return TagRepositoryImpl(
    ref.watch(databaseProvider),
    ref.watch(sharedPreferencesProvider),
  );
});

// ─── Implementation ───────────────────────────────────────────────────────────

class TagRepositoryImpl implements TagRepository {
  const TagRepositoryImpl(this._db, this._prefs);

  final AppDatabase _db;
  final SharedPreferences _prefs;

  @override
  Stream<List<TagEntity>> watchAllTags() =>
      _db.watchAllTags().map((rows) => rows.map(_toEntity).toList());

  @override
  Future<List<TagEntity>> getAllTags() async {
    final rows = await _db.getAllTags();
    return rows.map(_toEntity).toList();
  }

  @override
  Stream<List<TagEntity>> watchTagsForEntry(int entryId) =>
      _db.watchTagsForEntry(entryId).map((rows) => rows.map(_toEntity).toList());

  @override
  Future<List<TagEntity>> getTagsForEntry(int entryId) async {
    final rows = await _db.getTagsForEntry(entryId);
    return rows.map(_toEntity).toList();
  }

  @override
  Future<TagEntity> createTag({required String name, required String colorHex}) async {
    final id = await _db.insertTag(
      TagsCompanion.insert(
        name: name,
        colorHex: Value(colorHex),
        syncStatus: const Value('pending'),
      ),
    );
    return TagEntity(
      id: id,
      name: name,
      colorHex: colorHex,
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<void> updateTag(TagEntity tag) async {
    await _db.updateTag(
      TagsCompanion(
        id: Value(tag.id),
        name: Value(tag.name),
        colorHex: Value(tag.colorHex),
        syncStatus: const Value('pending'),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  @override
  Future<void> deleteTag(int id) async {
    // Queue deleted tag ID
    final deleted = _prefs.getStringList('deleted_tags') ?? [];
    final idStr = id.toString();
    if (!deleted.contains(idStr)) {
      deleted.add(idStr);
      await _prefs.setStringList('deleted_tags', deleted);
    }

    // Drift ON DELETE CASCADE would handle assignments, but let's be explicit
    await _db.deleteEntryTagsForEntry(id); // safety: clean up if ON DELETE not set
    await _db.deleteTag(id);
  }

  @override
  Future<void> addTagToEntry(int entryId, int tagId) =>
      _db.addTagToEntry(entryId, tagId);

  @override
  Future<void> removeTagFromEntry(int entryId, int tagId) async {
    // Queue deleted entry-tag mapping
    final deleted = _prefs.getStringList('deleted_entry_tags') ?? [];
    final pairStr = '${entryId}_$tagId';
    if (!deleted.contains(pairStr)) {
      deleted.add(pairStr);
      await _prefs.setStringList('deleted_entry_tags', deleted);
    }
    await _db.removeTagFromEntry(entryId, tagId);
  }

  // ─── Mapper ───────────────────────────────────────────────────────────────

  TagEntity _toEntity(Tag row) => TagEntity(
        id: row.id,
        name: row.name,
        colorHex: row.colorHex,
        createdAt: row.createdAt,
      );
}
