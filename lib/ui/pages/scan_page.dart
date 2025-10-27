import 'package:flutter/material.dart';

import '../../data/models/asset.dart';
import '../../services/asset_service.dart';
import '../widgets/barcode_input.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key, required this.assetService});

  final AssetService assetService;

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final TextEditingController _barcodeController = TextEditingController();
  Asset? _asset;
  String? _error;
  bool _loading = false;

  Future<void> _lookupAsset(String barcode) async {
    if (barcode.isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final asset = await widget.assetService.findAssetByBarcode(barcode);
      setState(() {
        _asset = asset;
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan Asset')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BarcodeInputField(
              controller: _barcodeController,
              onDetected: _lookupAsset,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _lookupAsset(_barcodeController.text),
              icon: const Icon(Icons.search),
              label: const Text('Search'),
            ),
            const SizedBox(height: 24),
            if (_loading) const LinearProgressIndicator(),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            if (_asset != null) _AssetDetails(asset: _asset!),
            if (!_loading && _asset == null && _error == null)
              const Text('Scan or enter a barcode to view telephone information.'),
          ],
        ),
      ),
    );
  }
}

class _AssetDetails extends StatelessWidget {
  const _AssetDetails({required this.asset});

  final Asset asset;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(top: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Barcode: ${asset.barcode}', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text('State: ${asset.state.label}'),
            if (asset.location != null) Text('Location: ${asset.location}'),
            if (asset.notes != null) Text('Notes: ${asset.notes}'),
            if (asset.photoPath != null) Text('Photo: ${asset.photoPath}'),
            Text('Last modified: ${asset.lastModified}'),
          ],
        ),
      ),
    );
  }
}
