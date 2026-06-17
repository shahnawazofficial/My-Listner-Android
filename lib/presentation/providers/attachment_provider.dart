import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:my_listener/data/repositories/attachment_repository_impl.dart';
import 'package:my_listener/domain/entities/attachment_entity.dart';
import 'package:my_listener/domain/repositories/attachment_repository.dart';

// ─── Stream provider (reactive per entry) ────────────────────────────────────

/// Watches all attachments for a specific entryId. Automatically reactive.
final attachmentsForEntryProvider =
    StreamProvider.autoDispose.family<List<AttachmentEntity>, int>((ref, entryId) {
  return ref.watch(attachmentRepositoryProvider).watchAttachments(entryId);
});

// ─── Picker action provider ───────────────────────────────────────────────────

/// State for the attachment manager — handles picking photos and managing
/// the attachment list for the active editor session.
class AttachmentManagerNotifier extends StateNotifier<AsyncValue<void>> {
  AttachmentManagerNotifier(this._repository) : super(const AsyncData(null));

  final AttachmentRepository _repository;
  final _picker = ImagePicker();

  /// Pick multiple images from the gallery and attach them to [entryId].
  /// Returns the number of images successfully added.
  Future<int> pickFromGallery(int entryId) async {
    try {
      final images = await _picker.pickMultiImage(
        imageQuality: 85,
        limit: 10,
      );
      if (images.isEmpty) return 0;
      return await _attachImages(entryId, images);
    } catch (e) {
      state = AsyncError(e, StackTrace.current);
      return 0;
    }
  }

  /// Take a single photo with the camera and attach it to [entryId].
  Future<bool> pickFromCamera(int entryId) async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (image == null) return false;
      await _repository.addAttachment(entryId: entryId, sourcePath: image.path);
      return true;
    } catch (e) {
      state = AsyncError(e, StackTrace.current);
      return false;
    }
  }

  /// Delete a single attachment (removes file + DB record).
  Future<void> deleteAttachment(AttachmentEntity attachment) async {
    await _repository.deleteAttachment(attachment);
  }

  Future<int> _attachImages(int entryId, List<XFile> images) async {
    int count = 0;
    for (final img in images) {
      await _repository.addAttachment(entryId: entryId, sourcePath: img.path);
      count++;
    }
    return count;
  }
}

final attachmentManagerProvider =
    StateNotifierProvider.autoDispose<AttachmentManagerNotifier, AsyncValue<void>>((ref) {
  return AttachmentManagerNotifier(ref.watch(attachmentRepositoryProvider));
});

// ─── Path resolver helper ─────────────────────────────────────────────────────

/// Resolves the absolute file path for a given attachment entity.
/// Used by photo grid and viewer to load images.
final attachmentPathProvider =
    FutureProvider.autoDispose.family<String, AttachmentEntity>((ref, attachment) async {
  return ref.watch(attachmentRepositoryProvider).resolveFilePath(attachment.fileName);
});

/// Resolves a raw filename to its absolute local path
final filePathResolverProvider =
    FutureProvider.autoDispose.family<String, String>((ref, fileName) async {
  return ref.watch(attachmentRepositoryProvider).resolveFilePath(fileName);
});
