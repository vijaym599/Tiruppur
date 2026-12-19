import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

import '../../core/constants/app_constants.dart';

// ignore_for_file: prefer_initializing_formals

class AppDatabase {
  AppDatabase._({sqflite.DatabaseFactory? factory, String? path})
    : _factory = factory,
      _overridePath = path;

  static final AppDatabase instance = AppDatabase._();

  /// Creates an independent database instance for tests (e.g. sqflite_common_ffi).
  factory AppDatabase.forTest({
    required sqflite.DatabaseFactory factory,
    String path = sqflite.inMemoryDatabasePath,
  }) {
    return AppDatabase._(factory: factory, path: path);
  }

  sqflite.Database? _db;
  final sqflite.DatabaseFactory? _factory;
  final String? _overridePath;

  Future<sqflite.Database> get database async {
    if (_db != null) return _db!;
    _db = await _open();
    return _db!;
  }

  Future<sqflite.Database> _open() async {
    final path =
        _overridePath ?? p.join(await _resolveDbDir(), AppConstants.dbName);
    final options = sqflite.OpenDatabaseOptions(
      version: AppConstants.dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    final factory = _factory;
    if (factory != null) {
      return factory.openDatabase(path, options: options);
    }
    return sqflite.openDatabase(
      path,
      version: options.version,
      onConfigure: options.onConfigure,
      onCreate: options.onCreate,
      onUpgrade: options.onUpgrade,
    );
  }

  Future<String> _resolveDbDir() async {
    final dir = await getApplicationDocumentsDirectory();
    await Directory(dir.path).create(recursive: true);
    return dir.path;
  }

  Future<void> _onCreate(sqflite.Database db, int version) async {
    await db.execute('''
      CREATE TABLE users(
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        username TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        salt TEXT NOT NULL,
        role TEXT NOT NULL,
        worker_id TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        FOREIGN KEY(worker_id) REFERENCES workers(id) ON DELETE SET NULL
      );
    ''');

    await db.execute('''
      CREATE TABLE workers(
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        phone TEXT,
        skill TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL
      );
    ''');

    await db.execute('''
      CREATE TABLE styles(
        id TEXT PRIMARY KEY,
        code TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        description TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL
      );
    ''');

    await db.execute('''
      CREATE TABLE operations(
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL UNIQUE,
        default_rate REAL NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL
      );
    ''');

    await db.execute('''
      CREATE TABLE style_operations(
        id TEXT PRIMARY KEY,
        style_id TEXT NOT NULL,
        operation_id TEXT NOT NULL,
        rate REAL NOT NULL,
        UNIQUE(style_id, operation_id),
        FOREIGN KEY(style_id) REFERENCES styles(id) ON DELETE CASCADE,
        FOREIGN KEY(operation_id) REFERENCES operations(id) ON DELETE CASCADE
      );
    ''');

    await db.execute('''
      CREATE TABLE orders(
        id TEXT PRIMARY KEY,
        order_no TEXT NOT NULL UNIQUE,
        customer_name TEXT NOT NULL,
        style_id TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        status TEXT NOT NULL,
        due_date TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY(style_id) REFERENCES styles(id)
      );
    ''');

    await db.execute('''
      CREATE TABLE order_assignments(
        id TEXT PRIMARY KEY,
        order_id TEXT NOT NULL,
        worker_id TEXT NOT NULL,
        style_operation_id TEXT NOT NULL,
        operation_id TEXT NOT NULL,
        rate_snapshot REAL NOT NULL,
        assigned_date TEXT NOT NULL,
        status TEXT NOT NULL,
        UNIQUE(order_id, worker_id, style_operation_id),
        FOREIGN KEY(order_id) REFERENCES orders(id) ON DELETE CASCADE,
        FOREIGN KEY(worker_id) REFERENCES workers(id),
        FOREIGN KEY(style_operation_id) REFERENCES style_operations(id),
        FOREIGN KEY(operation_id) REFERENCES operations(id)
      );
    ''');

    await db.execute('''
      CREATE TABLE production_submissions(
        id TEXT PRIMARY KEY,
        assignment_id TEXT NOT NULL,
        worker_id TEXT NOT NULL,
        order_id TEXT NOT NULL,
        operation_id TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        work_date TEXT NOT NULL,
        week_key TEXT NOT NULL,
        status TEXT NOT NULL,
        submitted_at TEXT NOT NULL,
        reviewed_at TEXT,
        reviewed_by TEXT,
        reviewer_note TEXT,
        approved_quantity INTEGER,
        FOREIGN KEY(assignment_id) REFERENCES order_assignments(id) ON DELETE CASCADE,
        FOREIGN KEY(worker_id) REFERENCES workers(id),
        FOREIGN KEY(order_id) REFERENCES orders(id),
        FOREIGN KEY(operation_id) REFERENCES operations(id)
      );
    ''');

    await db.execute('''
      CREATE TABLE submission_reviews(
        id TEXT PRIMARY KEY,
        submission_id TEXT NOT NULL,
        action TEXT NOT NULL,
        previous_status TEXT,
        new_status TEXT NOT NULL,
        submitted_quantity INTEGER NOT NULL,
        approved_quantity INTEGER,
        reviewer_id TEXT,
        reviewer_name TEXT NOT NULL,
        note TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY(submission_id) REFERENCES production_submissions(id) ON DELETE CASCADE
      );
    ''');

    // Prevent duplicate active submissions for same assignment+date (pending/approved).
    await db.execute('''
      CREATE UNIQUE INDEX idx_submission_unique_active
      ON production_submissions(assignment_id, work_date)
      WHERE status IN ('pending','approved');
    ''');

    await db.execute('''
      CREATE TABLE payment_records(
        id TEXT PRIMARY KEY,
        worker_id TEXT NOT NULL,
        week_key TEXT NOT NULL,
        gross_amount REAL NOT NULL DEFAULT 0,
        status TEXT NOT NULL,
        paid_at TEXT,
        note TEXT,
        created_at TEXT NOT NULL,
        UNIQUE(worker_id, week_key),
        FOREIGN KEY(worker_id) REFERENCES workers(id)
      );
    ''');

    await db.execute('''
      CREATE TABLE payment_items(
        id TEXT PRIMARY KEY,
        payment_record_id TEXT NOT NULL,
        submission_id TEXT NOT NULL UNIQUE,
        amount REAL NOT NULL,
        FOREIGN KEY(payment_record_id) REFERENCES payment_records(id) ON DELETE CASCADE,
        FOREIGN KEY(submission_id) REFERENCES production_submissions(id)
      );
    ''');

    await db.execute('CREATE INDEX idx_orders_style ON orders(style_id);');
    await db.execute(
      'CREATE INDEX idx_assign_worker ON order_assignments(worker_id);',
    );
    await db.execute(
      'CREATE INDEX idx_sub_worker_week ON production_submissions(worker_id, week_key);',
    );
    await db.execute(
      'CREATE INDEX idx_sub_status ON production_submissions(status);',
    );
    await db.execute(
      'CREATE INDEX idx_review_submission ON submission_reviews(submission_id, created_at DESC);',
    );
  }

  Future<void> _onUpgrade(
    sqflite.Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      final cols = await db.rawQuery(
        "PRAGMA table_info(production_submissions)",
      );
      final hasReviewedBy = cols.any((c) => c['name'] == 'reviewed_by');
      if (!hasReviewedBy) {
        await db.execute(
          'ALTER TABLE production_submissions ADD COLUMN reviewed_by TEXT',
        );
      }
      await db.execute('''
        CREATE TABLE IF NOT EXISTS submission_reviews(
          id TEXT PRIMARY KEY,
          submission_id TEXT NOT NULL,
          action TEXT NOT NULL,
          previous_status TEXT,
          new_status TEXT NOT NULL,
          submitted_quantity INTEGER NOT NULL,
          approved_quantity INTEGER,
          reviewer_id TEXT,
          reviewer_name TEXT NOT NULL,
          note TEXT,
          created_at TEXT NOT NULL,
          FOREIGN KEY(submission_id) REFERENCES production_submissions(id) ON DELETE CASCADE
        );
      ''');
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_review_submission ON submission_reviews(submission_id, created_at DESC);',
      );
    }
  }

  Future<void> close() async {
    final db = _db;
    _db = null;
    await db?.close();
  }
}
