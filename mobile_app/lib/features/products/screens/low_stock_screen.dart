import '../../../core/widgets/responsive_layout.dart';
import 'package:flutter/material.dart';
import '../models/product.dart';
import '../services/product_api.dart';
import 'product_detail_screen.dart';

class LowStockScreen extends StatefulWidget {
  const LowStockScreen({super.key});
  @override
  State<LowStockScreen> createState() => _LowStockScreenState();
}

class _LowStockScreenState extends State<LowStockScreen> {
  final _api = ProductApi();
  late Future<List<Product>> _future;

  @override
  void initState() {
    super.initState();
    _future = _api.fetchLowStock();
  }

  Future<void> _refresh() async {
    final next = _api.fetchLowStock();
    setState(() => _future = next);
    await next;
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveLayout(child: Scaffold(
      appBar: AppBar(
        title: const Text('Low stock products'),
        actions: [
          IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh))
        ],
      ),
      body: FutureBuilder<List<Product>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError)
            return Center(child: Text('${snapshot.error}'));
          final products = snapshot.data ?? [];
          if (products.isEmpty)
            return const Center(child: Text('No low-stock products'));
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: products.length,
              itemBuilder: (context, index) {
                final product = products[index];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.warning_amber_rounded,
                        color: Colors.deepOrange),
                    title: Text(product.name),
                    subtitle: Text([
                      'ID ${product.code ?? product.id}',
                      if (product.lowStockSizes.isNotEmpty)
                        product.lowStockSizes.entries
                            .map((entry) => '${entry.key}: ${entry.value}')
                            .join(' · ')
                      else
                        'Threshold ${product.stockLimit}',
                    ].join('\n')),
                    isThreeLine: product.lowStockSizes.isNotEmpty,
                    trailing: Text('${product.stockQuantity} left',
                        style: const TextStyle(
                            color: Colors.deepOrange,
                            fontWeight: FontWeight.bold)),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        settings: RouteSettings(arguments: product.id),
                        builder: (_) => const ProductDetailScreen(),
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    ));
  }
}
