import 'dart:async';
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:my_listener/data/database/app_database.dart';
import 'package:my_listener/data/database/database_provider.dart';
import 'package:my_listener/data/repositories/auth_repository_impl.dart';
import 'package:my_listener/core/services/supabase_service.dart';
import 'package:my_listener/domain/entities/entry_block.dart';

class SyncService {
  SyncService(this._ref) {
    _initConnectivityListener();
  }

  final Ref _ref;
  bool _isSyncing = false;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Timer? _syncTimer;

  AppDatabase get _db => _ref.read(databaseProvider);
  SupabaseService get _cloud => _ref.read(supabaseServiceProvider);
  SharedPreferences get _prefs => _ref.read(sharedPreferencesProvider);

  bool get isSyncing => _isSyncing;

  // ─── INITIALIZATION ────────────────────────────────────────────────────────

  void _initConnectivityListener() {
    // Check and trigger sync on startup
    triggerSync();

    // Listen to network changes
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((results) {
      if (results.isNotEmpty && !results.contains(ConnectivityResult.none)) {
        debugPrint('SyncService: Internet connected, triggering sync.');
        triggerSync();
      }
    });

    // Run a periodic sync every 60 seconds
    _syncTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      triggerSync();
    });
  }

  void dispose() {
    _connectivitySubscription?.cancel();
    _syncTimer?.cancel();
  }

  // ─── TRIGGER SYNC ──────────────────────────────────────────────────────────

  Future<void> triggerSync() async {
    if (_isSyncing) return;
    
    // Check internet and auth
    final online = await _cloud.hasInternet();
    final loggedIn = await _cloud.isLoggedIn();

    if (!online || !loggedIn) {
      return;
    }

    _isSyncing = true;
    debugPrint('SyncService: Starting cloud synchronization...');

    try {
      // 1. Process Deletions (Cloud deletion queue)
      await _syncDeletions();

      // 2. Upload Pending Changes (Local -> Cloud)
      await _syncUploads();

      // 3. Download and Resolve Conflicts (Cloud -> Local)
      await _syncDownloads();

      await _prefs.setString('last_sync_time', DateTime.now().toIso8601String());
      debugPrint('SyncService: Cloud sync completed successfully.');
    } catch (e) {
      debugPrint('SyncService: Sync failed with error: $e');
    } finally {
      _isSyncing = false;
    }
  }

  // ─── DELETIONS SYNC ────────────────────────────────────────────────────────

  Future<void> _syncDeletions() async {
    // Entries
    final deletedEntries = _prefs.getStringList('deleted_entries') ?? [];
    for (final idStr in deletedEntries) {
      final id = int.tryParse(idStr);
      if (id != null) await _cloud.deleteEntry(id);
    }
    await _prefs.remove('deleted_entries');

    // Attachments
    final deletedAttachments = _prefs.getStringList('deleted_attachments') ?? [];
    for (final idStr in deletedAttachments) {
      final id = int.tryParse(idStr);
      if (id != null) await _cloud.deleteAttachment(id);
    }
    await _prefs.remove('deleted_attachments');

    // Tags
    final deletedTags = _prefs.getStringList('deleted_tags') ?? [];
    for (final idStr in deletedTags) {
      final id = int.tryParse(idStr);
      if (id != null) await _cloud.deleteTag(id);
    }
    await _prefs.remove('deleted_tags');

    // Entry Tags (Junction)
    final deletedEntryTags = _prefs.getStringList('deleted_entry_tags') ?? [];
    for (final pairStr in deletedEntryTags) {
      final parts = pairStr.split('_');
      if (parts.length == 2) {
        final entryId = int.tryParse(parts[0]);
        final tagId = int.tryParse(parts[1]);
        if (entryId != null && tagId != null) {
          await _cloud.deleteEntryTag(entryId, tagId);
        }
      }
    }
    await _prefs.remove('deleted_entry_tags');

    // Books
    final deletedBooks = _prefs.getStringList('deleted_books') ?? [];
    for (final idStr in deletedBooks) {
      final id = int.tryParse(idStr);
      if (id != null) await _cloud.deleteBook(id);
    }
    await _prefs.remove('deleted_books');

    // Chapters
    final deletedChapters = _prefs.getStringList('deleted_chapters') ?? [];
    for (final idStr in deletedChapters) {
      final id = int.tryParse(idStr);
      if (id != null) await _cloud.deleteChapter(id);
    }
    await _prefs.remove('deleted_chapters');
  }

  // ─── UPLOADS SYNC ──────────────────────────────────────────────────────────

  Future<void> _syncUploads() async {
    // 1. Tags
    final pendingTags = await (_db.select(_db.tags)..where((t) => t.syncStatus.equals('pending'))).get();
    for (final tag in pendingTags) {
      try {
        await _cloud.upsertTag({
          'local_id': tag.id,
          'name': tag.name,
          'color_hex': tag.colorHex,
          'created_at': tag.createdAt.toIso8601String(),
          'updated_at': tag.updatedAt.toIso8601String(),
        });
        await (_db.update(_db.tags)..where((t) => t.id.equals(tag.id))).write(
          TagsCompanion(
            syncStatus: const Value('synced'),
            lastSyncedAt: Value(DateTime.now()),
          ),
        );
      } catch (e) {
        debugPrint('SyncService: Failed to upload tag ${tag.id}: $e');
      }
    }

    // 2. Entries
    final pendingEntries = await (_db.select(_db.diaryEntries)..where((t) => t.syncStatus.equals('pending'))).get();
    for (final entry in pendingEntries) {
      try {
        await _cloud.upsertEntry({
          'local_id': entry.id,
          'title': entry.title,
          'content': entry.content,
          'mood': entry.mood,
          'created_at': entry.createdAt.toIso8601String(),
          'updated_at': entry.updatedAt.toIso8601String(),
        });
        await (_db.update(_db.diaryEntries)..where((t) => t.id.equals(entry.id))).write(
          DiaryEntriesCompanion(
            syncStatus: const Value('synced'),
            lastSyncedAt: Value(DateTime.now()),
          ),
        );
      } catch (e) {
        debugPrint('SyncService: Failed to upload entry ${entry.id}: $e');
      }
    }

    // 3. Attachments (Upload files first, then metadata)
    final pendingAttachments = await (_db.select(_db.attachments)..where((t) => t.syncStatus.equals('pending'))).get();
    final appDir = await getApplicationDocumentsDirectory();
    final attachmentsDir = p.join(appDir.path, 'attachments');

    for (final attachment in pendingAttachments) {
      try {
        final localPath = p.join(attachmentsDir, attachment.fileName);
        final file = File(localPath);

        if (!file.existsSync()) {
          // Local file is missing, skip upload
          continue;
        }

        final bucket = await _resolveBucketForAttachment(attachment);
        final cloudUrl = await _cloud.uploadFile(
          bucket: bucket,
          fileName: attachment.fileName,
          file: file,
        );

        if (cloudUrl != null) {
          String type = 'image';
          if (bucket == 'audio') {
            type = 'audio';
          } else if (bucket == 'drawings') {
            type = 'drawing';
          } else if (bucket == 'exports') {
            type = 'pdf';
          }

          await _cloud.upsertAttachment({
            'local_id': attachment.id,
            'entry_id': attachment.entryId,
            'type': type,
            'file_name': attachment.fileName,
            'cloud_url': cloudUrl,
            'created_at': attachment.createdAt.toIso8601String(),
            'updated_at': attachment.updatedAt.toIso8601String(),
          });

          await (_db.update(_db.attachments)..where((t) => t.id.equals(attachment.id))).write(
            AttachmentsCompanion(
              cloudUrl: Value(cloudUrl),
              syncStatus: const Value('synced'),
              lastSyncedAt: Value(DateTime.now()),
            ),
          );
        }
      } catch (e) {
        debugPrint('SyncService: Failed to upload attachment ${attachment.id}: $e');
      }
    }

    // 4. EntryTags Junction
    final pendingEntryTags = await (_db.select(_db.entryTags)..where((t) => t.syncStatus.equals('pending'))).get();
    for (final row in pendingEntryTags) {
      try {
        await _cloud.upsertEntryTag({
          'entry_id': row.entryId,
          'tag_id': row.tagId,
          'created_at': row.updatedAt.toIso8601String(),
          'updated_at': row.updatedAt.toIso8601String(),
        });
        await (_db.update(_db.entryTags)
              ..where((t) => t.entryId.equals(row.entryId) & t.tagId.equals(row.tagId)))
            .write(
          EntryTagsCompanion(
            syncStatus: const Value('synced'),
            lastSyncedAt: Value(DateTime.now()),
          ),
        );
      } catch (e) {
        debugPrint('SyncService: Failed to upload entry tag connection ${row.entryId}-${row.tagId}: $e');
      }
    }

    // 5. Books
    final pendingBooks = await (_db.select(_db.books)..where((t) => t.syncStatus.equals('pending'))).get();
    for (final book in pendingBooks) {
      try {
        await _cloud.upsertBook({
          'local_id': book.id,
          'title': book.title,
          'description': book.description,
          'created_at': book.createdAt.toIso8601String(),
          'updated_at': book.updatedAt.toIso8601String(),
        });
        await (_db.update(_db.books)..where((t) => t.id.equals(book.id))).write(
          BooksCompanion(
            syncStatus: const Value('synced'),
            lastSyncedAt: Value(DateTime.now()),
          ),
        );
      } catch (e) {
        debugPrint('SyncService: Failed to upload book ${book.id}: $e');
      }
    }

    // 6. Chapters
    final pendingChapters = await (_db.select(_db.bookChapters)..where((t) => t.syncStatus.equals('pending'))).get();
    for (final chapter in pendingChapters) {
      try {
        await _cloud.upsertChapter({
          'local_id': chapter.id,
          'book_id': chapter.bookId,
          'title': chapter.title,
          'content': chapter.content,
          'order_index': chapter.orderIndex,
          'original_entry_id': chapter.originalEntryId,
          'created_at': chapter.createdAt.toIso8601String(),
          'updated_at': chapter.updatedAt.toIso8601String(),
        });
        await (_db.update(_db.bookChapters)..where((t) => t.id.equals(chapter.id))).write(
          BookChaptersCompanion(
            syncStatus: const Value('synced'),
            lastSyncedAt: Value(DateTime.now()),
          ),
        );
      } catch (e) {
        debugPrint('SyncService: Failed to upload chapter ${chapter.id}: $e');
      }
    }
  }

  // ─── DOWNLOADS & CONFLICT RESOLUTION ─────────────────────────────────────

  Future<void> _syncDownloads() async {
    // 1. Tags
    final cloudTags = await _cloud.downloadTags();
    for (final cloud in cloudTags) {
      final localId = cloud['id'] as int;
      final local = await (_db.select(_db.tags)..where((t) => t.id.equals(localId))).getSingleOrNull();

      final cloudUpdated = DateTime.tryParse(cloud['updated_at'] ?? cloud['created_at'] ?? '') ?? DateTime.now();
      if (local == null) {
        await _db.into(_db.tags).insert(TagsCompanion.insert(
          id: Value(localId),
          name: cloud['name'],
          colorHex: Value(cloud['color'] ?? ''),
          createdAt: Value(DateTime.tryParse(cloud['created_at'] ?? '') ?? DateTime.now()),
          updatedAt: Value(cloudUpdated),
          syncStatus: const Value('synced'),
          lastSyncedAt: Value(DateTime.now()),
        ));
      } else if (cloudUpdated.isAfter(local.updatedAt)) {
        await (_db.update(_db.tags)..where((t) => t.id.equals(localId))).write(
          TagsCompanion(
            name: Value(cloud['name']),
            colorHex: Value(cloud['color'] ?? ''),
            updatedAt: Value(cloudUpdated),
            syncStatus: const Value('synced'),
            lastSyncedAt: Value(DateTime.now()),
          ),
        );
      }
    }

    // 2. Entries
    final cloudEntries = await _cloud.downloadEntries();
    for (final cloud in cloudEntries) {
      final localId = cloud['id'] as int;
      final local = await (_db.select(_db.diaryEntries)..where((t) => t.id.equals(localId))).getSingleOrNull();

      final cloudUpdated = DateTime.tryParse(cloud['updated_at'] ?? cloud['created_at'] ?? '') ?? DateTime.now();
      if (local == null) {
        await _db.into(_db.diaryEntries).insert(DiaryEntriesCompanion.insert(
          id: Value(localId),
          title: Value(cloud['title']),
          content: Value(cloud['content']),
          mood: Value(cloud['mood']),
          createdAt: Value(DateTime.tryParse(cloud['created_at'] ?? '') ?? DateTime.now()),
          updatedAt: Value(cloudUpdated),
          syncStatus: const Value('synced'),
          lastSyncedAt: Value(DateTime.now()),
        ));
      } else if (cloudUpdated.isAfter(local.updatedAt)) {
        await (_db.update(_db.diaryEntries)..where((t) => t.id.equals(localId))).write(
          DiaryEntriesCompanion(
            title: Value(cloud['title']),
            content: Value(cloud['content']),
            mood: Value(cloud['mood']),
            updatedAt: Value(cloudUpdated),
            syncStatus: const Value('synced'),
            lastSyncedAt: Value(DateTime.now()),
          ),
        );
      }
    }

    // 3. Attachments (Download files locally if not present)
    final cloudAttachments = await _cloud.downloadAttachments();
    final appDir = await getApplicationDocumentsDirectory();
    final attachmentsDir = p.join(appDir.path, 'attachments');
    final dir = Directory(attachmentsDir);
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }

    for (final cloud in cloudAttachments) {
      final localId = cloud['id'] as int;
      final local = await (_db.select(_db.attachments)..where((t) => t.id.equals(localId))).getSingleOrNull();

      final cloudUpdated = DateTime.tryParse(cloud['updated_at'] ?? cloud['created_at'] ?? '') ?? DateTime.now();
      final fileName = cloud['local_path'] as String;
      final cloudUrl = cloud['cloud_url'] as String?;

      if (local == null) {
        await _db.into(_db.attachments).insert(AttachmentsCompanion.insert(
          id: Value(localId),
          entryId: cloud['entry_id'],
          fileName: fileName,
          cloudUrl: Value(cloudUrl),
          createdAt: Value(DateTime.tryParse(cloud['created_at'] ?? '') ?? DateTime.now()),
          updatedAt: Value(cloudUpdated),
          syncStatus: const Value('synced'),
          lastSyncedAt: Value(DateTime.now()),
        ));
      } else if (cloudUpdated.isAfter(local.updatedAt)) {
        await (_db.update(_db.attachments)..where((t) => t.id.equals(localId))).write(
          AttachmentsCompanion(
            entryId: Value(cloud['entry_id']),
            fileName: Value(fileName),
            cloudUrl: Value(cloudUrl),
            updatedAt: Value(cloudUpdated),
            syncStatus: const Value('synced'),
            lastSyncedAt: Value(DateTime.now()),
          ),
        );
      }

      // Download file physically from cloudUrl if missing locally
      if (cloudUrl != null && cloudUrl.isNotEmpty) {
        final localFilePath = p.join(attachmentsDir, fileName);
        final file = File(localFilePath);
        if (!file.existsSync()) {
          try {
            debugPrint('SyncService: Downloading file $fileName locally...');
            final request = await HttpClient().getUrl(Uri.parse(cloudUrl));
            final response = await request.close();
            if (response.statusCode == 200) {
              final bytes = await response.fold<List<int>>([], (p, e) => p..addAll(e));
              await file.writeAsBytes(bytes);
              debugPrint('SyncService: Successfully restored file $fileName.');
            }
          } catch (e) {
            debugPrint('SyncService: Failed to download file $fileName: $e');
          }
        }
      }
    }

    // 4. EntryTags Junction
    final cloudEntryTags = await _cloud.downloadEntryTags();
    for (final cloud in cloudEntryTags) {
      final entryId = cloud['entry_id'] as int;
      final tagId = cloud['tag_id'] as int;

      final local = await (_db.select(_db.entryTags)
            ..where((t) => t.entryId.equals(entryId) & t.tagId.equals(tagId)))
          .getSingleOrNull();

      if (local == null) {
        final entryExists = await (_db.select(_db.diaryEntries)..where((t) => t.id.equals(entryId))).getSingleOrNull() != null;
        final tagExists = await (_db.select(_db.tags)..where((t) => t.id.equals(tagId))).getSingleOrNull() != null;
        if (entryExists && tagExists) {
          await _db.into(_db.entryTags).insert(EntryTagsCompanion.insert(
            entryId: entryId,
            tagId: tagId,
            syncStatus: const Value('synced'),
            lastSyncedAt: Value(DateTime.now()),
            updatedAt: Value(DateTime.tryParse(cloud['updated_at'] ?? cloud['created_at'] ?? '') ?? DateTime.now()),
          ));
        }
      }
    }

    // 5. Books
    final cloudBooks = await _cloud.downloadBooks();
    for (final cloud in cloudBooks) {
      final localId = cloud['id'] as int;
      final local = await (_db.select(_db.books)..where((t) => t.id.equals(localId))).getSingleOrNull();

      final cloudUpdated = DateTime.tryParse(cloud['updated_at'] ?? cloud['created_at'] ?? '') ?? DateTime.now();
      if (local == null) {
        await _db.into(_db.books).insert(BooksCompanion.insert(
          id: Value(localId),
          title: cloud['title'],
          description: Value(cloud['description']),
          createdAt: Value(DateTime.tryParse(cloud['created_at'] ?? '') ?? DateTime.now()),
          updatedAt: Value(cloudUpdated),
          syncStatus: const Value('synced'),
          lastSyncedAt: Value(DateTime.now()),
        ));
      } else if (cloudUpdated.isAfter(local.updatedAt)) {
        await (_db.update(_db.books)..where((t) => t.id.equals(localId))).write(
          BooksCompanion(
            title: Value(cloud['title']),
            description: Value(cloud['description']),
            updatedAt: Value(cloudUpdated),
            syncStatus: const Value('synced'),
            lastSyncedAt: Value(DateTime.now()),
          ),
        );
      }
    }

    // 6. Chapters
    final cloudChapters = await _cloud.downloadChapters();
    for (final cloud in cloudChapters) {
      final localId = cloud['id'] as int;
      final local = await (_db.select(_db.bookChapters)..where((t) => t.id.equals(localId))).getSingleOrNull();

      final cloudUpdated = DateTime.tryParse(cloud['updated_at'] ?? cloud['created_at'] ?? '') ?? DateTime.now();
      if (local == null) {
        final bookId = cloud['book_id'] as int;
        final bookExists = await (_db.select(_db.books)..where((t) => t.id.equals(bookId))).getSingleOrNull() != null;
        if (bookExists) {
          await _db.into(_db.bookChapters).insert(BookChaptersCompanion.insert(
            id: Value(localId),
            bookId: bookId,
            title: cloud['title'],
            content: cloud['content'],
            orderIndex: cloud['order_index'],
            originalEntryId: Value(cloud['original_entry_id']),
            createdAt: Value(DateTime.tryParse(cloud['created_at'] ?? '') ?? DateTime.now()),
            updatedAt: Value(cloudUpdated),
            syncStatus: const Value('synced'),
            lastSyncedAt: Value(DateTime.now()),
          ));
        }
      } else if (cloudUpdated.isAfter(local.updatedAt)) {
        await (_db.update(_db.bookChapters)..where((t) => t.id.equals(localId))).write(
          BookChaptersCompanion(
            bookId: Value(cloud['book_id']),
            title: Value(cloud['title']),
            content: Value(cloud['content']),
            orderIndex: Value(cloud['order_index']),
            originalEntryId: Value(cloud['original_entry_id']),
            updatedAt: Value(cloudUpdated),
            syncStatus: const Value('synced'),
            lastSyncedAt: Value(DateTime.now()),
          ),
        );
      }
    }
  }

  // ─── MANUAL RESTORE SYSTEM ─────────────────────────────────────────────────

  Future<void> restoreData() async {
    if (_isSyncing) return;

    final online = await _cloud.hasInternet();
    final loggedIn = await _cloud.isLoggedIn();

    if (!online) {
      throw Exception('Internet connection is required to restore data.');
    }
    if (!loggedIn) {
      throw Exception('Please sign in to restore your cloud backup.');
    }

    _isSyncing = true;
    debugPrint('SyncService: Manually restoring all cloud data...');

    try {
      await _syncDownloads();
      await _prefs.setString('last_sync_time', DateTime.now().toIso8601String());
      debugPrint('SyncService: Restore completed successfully.');
    } finally {
      _isSyncing = false;
    }
  }

  // ─── UTILITY HELPERS ───────────────────────────────────────────────────────

  Future<String> _resolveBucketForAttachment(Attachment attachment) async {
    final entry = await (_db.select(_db.diaryEntries)..where((t) => t.id.equals(attachment.entryId))).getSingleOrNull();
    if (entry != null && entry.content.isNotEmpty) {
      try {
        final blocks = EntryBlock.fromJsonList(entry.content);
        for (final block in blocks) {
          if (block is ImageBlock && block.fileName == attachment.fileName) {
            return 'images';
          } else if (block is DrawingBlock && block.fileName == attachment.fileName) {
            return 'drawings';
          } else if (block is VoiceBlock && block.fileName == attachment.fileName) {
            return 'audio';
          }
        }
      } catch (_) {}
    }

    // Fallbacks based on file extension
    final ext = p.extension(attachment.fileName).toLowerCase();
    if (ext == '.m4a' || ext == '.aac' || ext == '.mp3') {
      return 'audio';
    } else if (ext == '.pdf') {
      return 'exports';
    }
    // Default fallback
    return 'images';
  }
}

final syncServiceProvider = Provider<SyncService>((ref) {
  final service = SyncService(ref);
  ref.onDispose(() => service.dispose());
  return service;
});
