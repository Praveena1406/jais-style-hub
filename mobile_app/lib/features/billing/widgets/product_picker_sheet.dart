import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../products/models/product.dart';
import '../providers/billing_provider.dart';
import '../../../core/formatters.dart';
import '../../../core/theme/app_colors.dart';

typedef ProductSelection = ({Product product, String? size});

class ProductPickerSheet extends StatefulWidget {
  const ProductPickerSheet({super.key});
  @override
  State<ProductPickerSheet> createState() => _ProductPickerSheetState();
}

class _ProductPickerSheetState extends State<ProductPickerSheet> {
  final _search = TextEditingController();
  Timer? _debounce;
  List<Product> _products = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final products = await context.read<BillingProvider>().searchProducts(_search.text);
      if (mounted) setState(() => _products = products);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _select(Product product) async {
    String? size;
    if (product.sizeStocks.isNotEmpty) {
      size = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Choose size · ${product.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: product.sizeStocks.entries.map((entry) => ListTile(
              title: Text(entry.key),
              trailing: Text('${entry.value} in stock'),
              enabled: entry.value > 0,
              onTap: entry.value > 0 ? () => Navigator.pop(context, entry.key) : null,
            )).toList(),
          ),
        ),
      );
      if (size == null || !mounted) return;
    }
    if (mounted) Navigator.pop<ProductSelection>(context, (product: product, size: size));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .86,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 8, 12),
              child: Row(children: [
                const Expanded(child: Text('Choose a product', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold))),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _search,
                autofocus: true,
                onChanged: (_) {
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 300), _load);
                },
                decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search by product ID or name'),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(child: Text(_error!))
                      : _products.isEmpty
                          ? const Center(child: Text('No matching products'))
                          : ListView.separated(
                              padding: const EdgeInsets.all(12),
                              itemCount: _products.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 6),
                              itemBuilder: (context, index) {
                                final product = _products[index];
                                return Card(
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: AppColors.cream,
                                      backgroundImage: product.imageUrl == null ? null : NetworkImage(product.imageUrl!),
                                      child: product.imageUrl == null ? const Icon(Icons.checkroom, color: AppColors.burgundy) : null,
                                    ),
                                    title: Text(product.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                                    subtitle: Text('ID ${product.code ?? product.id}  •  Total ${product.stockQuantity}'),
                                    trailing: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(Fmt.money(product.sellingPrice), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.burgundy)),
                                        Text(product.sizeStocks.isEmpty ? (product.isLowStock ? 'Low stock' : 'In stock') : 'Choose size',
                                            style: TextStyle(fontSize: 11, color: product.isLowStock ? Colors.deepOrange : Colors.green)),
                                      ],
                                    ),
                                    onTap: product.stockQuantity == 0 ? null : () => _select(product),
                                  ),
                                );
                              },
                            ),
            ),
          ]),
        ),
      );
}
