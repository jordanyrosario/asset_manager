import 'package:flutter/material.dart';

import '../../data/models/asset.dart';
import '../../services/asset_service.dart';
import '../widgets/barcode_input.dart';

class RepairPage extends StatefulWidget {
  const RepairPage({super.key, required this.assetService});

  final AssetService assetService;

  @override
  State<RepairPage> createState() => _RepairPageState();
}

class _RepairPageState extends State<RepairPage> {
  final TextEditingController _barcodeController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final List<String> _barcodes = <String>[];
  List<Asset>? _result;
  bool _loading = false;
  String? _error;

  Future<void> _addBarcode(String barcode) async {
    final trimmed = barcode.trim();
    if (trimmed.isEmpty) return;
    setState(() {
      if (!_barcodes.contains(trimmed)) {
        _barcodes.add(trimmed);
      }
      _barcodeController.clear();
      _result = null;
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (_barcodes.isEmpty) {
      setState(() {
        _error = 'Scan or add at least one barcode.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final assets = await widget.assetService.sendForRepair(
        barcodes: _barcodes,
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      );
      setState(() {
        _result = assets;
      });
    } catch (error) {
      setState(() {
        _error = error.toString();
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _barcodeController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Repair Report')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BarcodeInputField(
              controller: _barcodeController,
              onDetected: _addBarcode,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: () => _addBarcode(_barcodeController.text),
                  icon: const Icon(Icons.add),
                  label: const Text('Add barcode'),
                ),
                OutlinedButton.icon(
                  onPressed: () => setState(() {
                    _barcodes.clear();
                    _result = null;
                  }),
                  icon: const Icon(Icons.clear_all),
                  label: const Text('Clear list'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'Repair notes (optional)',
                alignLabelWithHint: true,
              ),
              minLines: 2,
              maxLines: 4,
            ),
            const SizedBox(height: 16),
            Text('Barcodes included:', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (_barcodes.isEmpty)
              const Text('No barcodes added yet.')
            else
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _barcodes
                    .map(
                      (code) => Chip(
                        label: Text(code),
                        onDeleted: () => setState(() => _barcodes.remove(code)),
                      ),
                    )
                    .toList(),
              ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loading ? null : () => _submit(),
              icon: const Icon(Icons.build),
              label: const Text('Generate repair report'),
            ),
            if (_loading) const Padding(padding: EdgeInsets.only(top: 16), child: LinearProgressIndicator()),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            if (_result != null) _RepairReport(results: _result!),
          ],
        ),
      ),
    );
  }
}

class _RepairReport extends StatelessWidget {
  const _RepairReport({required this.results});

  final List<Asset> results;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(top: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Repair dispatch report', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            ...results.map(
              (asset) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(asset.barcode),
                subtitle: Text('State: ${asset.state.label}'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
