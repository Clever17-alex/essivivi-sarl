import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class OfflineDb {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    final path = join(await getDatabasesPath(), 'essivivi_offline.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE pending_depots(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid_mobile TEXT UNIQUE,
            payload_json TEXT,
            created_at TEXT
          )
        ''');
      },
    );
    return _db!;
  }

  static Future<void> addPendingDepot(Map<String, dynamic> payload) async {
    final db = await database;
    await db.insert(
      'pending_depots',
      {
        'uuid_mobile': payload['uuid_mobile'],
        'payload_json': jsonEncode(payload),
        'created_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<List<Map<String, dynamic>>> getPendingDepots() async {
    final db = await database;
    return db.query('pending_depots', orderBy: 'id DESC');
  }

  static Future<int> pendingCount() async {
    final db = await database;
    final r = await db.rawQuery('SELECT COUNT(*) as c FROM pending_depots');
    return Sqflite.firstIntValue(r) ?? 0;
  }

  static Future<void> deleteByUuid(String uuid) async {
    final db = await database;
    await db.delete('pending_depots', where: 'uuid_mobile = ?', whereArgs: [uuid]);
  }
}
