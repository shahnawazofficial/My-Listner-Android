import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

class SupabaseConfig {
  static const String url = 'https://mhjzmsghhhgvcaiokgsh.supabase.co';
  static const String anonKey = 'sb_publishable_poIFjDizUeKv3YfF6Dm0gQ_3EP1-xnr';
}

class SupabaseService {
  SupabaseService();

  SupabaseClient get _client => Supabase.instance.client;

  bool get isInitialized {
    try {
      final _ = Supabase.instance.client;
      return true;
    } catch (_) {
      return false;
    }
  }

  // ─── CONNECTIVITY ──────────────────────────────────────────────────────────

  Future<bool> hasInternet() async {
    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      if (connectivityResult.contains(ConnectivityResult.none)) {
        return false;
      }
      final result = await InternetAddress.lookup('google.com').timeout(const Duration(seconds: 3));
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  // ─── AUTHENTICATION ────────────────────────────────────────────────────────

  User? get currentUser {
    if (!isInitialized) return null;
    return _client.auth.currentUser;
  }

  Future<bool> isLoggedIn() async {
    if (!isInitialized) return false;
    return _client.auth.currentSession != null;
  }

  Future<User?> signUp({
    required String email,
    required String password,
    required String name,
  }) async {
    if (!isInitialized) throw Exception('Cloud service is not initialized');
    final response = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'name': name.trim()},
    );
    final user = response.user;
    if (user != null) {
      // Upsert profile according to profiles table definition: id, email, display_name, created_at
      await _client.from('profiles').upsert({
        'id': user.id,
        'email': email.trim().toLowerCase(),
        'display_name': name.trim(),
        'created_at': DateTime.now().toIso8601String(),
      });
    }
    return user;
  }

  Future<User?> login({
    required String email,
    required String password,
  }) async {
    if (!isInitialized) throw Exception('Cloud service is not initialized');
    final response = await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    return response.user;
  }

  Future<bool> signInWithGoogle() async {
    if (!isInitialized) throw Exception('Cloud service is not initialized');
    try {
      final success = await _client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: kIsWeb ? null : 'my-listener://login-callback',
      );
      return success;
    } catch (e) {
      debugPrint('Google Sign-In Error: $e');
      return false;
    }
  }

  Future<void> logout() async {
    if (!isInitialized) return;
    await _client.auth.signOut();
  }

  // ─── DATABASE OPERATIONS (UPSERT FOR SYNC) ───────────────────────────────

  Future<void> upsertEntry(Map<String, dynamic> data) async {
    if (!isInitialized) return;
    final userId = currentUser?.id;
    if (userId == null) return;
    
    final payload = {
      'id': data['local_id'],
      'user_id': userId,
      'title': data['title'],
      'content': data['content'],
      'mood': data['mood'],
      'created_at': data['created_at'],
      'updated_at': data['updated_at'],
    };
    await _client.from('entries').upsert(payload);
  }

  Future<void> upsertAttachment(Map<String, dynamic> data) async {
    if (!isInitialized) return;
    final userId = currentUser?.id;
    if (userId == null) return;

    final payload = {
      'id': data['local_id'],
      'entry_id': data['entry_id'],
      'user_id': userId,
      'type': data['type'],
      'local_path': data['local_path'] ?? data['file_name'],
      'cloud_url': data['cloud_url'],
      'created_at': data['created_at'],
    };
    await _client.from('attachments').upsert(payload);
  }

  Future<void> upsertTag(Map<String, dynamic> data) async {
    if (!isInitialized) return;
    final userId = currentUser?.id;
    if (userId == null) return;

    final payload = {
      'id': data['local_id'],
      'user_id': userId,
      'name': data['name'],
      'color': data['color'] ?? data['color_hex'],
      'created_at': data['created_at'],
    };
    await _client.from('tags').upsert(payload);
  }

  Future<void> upsertEntryTag(Map<String, dynamic> data) async {
    if (!isInitialized) return;
    final userId = currentUser?.id;
    if (userId == null) return;

    final payload = {
      'entry_id': data['entry_id'],
      'tag_id': data['tag_id'],
      'user_id': userId,
      'created_at': data['created_at'],
    };
    await _client.from('entry_tags').upsert(payload);
  }

  Future<void> upsertBook(Map<String, dynamic> data) async {
    if (!isInitialized) return;
    final userId = currentUser?.id;
    if (userId == null) return;

    final payload = {
      'id': data['local_id'],
      'user_id': userId,
      'title': data['title'],
      'description': data['description'],
      'created_at': data['created_at'],
    };
    await _client.from('books').upsert(payload);
  }

  Future<void> upsertChapter(Map<String, dynamic> data) async {
    if (!isInitialized) return;
    final userId = currentUser?.id;
    if (userId == null) return;

    final payload = {
      'id': data['local_id'],
      'book_id': data['book_id'],
      'user_id': userId,
      'title': data['title'],
      'content': data['content'],
      'order_index': data['order_index'],
      'original_entry_id': data['original_entry_id'],
      'created_at': data['created_at'],
    };
    await _client.from('book_chapters').upsert(payload);
  }

  // ─── DELETE OPERATIONS FOR SYNC ──────────────────────────────────────────

  Future<void> deleteEntry(int localId) async {
    if (!isInitialized) return;
    final userId = currentUser?.id;
    if (userId == null) return;
    await _client.from('entries').delete().eq('user_id', userId).eq('id', localId);
  }

  Future<void> deleteAttachment(int localId) async {
    if (!isInitialized) return;
    final userId = currentUser?.id;
    if (userId == null) return;
    await _client.from('attachments').delete().eq('user_id', userId).eq('id', localId);
  }

  Future<void> deleteTag(int localId) async {
    if (!isInitialized) return;
    final userId = currentUser?.id;
    if (userId == null) return;
    await _client.from('tags').delete().eq('user_id', userId).eq('id', localId);
  }

  Future<void> deleteEntryTag(int entryId, int tagId) async {
    if (!isInitialized) return;
    final userId = currentUser?.id;
    if (userId == null) return;
    await _client.from('entry_tags').delete().eq('user_id', userId).eq('entry_id', entryId).eq('tag_id', tagId);
  }

  Future<void> deleteBook(int localId) async {
    if (!isInitialized) return;
    final userId = currentUser?.id;
    if (userId == null) return;
    await _client.from('books').delete().eq('user_id', userId).eq('id', localId);
  }

  Future<void> deleteChapter(int localId) async {
    if (!isInitialized) return;
    final userId = currentUser?.id;
    if (userId == null) return;
    await _client.from('book_chapters').delete().eq('user_id', userId).eq('id', localId);
  }

  // ─── STORAGE OPERATIONS ────────────────────────────────────────────────────

  Future<String?> uploadFile({
    required String bucket,
    required String fileName,
    required File file,
  }) async {
    if (!isInitialized) return null;
    final userId = currentUser?.id;
    if (userId == null) return null;

    final storagePath = '$userId/$fileName';
    try {
      await _client.storage.from(bucket).upload(
            storagePath,
            file,
            fileOptions: const FileOptions(cacheControl: '3600', upsert: true),
          );
      final url = _client.storage.from(bucket).getPublicUrl(storagePath);
      return url;
    } catch (e) {
      debugPrint('Error uploading file to $bucket bucket: $e');
      return null;
    }
  }

  // ─── RESTORE ENGINE (DOWNLOAD ALL CLOUD DATA) ──────────────────────────────────

  Future<List<Map<String, dynamic>>> downloadEntries() async {
    if (!isInitialized) return [];
    final userId = currentUser?.id;
    if (userId == null) return [];
    final res = await _client.from('entries').select().eq('user_id', userId);
    return List<Map<String, dynamic>>.from(res);
  }

  Future<List<Map<String, dynamic>>> downloadAttachments() async {
    if (!isInitialized) return [];
    final userId = currentUser?.id;
    if (userId == null) return [];
    final res = await _client.from('attachments').select().eq('user_id', userId);
    return List<Map<String, dynamic>>.from(res);
  }

  Future<List<Map<String, dynamic>>> downloadTags() async {
    if (!isInitialized) return [];
    final userId = currentUser?.id;
    if (userId == null) return [];
    final res = await _client.from('tags').select().eq('user_id', userId);
    return List<Map<String, dynamic>>.from(res);
  }

  Future<List<Map<String, dynamic>>> downloadEntryTags() async {
    if (!isInitialized) return [];
    final userId = currentUser?.id;
    if (userId == null) return [];
    final res = await _client.from('entry_tags').select().eq('user_id', userId);
    return List<Map<String, dynamic>>.from(res);
  }

  Future<List<Map<String, dynamic>>> downloadBooks() async {
    if (!isInitialized) return [];
    final userId = currentUser?.id;
    if (userId == null) return [];
    final res = await _client.from('books').select().eq('user_id', userId);
    return List<Map<String, dynamic>>.from(res);
  }

  Future<List<Map<String, dynamic>>> downloadChapters() async {
    if (!isInitialized) return [];
    final userId = currentUser?.id;
    if (userId == null) return [];
    final res = await _client.from('book_chapters').select().eq('user_id', userId);
    return List<Map<String, dynamic>>.from(res);
  }
}

final supabaseServiceProvider = Provider<SupabaseService>((ref) {
  return SupabaseService();
});
