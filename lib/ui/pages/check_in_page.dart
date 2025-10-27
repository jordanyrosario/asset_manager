import 'package:flutter/material.dart';

import '../../data/models/asset_state.dart';
import '../../services/asset_service.dart';
import '../widgets/barcode_input.dart';

class CheckInPage extends StatefulWidget {
  const CheckInPage({super.key, required this.assetService});

  final AssetService assetService;

  @override
  State<CheckInPage> createState() => _CheckInPageState();
}

class _CheckInPageState extends State<CheckInPage> {
  final TextEditingController _barcodeController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  AssetState _selectedState = AssetState.inventory;
  bool _loading = false;
  String? _message;
  String? _error;

  Future<void> _submit() async {
    final barcode = _barcodeController.text.trim();
    if (barcode.isEmpty) {
      setState(() {
        _error = 'Please scan or enter a barcode.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _message = null;
    });
    try {
      final asset = await widget.assetService.checkIn(
        barcode: barcode,
        state: _selectedState,
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      );
      setState(() {
        _message = 'Asset ${asset.barcode} updated as ${asset.state.label}.';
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
      appBar: AppBar(title: const Text('Check-In Telephone')),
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
            Text('Status', style: Theme.of(context).textTheme.titleMedium),
            Wrap(
              spacing: 12,
              children: [
                _StatusChoice(
                  label: 'New',
                  value: AssetState.inventory,
                  groupValue: _selectedState,
                  onChanged: (state) => setState(() => _selectedState = state),
                ),
                _StatusChoice(
                  label: 'Broken',
                  value: AssetState.broken,
                  groupValue: _selectedState,
                  onChanged: (state) => setState(() => _selectedState = state),
                ),
                _StatusChoice(
                  label: 'Decommissioned',
                  value: AssetState.decommissioned,
                  groupValue: _selectedState,
                  onChanged: (state) => setState(() => _selectedState = state),
                ),
                _StatusChoice(
                  label: 'Repaired',
                  value: AssetState.repaired,
                  groupValue: _selectedState,
                  onChanged: (state) => setState(() => _selectedState = state),
                ),
              ],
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
              icon: const Icon(Icons.assignment_return),
              label: const Text('Check-In'),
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

class _StatusChoice extends StatelessWidget {
  const _StatusChoice({
    required this.label,
    required this.value,
    required this.groupValue,
    required this.onChanged,
  });

  final String label;
  final AssetState value;
  final AssetState groupValue;
  final ValueChanged<AssetState> onChanged;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: value == groupValue,
      onSelected: (_) => onChanged(value),
    );
  }
}
