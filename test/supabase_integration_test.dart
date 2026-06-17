import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:my_listener/core/services/supabase_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SupabaseClient client;
  final uniqueEmail = 'integration_test_${DateTime.now().millisecondsSinceEpoch}@example.com';
  const testPassword = 'SecurePassword123!';

  setUpAll(() async {
    // Initialize Supabase with the live credentials
    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.anonKey,
    );
    client = Supabase.instance.client;
  });

  group('Supabase Live Integration & Verification Tests', () {
    test('PHASE 1 & 5: SignUp, Login, and Auth Session Verification', () async {
      print('Starting Auth Sign Up Test with email: $uniqueEmail');
      
      // 1. Sign Up
      final authResponse = await client.auth.signUp(
        email: uniqueEmail,
        password: testPassword,
      );
      
      expect(authResponse.user, isNotNull);
      expect(authResponse.user!.email, equals(uniqueEmail));
      final userId = authResponse.user!.id;
      print('Sign Up successful. User ID: $userId');

      // 2. Profile Creation (Triggers automatic schema validation)
      print('Creating test profile record...');
      await client.from('profiles').insert({
        'id': userId,
        'email': uniqueEmail,
        'display_name': 'Integration Tester',
      });
      print('Profile record created successfully.');

      // 3. Verify Session Persistence / Current User
      final currentUser = client.auth.currentUser;
      expect(currentUser, isNotNull);
      expect(currentUser!.id, equals(userId));
      print('Auth verification complete.');
    });

    test('PHASE 2 & 3: Database Tables Write/Read & RLS Enforcement', () async {
      final userId = client.auth.currentUser!.id;
      final entryId = DateTime.now().millisecondsSinceEpoch;

      print('Testing Database operations for user: $userId with entry ID: $entryId');

      // 1. Insert Entry
      print('Inserting entry...');
      await client.from('entries').insert({
        'id': entryId,
        'user_id': userId,
        'title': 'Integration Test Entry',
        'content': 'This is a test entry written during live integration checks.',
        'mood': 'happy',
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
      print('Entry inserted.');

      // 2. Fetch Entry
      print('Fetching entry...');
      final entries = await client.from('entries').select().eq('id', entryId);
      expect(entries.length, equals(1));
      expect(entries[0]['title'], equals('Integration Test Entry'));
      print('Entry retrieved successfully.');

      // 3. Insert Book
      final bookId = entryId + 1;
      print('Inserting book...');
      await client.from('books').insert({
        'id': bookId,
        'user_id': userId,
        'title': 'Test Integration Book',
        'description': 'A book containing test chapters.',
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
      print('Book inserted.');

      // 4. Insert Chapter
      final chapterId = entryId + 2;
      print('Inserting book chapter...');
      await client.from('book_chapters').insert({
        'id': chapterId,
        'book_id': bookId,
        'user_id': userId,
        'title': 'Chapter 1: The Beginning',
        'content': 'Chapter content goes here.',
        'order_index': 1,
        'original_entry_id': entryId,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
      print('Book chapter inserted.');

      // 5. Verify RLS (Check that unauthenticated client or other user cannot read)
      print('Verifying RLS restrictions...');
      // We simulate an unauthenticated query by creating a temporary client without header
      final anonClient = SupabaseClient(SupabaseConfig.url, SupabaseConfig.anonKey);
      final publicEntries = await anonClient.from('entries').select().eq('id', entryId);
      expect(publicEntries.isEmpty, isTrue);
      print('RLS Verified: Anonymous read returned 0 records.');
    });

    test('PHASE 4 & 8: Storage Upload/Download for all Buckets', () async {
      final userId = client.auth.currentUser!.id;
      final fileData = utf8.encode('Hello Live Supabase Storage Verification!') as Uint8List;
      final filePath = '$userId/integration_test_file.txt';

      final buckets = ['images', 'audio', 'drawings', 'exports'];

      for (final bucket in buckets) {
        print('Testing storage bucket: $bucket');

        // 1. Upload
        print('Uploading file to $bucket/$filePath...');
        await client.storage.from(bucket).uploadBinary(
          filePath,
          fileData,
          fileOptions: const FileOptions(
            cacheControl: '3600',
            upsert: true,
          ),
        );
        print('Upload successful.');

        // 2. Download & Verify Content
        print('Downloading file from $bucket/$filePath...');
        final downloadedBytes = await client.storage.from(bucket).download(filePath);
        final downloadedContent = utf8.decode(downloadedBytes);
        
        expect(downloadedContent, equals('Hello Live Supabase Storage Verification!'));
        print('Download verified for $bucket. Content matches.');

        // 3. Clean up storage item
        print('Cleaning up storage item from $bucket...');
        await client.storage.from(bucket).remove([filePath]);
        print('Storage cleanup complete.');
      }
    });

    tearDownAll(() async {
      // Sign out and clean up auth session
      print('Tearing down and signing out...');
      await client.auth.signOut();
      print('Signed out.');
    });
  });
}
