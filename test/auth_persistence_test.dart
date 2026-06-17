import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart' hide isNotNull;
import 'package:flutter_test/flutter_test.dart' as ft show isNotNull;
import 'package:drift/drift.dart';
import 'package:my_listener/data/database/app_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Mock path_provider MethodChannel
  setUpAll(() {
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    channel.setMockMethodCallHandler((MethodCall methodCall) async {
      return '.'; // Return current directory for all directories in test
    });
  });

  test('Drift database persists user across database close and open', () async {
    // 1. Open database
    var db = AppDatabase();
    
    // 2. Clear users table first
    await db.delete(db.users).go();
    
    // 3. Insert a test user
    final userId = await db.insertUser(
      UsersCompanion.insert(
        name: 'Test User',
        email: 'test@example.com',
        passwordHash: 'hashedpassword',
      ),
    );
    
    // 4. Verify insertion
    var user = await db.getUserById(userId);
    expect(user, ft.isNotNull);
    expect(user!.email, equals('test@example.com'));
    
    // 5. Close database
    await db.close();
    
    // 6. Reopen database
    db = AppDatabase();
    
    // 7. Verify the user still exists in the newly opened database
    user = await db.getUserById(userId);
    expect(user, ft.isNotNull);
    expect(user!.email, equals('test@example.com'));
    
    // Clean up
    await db.delete(db.users).go();
    await db.close();
  });
}
