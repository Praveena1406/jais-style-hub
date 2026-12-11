import '../../../core/widgets/responsive_layout.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/product.dart';
import '../providers/product_provider.dart';

class StockAdjustScreen extends StatefulWidget {
  final Product? product;
  const StockAdjustScreen({super.key, this.product});

  @override
  State<StockAdjustScreen> createState() => _StockAdjustScreenState();
}

class _StockAdjustScreenState extends State<StockAdjustScreen> {
  final _quantity = TextEditingController();
  final _note = TextEditingController();
  bool _stockIn = true, _saving = false;
  String? _size;

  @override
  void dispose() {
    _quantity.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product ??
        ModalRoute.of(context)?.settings.arguments as Product?;
    if (product == null)
      return const Scaffold(body: Center(child: Text('Product not selected')));
    _size ??= product.sizeStocks.keys.firstOrNull;
    final selectedStock =
        _size == null ? product.stockQuantity : product.sizeStocks[_size] ?? 0;
    return ResponsiveLayout(child: Scaffold(
      appBar: AppBar(title: const Text('Adjust stock')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
              child: ListTile(
            title: Text(product.name,
                style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('Total stock: ${product.stockQuantity}'),
          )),
          if (product.sizeStocks.isNotEmpty) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _size,
              decoration: const InputDecoration(labelText: 'Size'),
              items: product.sizeStocks.keys
                  .map((size) => DropdownMenuItem(
                        value: size,
                        child: Text(
                            '$size · ${product.sizeStocks[size]} available'),
                      ))
                  .toList(),
              onChanged: (size) => setState(() => _size = size),
            ),
          ],
          const SizedBox(height: 18),
          Text('Selected stock: $selectedStock',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                  value: true, label: Text('Stock in'), icon: Icon(Icons.add)),
              ButtonSegment(
                  value: false,
                  label: Text('Stock out'),
                  icon: Icon(Icons.remove)),
            ],
            selected: {_stockIn},
            onSelectionChanged: (values) =>
                setState(() => _stockIn = values.first),
          ),
          const SizedBox(height: 16),
          TextField(
              controller: _quantity,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                  labelText: 'Quantity', prefixIcon: Icon(Icons.numbers))),
          const SizedBox(height: 12),
          TextField(
              controller: _note,
              maxLines: 3,
              decoration: const InputDecoration(
                  labelText: 'Note (optional)', prefixIcon: Icon(Icons.notes))),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving
                ? null
                : () async {
                    final quantity = int.tryParse(_quantity.text);
                    if (quantity == null || quantity <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('Enter a positive quantity')));
                      return;
                    }
                    setState(() => _saving = true);
                    try {
                      await context.read<ProductProvider>().adjust(
                            product.id,
                            quantity,
                            stockIn: _stockIn,
                            note: _note.text,
                            size: _size,
                          );
                      if (mounted) Navigator.pop(context);
                    } catch (error) {
                      if (mounted)
                        ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(error.toString())));
                    } finally {
                      if (mounted) setState(() => _saving = false);
                    }
                  },
            child: Text(_saving ? 'Saving...' : 'Save stock adjustment'),
          ),
        ],
      ),
    ));
  }
}
