import 'package:flutter/material.dart';

import '../../data/models/asset.dart';
import '../../data/models/asset_state.dart';
import '../../services/asset_service.dart';
import '../../services/sync/sync_service.dart';
import '../widgets/barcode_input.dart';

class InventoryPage extends StatefulWidget {
  const InventoryPage({
    super.key,
    required this.assetService,
    required this.syncService,
  });

  final AssetService assetService;
  final SyncService? syncService;

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  AssetState? _filter;
  Future<List<Asset>>? _future;
  bool _syncing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _future = widget.assetService.getAssets();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = widget.assetService.getAssets(filterState: _filter);
    });
  }

  void _applyFilter(AssetState? state) {
    setState(() {
      _filter = state;
      _future = widget.assetService.getAssets(filterState: state);
    });
  }

  Future<void> _syncFromCloud() async {
    final syncService = widget.syncService;
    if (syncService == null) return;
    setState(() {
      _syncing = true;
      _error = null;
    });
    try {
      final assets = await widget.assetService.getAssets();
      DateTime latest = DateTime.fromMillisecondsSinceEpoch(0);
      for (final asset in assets) {
        if (asset.lastModified.isAfter(latest)) {
          latest = asset.lastModified;
        }
      }
      final file = await syncService.downloadLatestIfNeeded(latest);
      if (file != null) {
        await widget.assetService.refreshFromCloud(file);
        await _refresh();
      }
    } catch (error) {
      setState(() {
        _error = error.toString();
      });
    } finally {
      setState(() {
        _syncing = false;
      });
    }
  }

  Future<void> _showUpdateDialog() async {
    final barcodeController = TextEditingController();
    AssetState selectedState = AssetState.inventory;
    final locationController = TextEditingController();
    final notesController = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Update inventory item'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BarcodeInputField(controller: barcodeController),
                const SizedBox(height: 12),
                DropdownButtonFormField<AssetState>(
                  value: selectedState,
                  decoration: const InputDecoration(labelText: 'State'),
                  items: AssetState.values
                      .map(
                        (state) => DropdownMenuItem(
                          value: state,
                          child: Text(state.label),
                        ),
                      )
                      .toList(),
                  onChanged: (state) {
                    if (state != null) {
                      selectedState = state;
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: locationController,
                  decoration: const InputDecoration(labelText: 'Location (optional)'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesController,
                  decoration: const InputDecoration(labelText: 'Notes (optional)'),
                  minLines: 2,
                  maxLines: 4,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Update'),
            ),
          ],
        );
      },
    );
    if (result == true) {
      final barcode = barcodeController.text.trim();
      if (barcode.isEmpty) {
        setState(() {
          _error = 'Barcode is required to update inventory.';
        });
        return;
      }
      try {
        await widget.assetService.updateInventoryState(
          barcode: barcode,
          state: selectedState,
          location: locationController.text.trim().isEmpty
              ? null
              : locationController.text.trim(),
          notes: notesController.text.trim().isEmpty ? null : notesController.text.trim(),
        );
        await _refresh();
      } catch (error) {
        setState(() {
          _error = error.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
      return Scaffold(
      appBar: AppBar(
        title: const Text('Inventory'),
        actions: [
          if (widget.syncService != null)
            IconButton(
              onPressed: _syncing ? null : () => _syncFromCloud(),
              icon: const Icon(Icons.cloud_sync),
              tooltip: 'Sync from cloud',
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showUpdateDialog(),
        icon: const Icon(Icons.qr_code_scanner),
        label: const Text('Update inventory'),
      ),
      body: FutureBuilder<List<Asset>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Failed to load assets: ${snapshot.error}'),
              ),
            );
          }
          final assets = snapshot.data ?? <Asset>[];
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<AssetState?>(
                        value: _filter,
                        decoration: const InputDecoration(labelText: 'Filter by state'),
                        items: [
                          const DropdownMenuItem<AssetState?>(
                            value: null,
                            child: Text('All'),
                          ),
                          ...AssetState.values.map(
                            (state) => DropdownMenuItem<AssetState?>(
                              value: state,
                              child: Text(state.label),
                            ),
                          ),
                        ],
                        onChanged: _applyFilter,
                      ),
                    ),
                    IconButton(
                      onPressed: () => _refresh(),
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Refresh',
                    ),
                  ],
                ),
              ),
              if (_syncing) const LinearProgressIndicator(),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    _error!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              Expanded(
                child: assets.isEmpty
                    ? const Center(child: Text('No assets found.'))
                    : ListView.separated(
                        itemCount: assets.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final asset = assets[index];
                          return ListTile(
                            leading: const Icon(Icons.phone_android),
                            title: Text(asset.barcode),
                            subtitle: Text('${asset.state.label} • ${asset.location ?? 'No location'}'),
                            trailing: Text(
                              asset.lastModified.toLocal().toString().split('.').first,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
