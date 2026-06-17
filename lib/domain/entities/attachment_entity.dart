/// Domain entity for a photo attachment linked to a diary entry.
class AttachmentEntity {
  const AttachmentEntity({
    required this.id,
    required this.entryId,
    required this.fileName,
    required this.createdAt,
    this.cloudUrl,
  });

  final int id;
  final int entryId;

  /// Filename stored in the app's `attachments/` sub-directory.
  /// Full path is reconstructed by [AttachmentRepository.resolveFilePath].
  final String fileName;
  final DateTime createdAt;
  final String? cloudUrl;

  @override
  String toString() => 'AttachmentEntity(id: $id, entryId: $entryId, file: $fileName, cloudUrl: $cloudUrl)';
}
