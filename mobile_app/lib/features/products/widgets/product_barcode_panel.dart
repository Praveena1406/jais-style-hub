import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/barcode_print_service.dart';

class ProductBarcodePanel extends StatefulWidget {
  final Product product;
  const ProductBarcodePanel({super.key, required this.product});

  @override
  State<ProductBarcodePanel> createState() => _ProductBarcodePanelState();
}

class _ProductBarcodePanelState extends State<ProductBarcodePanel> {
  int _copies = 1;
  bool _printing = false;

  Future<void> _print() async {
    setState(() => _printing = true);
    try {
      await BarcodePrintService.printLabels([widget.product], copies: _copies);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$error')));
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.product.barcode;
    if (code == null || code.isEmpty) {
      return const Text('Barcode not available. Update the backend and run the barcode database migration.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Product barcode', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Center(
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.all(12),
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(children: [
              BarcodeWidget(barcode: Barcode.code128(), data: code, height: 70, drawText: false),
              const SizedBox(height: 6),
              SelectableText(code, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black)),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Label copies'),
            IconButton(onPressed: _copies > 1 && !_printing ? () => setState(() => _copies--) : null, icon: const Icon(Icons.remove_circle_outline)),
            Text('$_copies'),
            IconButton(onPressed: _copies < 100 && !_printing ? () => setState(() => _copies++) : null, icon: const Icon(Icons.add_circle_outline)),
            FilledButton.icon(onPressed: _printing ? null : _print, icon: const Icon(Icons.print_outlined), label: Text(_printing ? 'Preparing...' : 'Print barcode')),
          ],
        ),
      ],
    );
  }
}
