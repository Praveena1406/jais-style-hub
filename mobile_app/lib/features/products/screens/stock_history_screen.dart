import '../../../core/widgets/responsive_layout.dart';
import 'package:flutter/material.dart';
import '../models/stock_movement.dart';
import '../services/product_api.dart';

class StockHistoryScreen extends StatefulWidget {
  const StockHistoryScreen({super.key});
  @override
  State<StockHistoryScreen> createState() => _StockHistoryScreenState();
}

class _StockHistoryScreenState extends State<StockHistoryScreen> {
  final _api = ProductApi();
  late Future<List<Map<String, dynamic>>> _future;
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _future = _api.fetchMovements();
  }

  Future<void> _load() async {
    final next = _api.fetchMovements(type: _filter == 'all' ? null : _filter);
    setState(() => _future = next);
    await next;
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveLayout(child: Scaffold(
      appBar: AppBar(title: const Text('Stock history'), actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh))]),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'all', label: Text('All')),
                ButtonSegment(value: 'in', label: Text('Stock in')),
                ButtonSegment(value: 'out', label: Text('Stock out')),
              ],
              selected: {_filter},
              onSelectionChanged: (values) {
                setState(() => _filter = values.first);
                _load();
              },
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (snapshot.hasError) return Center(child: Text('${snapshot.error}'));
                final rows = snapshot.data ?? [];
                if (rows.isEmpty) return const Center(child: Text('No stock movements yet'));
                return ListView.builder(
                  itemCount: rows.length,
                  itemBuilder: (context, index) {
                    final movement = StockMovement.fromJson(rows[index]);
                    final stockIn = movement.type == 'in';
                    return ListTile(
                      leading: Icon(stockIn ? Icons.south_west : Icons.north_east, color: stockIn ? Colors.green : Colors.deepOrange),
                      title: Text('${movement.productName}${movement.size == null ? '' : ' · ${movement.size}'}'),
                      subtitle: Text('${movement.reason} · ${movement.createdAt.toLocal()}'),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('${stockIn ? '+' : '−'}${movement.quantity}', style: TextStyle(fontWeight: FontWeight.bold, color: stockIn ? Colors.green : Colors.deepOrange)),
                          Text('${movement.previousStock} → ${movement.newStock}', style: const TextStyle(fontSize: 11)),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    ));
  }
}
