import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/visit.dart';

abstract class VisitStorage {
  Future<void> insertVisit(Visit visit);
  Future<void> updateVisit(Visit visit);
  Future<void> deleteVisit(String id);
  Future<List<Visit>> getAllVisits();
  Future<List<Visit>> getPendingOrFailedVisits();
  Future<void> close();
}

class LocalStorageService implements VisitStorage {
  LocalStorageService({Database? database}) : _db = database;

  static const _tableName = 'visits';
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'field_visits.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id TEXT PRIMARY KEY,
            shop_name TEXT NOT NULL,
            outcome TEXT NOT NULL,
            note TEXT NOT NULL,
            created_at TEXT NOT NULL,
            sync_status TEXT NOT NULL,
            retry_count INTEGER NOT NULL DEFAULT 0,
            last_error TEXT
          )
        ''');
      },
    );
    return _db!;
  }

  @override
  Future<void> insertVisit(Visit visit) async {
    final db = await database;
    await db.insert(
      _tableName,
      visit.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> updateVisit(Visit visit) async {
    final db = await database;
    await db.update(
      _tableName,
      visit.toMap(),
      where: 'id = ?',
      whereArgs: [visit.id],
    );
  }

  @override
  Future<void> deleteVisit(String id) async {
    final db = await database;
    await db.delete(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<List<Visit>> getAllVisits() async {
    final db = await database;
    final rows = await db.query(_tableName, orderBy: 'created_at DESC');
    return rows.map(Visit.fromMap).toList();
  }

  @override
  Future<List<Visit>> getPendingOrFailedVisits() async {
    final db = await database;
    final rows = await db.query(
      _tableName,
      where: 'sync_status IN (?, ?)',
      whereArgs: [SyncStatus.pending.name, SyncStatus.failed.name],
      orderBy: 'created_at ASC',
    );
    return rows.map(Visit.fromMap).toList();
  }

  @override
  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
