import 'package:my_listener/domain/entities/entry_entity.dart';
import 'package:my_listener/domain/entities/mood.dart';

/// Abstract contract for the diary entry repository
abstract class EntryRepository {
  /// Reactive stream of all entries, newest first
  Stream<List<EntryEntity>> watchAllEntries();

  /// Fetch all entries once
  Future<List<EntryEntity>> getAllEntries();

  /// Fetch a single entry by its id
  Future<EntryEntity?> getEntryById(int id);

  /// Create a new entry, returning its generated id
  Future<int> createEntry({
    required String title,
    required String content,
    Mood? mood,
    DateTime? createdAt,
  });

  /// Update an existing entry
  Future<void> updateEntry({
    required int id,
    required String title,
    required String content,
    Mood? mood,
    bool clearMood = false,
    DateTime? createdAt,
  });

  /// Update only the mood of an existing entry
  Future<void> updateMood(int id, Mood? mood);

  /// Permanently delete an entry
  Future<void> deleteEntry(int id);
}
