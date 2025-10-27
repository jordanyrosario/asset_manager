import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class AssetDatabase {
  static const _dbName = 'asset_manager.db';
  static const _dbVersion = 1;

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _openDatabase();
    return _db!;
  }

  Future<Database> _openDatabase() async {
    Directory directory = await getApplicationDocumentsDirectory();
    final path = p.join(directory.path, _dbName);
    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE assets (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            barcode TEXT UNIQUE NOT NULL,
            state TEXT NOT NULL,
            location TEXT,
            notes TEXT,
            photo_path TEXT,
            last_modified TEXT NOT NULL
          )
        ''');
      },
    );
  }

  Future<File> exportDatabaseFile() async {
    final db = await database;
    final path = db.path;
    return File(path);
  }

  Future<void> replaceDatabase(File file) async {
    if (_db != null) {
      await _db!.close();
      _db = null;
    }
    final directory = await getApplicationDocumentsDirectory();
    final path = p.join(directory.path, _dbName);
    await file.copy(path);
    _db = await _openDatabase();
  }
}
