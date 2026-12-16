import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tiruppur_line_manager/data/database/app_database.dart';

Future<AppDatabase> createTestDb() async {
  sqfliteFfiInit();
  final dir = await Directory.systemTemp.createTemp('tiruppur_test_');
  final path = p.join(dir.path, 'test.db');
  final db = AppDatabase.forTest(factory: databaseFactoryFfi, path: path);
  await db.database; // open + migrate
  return db;
}

Future<void> cleanupTestDb(AppDatabase db) async {
  // Get path by opening then closing; simplest to just close.
  await db.close();
}
