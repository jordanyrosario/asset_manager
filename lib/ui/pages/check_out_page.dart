import 'package:flutter/material.dart';

import '../../services/asset_service.dart';
import '../widgets/barcode_input.dart';

class CheckOutPage extends StatefulWidget {
  const CheckOutPage({super.key, required this.assetService});

  final AssetService assetService;

  @override
  State<CheckOutPage> createState() => _CheckOutPageState();
}

class _CheckOutPageState extends State<CheckOutPage> {
  final TextEditingController _barcodeController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  bool _loading = false;
  String? _message;
  String? _error;

  Future<void> _submit() async {
    final barcode = _barcodeController.text.trim();
    final location = _locationController.text.trim();
    if (barcode.isEmpty || location.isEmpty) {
      setState(() {
        _error = 'Barcode and deployment location are required.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _message = null;
    });
    try {
      final asset = await widget.assetService.checkOut(
        barcode: barcode,
        location: location,
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      );
      setState(() {
        _message = 'Asset ${asset.barcode} deployed to $location.';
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
    _locationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Check-Out Telephone')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BarcodeInputField(
              controller: _barcodeController,
              onDetected: (_) => setState(() {
                _message = null;
                _error = null;
              }),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _locationController,
              decoration: const InputDecoration(labelText: 'Deployment location'),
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
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loading ? null : () => _submit(),
              icon: const Icon(Icons.assignment_returned),
              label: const Text('Check-Out'),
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
