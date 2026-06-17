import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_listener/data/repositories/tag_repository_impl.dart';
import 'package:my_listener/domain/entities/tag_entity.dart';
import 'package:my_listener/domain/repositories/tag_repository.dart';

// ─── All Tags Stream ──────────────────────────────────────────────────────────

/// Reactive stream of all tags sorted by name
final allTagsProvider = StreamProvider<List<TagEntity>>((ref) {
  return ref.watch(tagRepositoryProvider).watchAllTags();
});

// ─── Tags for a specific entry ─────────────────────────────────────────────────

/// Reactive stream of tags for a specific entry id
final tagsForEntryProvider =
    StreamProvider.autoDispose.family<List<TagEntity>, int>((ref, entryId) {
  return ref.watch(tagRepositoryProvider).watchTagsForEntry(entryId);
});

// ─── Tag Manager Notifier ─────────────────────────────────────────────────────

class TagManagerNotifier extends AsyncNotifier<void> {
  late TagRepository _repo;

  @override
  Future<void> build() async {
    _repo = ref.watch(tagRepositoryProvider);
  }

  Future<TagEntity?> createTag({
    required String name,
    required String colorHex,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return null;
    try {
      final tag = await _repo.createTag(name: trimmed, colorHex: colorHex);
      return tag;
    } catch (_) {
      // Likely a unique-name constraint violation
      return null;
    }
  }

  Future<void> deleteTag(int id) => _repo.deleteTag(id);

  Future<void> assignTag(int entryId, int tagId) =>
      _repo.addTagToEntry(entryId, tagId);

  Future<void> removeTag(int entryId, int tagId) =>
      _repo.removeTagFromEntry(entryId, tagId);

  /// Toggle a tag on/off for an entry
  Future<void> toggleTag({
    required int entryId,
    required int tagId,
    required bool currentlyAssigned,
  }) async {
    if (currentlyAssigned) {
      await _repo.removeTagFromEntry(entryId, tagId);
    } else {
      await _repo.addTagToEntry(entryId, tagId);
    }
  }
}

final tagManagerProvider =
    AsyncNotifierProvider<TagManagerNotifier, void>(TagManagerNotifier.new);
