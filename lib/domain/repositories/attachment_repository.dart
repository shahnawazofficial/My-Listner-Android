import 'package:my_listener/domain/entities/attachment_entity.dart';

/// Abstract contract for photo attachment operations.
abstract interface class AttachmentRepository {
  /// Watch attachments for [entryId] as a reactive stream.
  Stream<List<AttachmentEntity>> watchAttachments(int entryId);

  /// Get attachments for [entryId] once.
  Future<List<AttachmentEntity>> getAttachments(int entryId);

  /// Copy [sourcePath] (picked image) into the app's attachments directory
  /// and persist a DB record linked to [entryId].
  /// Returns the new [AttachmentEntity].
  Future<AttachmentEntity> addAttachment({
    required int entryId,
    required String sourcePath,
  });

  /// Delete attachment: removes the file from disk and the DB record.
  Future<void> deleteAttachment(AttachmentEntity attachment);

  /// Delete all attachments for an entry (called on entry delete).
  Future<void> deleteAllForEntry(int entryId);

  /// Resolve the absolute file path for a given [fileName].
  Future<String> resolveFilePath(String fileName);
}
