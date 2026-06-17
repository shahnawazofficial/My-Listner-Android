import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_listener/data/database/app_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    channel.setMockMethodCallHandler((MethodCall methodCall) async {
      return '.';
    });
  });

  test('Database opens successfully and all tables can be queried', () async {
    final db = AppDatabase();
    
    // Verify we can query users
    final users = await db.select(db.users).get();
    expect(users, isNotNull);
    
    // Verify we can query diary entries
    final entries = await db.select(db.diaryEntries).get();
    expect(entries, isNotNull);

    // Verify we can query attachments
    final attachments = await db.select(db.attachments).get();
    expect(attachments, isNotNull);

    // Verify we can query tags
    final tags = await db.select(db.tags).get();
    expect(tags, isNotNull);

    // Verify we can query entryTags
    final entryTags = await db.select(db.entryTags).get();
    expect(entryTags, isNotNull);

    // Verify we can query books
    final books = await db.select(db.books).get();
    expect(books, isNotNull);

    // Verify we can query bookChapters
    final bookChapters = await db.select(db.bookChapters).get();
    expect(bookChapters, isNotNull);

    await db.close();
  });
}
