import 'package:my_listener/domain/entities/tag_entity.dart';

/// Abstract contract for the tag repository
abstract interface class TagRepository {
  /// Watch all tags — reactive stream sorted by name
  Stream<List<TagEntity>> watchAllTags();

  /// Get all tags once
  Future<List<TagEntity>> getAllTags();

  /// Watch all tags assigned to a specific entry
  Stream<List<TagEntity>> watchTagsForEntry(int entryId);

  /// Get all tags assigned to a specific entry (one-shot)
  Future<List<TagEntity>> getTagsForEntry(int entryId);

  /// Create a new tag; throws if name already exists
  Future<TagEntity> createTag({required String name, required String colorHex});

  /// Rename / recolor an existing tag
  Future<void> updateTag(TagEntity tag);

  /// Permanently delete a tag and all its entry assignments
  Future<void> deleteTag(int id);

  /// Assign a tag to an entry (idempotent)
  Future<void> addTagToEntry(int entryId, int tagId);

  /// Remove a tag assignment from an entry
  Future<void> removeTagFromEntry(int entryId, int tagId);
}
