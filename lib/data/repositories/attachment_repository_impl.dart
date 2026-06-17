import 'dart:io';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:my_listener/data/database/app_database.dart';
import 'package:my_listener/data/database/database_provider.dart';
import 'package:my_listener/domain/entities/attachment_entity.dart';
import 'package:my_listener/domain/repositories/attachment_repository.dart';
import 'package:my_listener/data/repositories/auth_repository_impl.dart';

// ─── Provider ─────────────────────────────────────────────────────────────────

final attachmentRepositoryProvider = Provider<AttachmentRepository>((ref) {
  return AttachmentRepositoryImpl(
    ref.watch(databaseProvider),
    ref.watch(sharedPreferencesProvider),
  );
});

// ─── Implementation ───────────────────────────────────────────────────────────

class AttachmentRepositoryImpl implements AttachmentRepository {
  const AttachmentRepositoryImpl(this._db, this._prefs);

  final AppDatabase _db;
  final SharedPreferences _prefs;
  static const _uuid = Uuid();

  // ─── Attachments directory ────────────────────────────────────────────────

  Future<Directory> get _attachmentsDir async {
    final appDir = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(appDir.path, 'attachments'));
    if (!dir.existsSync()) await dir.create(recursive: true);
    return dir;
  }

  // ─── AttachmentRepository interface ──────────────────────────────────────

  @override
  Future<String> resolveFilePath(String fileName) async {
    final dir = await _attachmentsDir;
    return p.join(dir.path, fileName);
  }

  @override
  Stream<List<AttachmentEntity>> watchAttachments(int entryId) {
    return _db.watchAttachmentsForEntry(entryId).map(
          (rows) => rows.map(_toEntity).toList(),
        );
  }

  @override
  Future<List<AttachmentEntity>> getAttachments(int entryId) async {
    final rows = await _db.getAttachmentsForEntry(entryId);
    return rows.map(_toEntity).toList();
  }

  @override
  Future<AttachmentEntity> addAttachment({
    required int entryId,
    required String sourcePath,
  }) async {
    // Generate a unique filename preserving the original extension
    final ext = p.extension(sourcePath).toLowerCase();
    final safeExt = ext.isEmpty ? '.jpg' : ext;
    final fileName = '${_uuid.v4()}$safeExt';

    // Copy source file into app's attachments directory
    final dir = await _attachmentsDir;
    final destPath = p.join(dir.path, fileName);
    await File(sourcePath).copy(destPath);

    // Persist DB record
    final id = await _db.insertAttachment(
      AttachmentsCompanion.insert(
        entryId: entryId,
        fileName: fileName,
        syncStatus: const Value('pending'),
      ),
    );

    return AttachmentEntity(
      id: id,
      entryId: entryId,
      fileName: fileName,
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<void> deleteAttachment(AttachmentEntity attachment) async {
    // Queue deleted attachment ID
    final deleted = _prefs.getStringList('deleted_attachments') ?? [];
    final idStr = attachment.id.toString();
    if (!deleted.contains(idStr)) {
      deleted.add(idStr);
      await _prefs.setStringList('deleted_attachments', deleted);
    }

    // Remove the physical file first (best-effort)
    try {
      final path = await resolveFilePath(attachment.fileName);
      final file = File(path);
      if (file.existsSync()) await file.delete();
    } catch (_) {
      // File already missing — not an error
    }
    await _db.deleteAttachment(attachment.id);
  }

  @override
  Future<void> deleteAllForEntry(int entryId) async {
    final rows = await _db.getAttachmentsForEntry(entryId);

    // Queue deleted attachment IDs
    final deleted = _prefs.getStringList('deleted_attachments') ?? [];
    for (final row in rows) {
      final idStr = row.id.toString();
      if (!deleted.contains(idStr)) {
        deleted.add(idStr);
      }
    }
    await _prefs.setStringList('deleted_attachments', deleted);

    final dir = await _attachmentsDir;
    for (final row in rows) {
      try {
        final file = File(p.join(dir.path, row.fileName));
        if (file.existsSync()) await file.delete();
      } catch (_) {}
    }
    await _db.deleteAttachmentsForEntry(entryId);
  }

  // ─── Mapper ───────────────────────────────────────────────────────────────

  AttachmentEntity _toEntity(Attachment row) => AttachmentEntity(
        id: row.id,
        entryId: row.entryId,
        fileName: row.fileName,
        createdAt: row.createdAt,
        cloudUrl: row.cloudUrl,
      );
}
