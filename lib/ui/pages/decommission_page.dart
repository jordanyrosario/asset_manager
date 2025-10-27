import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/asset_service.dart';
import '../widgets/barcode_input.dart';

class DecommissionPage extends StatefulWidget {
  const DecommissionPage({super.key, required this.assetService});

  final AssetService assetService;

  @override
  State<DecommissionPage> createState() => _DecommissionPageState();
}

class _DecommissionPageState extends State<DecommissionPage> {
  final TextEditingController _barcodeController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final List<String> _barcodes = <String>[];
  File? _photo;
  bool _loading = false;
  String? _message;
  String? _error;

  Future<void> _addBarcode(String barcode) async {
    final trimmed = barcode.trim();
    if (trimmed.isEmpty) return;
    setState(() {
      if (!_barcodes.contains(trimmed)) {
        _barcodes.add(trimmed);
      }
      _barcodeController.clear();
      _message = null;
      _error = null;
    });
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.camera);
    if (image != null) {
      setState(() {
        _photo = File(image.path);
      });
    }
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
      _message = null;
    });
    try {
      await widget.assetService.decommission(
        barcodes: _barcodes,
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
        photoPath: _photo?.path,
      );
      setState(() {
        _message = 'Decommissioned ${_barcodes.length} assets.';
        _barcodes.clear();
        _photo = null;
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
      appBar: AppBar(title: const Text('Decommission Telephones')),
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
                  onPressed: _pickPhoto,
                  icon: const Icon(Icons.camera_alt),
                  label: Text(_photo == null ? 'Capture photo' : 'Retake photo'),
                ),
              ],
            ),
            if (_photo != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Image.file(_photo!, height: 160),
              ),
            const SizedBox(height: 16),
            TextField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                alignLabelWithHint: true,
              ),
              minLines: 2,
              maxLines: 4,
            ),
            const SizedBox(height: 16),
            Text('Barcodes to decommission:', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (_barcodes.isEmpty)
              const Text('No barcodes added yet. Scan to populate the list.')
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
              icon: const Icon(Icons.delete_forever),
              label: const Text('Decommission'),
            ),
            if (_loading) const Padding(padding: EdgeInsets.only(top: 16), child: LinearProgressIndicator()),
            if (_message != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  _message!,
                  style: TextStyle(color: Theme.of(context).colorScheme.primary),
                ),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
