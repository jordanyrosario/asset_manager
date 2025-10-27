import 'dart:io';

import '../data/models/asset.dart';
import '../data/models/asset_state.dart';
import '../data/repositories/asset_repository.dart';
import 'sync/sync_service.dart';

class AssetService {
  AssetService({
    required AssetRepository repository,
    required SyncService syncService,
  })  : _repository = repository,
        _syncService = syncService;

  final AssetRepository _repository;
  final SyncService _syncService;

  Future<List<Asset>> getAssets({AssetState? filterState}) async {
    final assets = await _repository.getAllAssets();
    if (filterState == null) return assets;
    return assets.where((asset) => asset.state == filterState).toList();
  }

  Future<Asset?> findAssetByBarcode(String barcode) {
    return _repository.getAssetByBarcode(barcode);
  }

  Future<Asset> checkIn({
    required String barcode,
    required AssetState state,
    String? notes,
  }) async {
    if (state == AssetState.deployed) {
      throw ArgumentError('Check-in cannot directly set the asset to deployed.');
    }
    final existing = await _repository.getAssetByBarcode(barcode);
    if (existing != null) {
      final updated = existing.copyWith(
        state: state,
        location: null,
        notes: notes ?? existing.notes,
      );
      final saved = await _repository.updateAsset(updated);
      await _repository.syncWithCloud(_syncService);
      return saved;
    }
    final created = await _repository.insertAsset(
      barcode: barcode,
      state: state,
      notes: notes,
    );
    await _repository.syncWithCloud(_syncService);
    return created;
  }

  Future<Asset> checkOut({
    required String barcode,
    required String location,
    String? notes,
  }) async {
    final existing = await _repository.getAssetByBarcode(barcode);
    if (existing == null) {
      throw ArgumentError('Asset with barcode $barcode does not exist.');
    }
    final updated = existing.copyWith(
      state: AssetState.deployed,
      location: location,
      notes: notes ?? existing.notes,
    );
    final saved = await _repository.updateAsset(updated);
    await _repository.syncWithCloud(_syncService);
    return saved;
  }

  Future<List<Asset>> decommission({
    required List<String> barcodes,
    String? notes,
    String? photoPath,
  }) async {
    final updatedAssets = <Asset>[];
    for (final barcode in barcodes) {
      final existing = await _repository.getAssetByBarcode(barcode);
      if (existing == null) {
        final created = await _repository.insertAsset(
          barcode: barcode,
          state: AssetState.decommissioned,
          notes: _ensureBrokenNote(null, notes),
          photoPath: photoPath,
        );
        updatedAssets.add(created);
      } else {
        final updated = existing.copyWith(
          state: AssetState.decommissioned,
          location: null,
          notes: _ensureBrokenNote(existing.notes, notes),
          photoPath: photoPath ?? existing.photoPath,
        );
        updatedAssets.add(await _repository.updateAsset(updated));
      }
    }
    await _repository.syncWithCloud(_syncService);
    return updatedAssets;
  }

  Future<List<Asset>> sendForRepair({
    required List<String> barcodes,
    String? notes,
  }) async {
    final updatedAssets = <Asset>[];
    for (final barcode in barcodes) {
      final existing = await _repository.getAssetByBarcode(barcode);
      if (existing == null) {
        final created = await _repository.insertAsset(
          barcode: barcode,
          state: AssetState.repairPending,
          notes: _ensureBrokenNote(null, notes ?? 'Pending repair'),
        );
        updatedAssets.add(created);
      } else {
        final updated = existing.copyWith(
          state: AssetState.repairPending,
          location: null,
          notes: _ensureBrokenNote(existing.notes, notes ?? 'Pending repair'),
        );
        updatedAssets.add(await _repository.updateAsset(updated));
      }
    }
    await _repository.syncWithCloud(_syncService);
    return updatedAssets;
  }

  Future<Asset> updateInventoryState({
    required String barcode,
    required AssetState state,
    String? location,
    String? notes,
  }) async {
    final existing = await _repository.getAssetByBarcode(barcode);
    if (existing == null) {
      final created = await _repository.insertAsset(
        barcode: barcode,
        state: state,
        location: location,
        notes: notes,
      );
      await _repository.syncWithCloud(_syncService);
      return created;
    }
    final updated = existing.copyWith(
      state: state,
      location: location ?? existing.location,
      notes: notes ?? existing.notes,
    );
    final saved = await _repository.updateAsset(updated);
    await _repository.syncWithCloud(_syncService);
    return saved;
  }

  Future<void> refreshFromCloud(File file) async {
    await _repository.replaceDatabaseFile(file);
  }
}

String? _ensureBrokenNote(String? existing, String? update) {
  final List<String> notes = [];
  bool hasBroken = false;

  void addNote(String? note) {
    if (note == null || note.trim().isEmpty) return;
    notes.add(note.trim());
    if (note.toLowerCase().contains('broken')) {
      hasBroken = true;
    }
  }

  addNote(update);
  addNote(existing);

  if (!hasBroken) {
    notes.insert(0, 'Marked broken');
  }

  if (notes.isEmpty) {
    return null;
  }
  return notes.join('\n');
}
