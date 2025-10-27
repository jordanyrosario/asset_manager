import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class BarcodeInputField extends StatefulWidget {
  const BarcodeInputField({
    super.key,
    required this.controller,
    this.labelText = 'Barcode',
    this.onDetected,
  });

  final TextEditingController controller;
  final String labelText;
  final ValueChanged<String>? onDetected;

  @override
  State<BarcodeInputField> createState() => _BarcodeInputFieldState();
}

class _BarcodeInputFieldState extends State<BarcodeInputField> {
  bool _isScanning = false;

  Future<void> _startScanner() async {
    setState(() {
      _isScanning = true;
    });
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        return _BarcodeScanner(
          onBarcode: (code) {
            widget.controller.text = code;
            widget.onDetected?.call(code);
            Navigator.of(context).pop();
          },
        );
      },
    );
    if (mounted) {
      setState(() {
        _isScanning = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      decoration: InputDecoration(
        labelText: widget.labelText,
        suffixIcon: IconButton(
          onPressed: _isScanning ? null : _startScanner,
          icon: const Icon(Icons.qr_code_scanner),
          tooltip: 'Scan barcode',
        ),
      ),
      onSubmitted: widget.onDetected,
    );
  }
}

class _BarcodeScanner extends StatefulWidget {
  const _BarcodeScanner({required this.onBarcode});

  final ValueChanged<String> onBarcode;

  @override
  State<_BarcodeScanner> createState() => _BarcodeScannerState();
}

class _BarcodeScannerState extends State<_BarcodeScanner> {
  final MobileScannerController _controller = MobileScannerController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Align the barcode within the frame',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          AspectRatio(
            aspectRatio: 1,
            child: MobileScanner(
              controller: _controller,
              onDetect: (capture) {
                if (capture.barcodes.isEmpty) return;
                final barcode = capture.barcodes.first.rawValue;
                if (barcode != null) {
                  widget.onBarcode(barcode);
                }
              },
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}
