import 'dart:io';

import 'package:sqflite/sqflite.dart';

import '../datasources/asset_database.dart';
import '../models/asset.dart';
import '../models/asset_state.dart';
import '../../services/sync/sync_service.dart';

class AssetRepository {
  AssetRepository({required AssetDatabase database}) : _database = database;

  final AssetDatabase _database;

  Future<void> initialize() async {
    await _database.database;
  }

  Future<List<Asset>> getAllAssets() async {
    final db = await _database.database;
    final maps = await db.query(
      'assets',
      orderBy: 'barcode COLLATE NOCASE ASC',
    );
    return maps.map(Asset.fromMap).toList();
  }

  Future<DateTime> getLatestModified() async {
    final db = await _database.database;
    final result = await db.rawQuery('SELECT MAX(last_modified) as latest FROM assets');
    if (result.isEmpty) {
      return DateTime.fromMillisecondsSinceEpoch(0);
    }
    final latest = result.first['latest'] as String?;
    if (latest == null) {
      return DateTime.fromMillisecondsSinceEpoch(0);
    }
    return DateTime.parse(latest);
  }

  Future<Asset?> getAssetByBarcode(String barcode) async {
    final db = await _database.database;
    final maps = await db.query(
      'assets',
      where: 'barcode = ?',
      whereArgs: [barcode],
    );
    if (maps.isEmpty) return null;
    return Asset.fromMap(maps.first);
  }

  Future<Asset> insertAsset({
    required String barcode,
    required AssetState state,
    String? location,
    String? notes,
    String? photoPath,
  }) async {
    final db = await _database.database;
    final id = await db.insert(
      'assets',
      {
        'barcode': barcode,
        'state': state.name,
        'location': location,
        'notes': notes,
        'photo_path': photoPath,
        'last_modified': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    return Asset(
      id: id,
      barcode: barcode,
      state: state,
      location: location,
      notes: notes,
      photoPath: photoPath,
    );
  }

  Future<Asset> updateAsset(Asset asset) async {
    final db = await _database.database;
    final updated = asset.copyWith(lastModified: DateTime.now());
    await db.update(
      'assets',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [asset.id],
    );
    return updated;
  }

  Future<void> deleteAssets(List<int> ids) async {
    if (ids.isEmpty) return;
    final db = await _database.database;
    await db.delete(
      'assets',
      where: 'id IN (${List.filled(ids.length, '?').join(',')})',
      whereArgs: ids,
    );
  }

  Future<void> syncWithCloud(SyncService syncService) async {
    final file = await _database.exportDatabaseFile();
    await syncService.syncDatabase(file);
  }

  Future<void> replaceDatabaseFile(File dbFile) async {
    await _database.replaceDatabase(dbFile);
  }
}
