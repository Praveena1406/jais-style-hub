import '../../../core/widgets/responsive_layout.dart';

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;

import '../../../core/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../models/product.dart';
import '../models/stock_movement.dart';
import '../services/product_api.dart';
import 'stock_adjust_screen.dart';
import '../widgets/product_barcode_panel.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key});

  @override
  State<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final _api = ProductApi();

  Future<Product>? _product;
  Future<List<Map<String, dynamic>>>? _movements;
  String? _id;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final id = ModalRoute.of(context)?.settings.arguments?.toString();

    if (id != null && id != _id) {
      _id = id;
      _product = _api.fetchProduct(id);
      _movements = _api.fetchMovements(productId: id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveLayout(child: Scaffold(
      appBar: AppBar(
        title: const Text('Product details'),
      ),
      body: _product == null
          ? const Center(child: Text('Select a product'))
          : FutureBuilder<Product>(
              future: _product,
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text('${snapshot.error}'),
                  );
                }

                final product = snapshot.data!;

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            ProductImageGallery(product: product),

                            const SizedBox(height: 14),

                            Text(
                              product.name,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: AppColors.burgundy,
                              ),
                            ),

                            Text(
                              'Product ID: ${product.code ?? product.id}',
                            ),

                            const Divider(height: 28),
                            ProductBarcodePanel(product: product),
                            const Divider(height: 28),

                            _line(
                              'Selling price',
                              Fmt.money(product.sellingPrice),
                            ),

                            _line(
                              'Purchase price',
                              Fmt.money(product.actualPrice),
                            ),

                            _line(
                              'Total stock',
                              '${product.stockQuantity}',
                            ),

                            _line(
                              'Low-stock threshold',
                              '${product.stockLimit}',
                            ),

                            _line(
                              'Category',
                              product.category ?? '—',
                            ),

                            _line(
                              'Colour',
                              product.color ?? '—',
                            ),

                            if (product.sizeStocks.isEmpty)
                              _line('Size', product.size ?? '—')
                            else ...[
                              const Padding(
                                padding: EdgeInsets.only(
                                  top: 10,
                                  bottom: 4,
                                ),
                                child: Text(
                                  'Stock by size',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),

                              ...product.sizeStocks.entries.map(
                                (entry) => _line(
                                  entry.key,
                                  '${entry.value}${entry.value <= product.stockLimit ? ' · LOW STOCK' : ''}',
                                ),
                              ),
                            ],

                            const SizedBox(height: 12),

                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          StockAdjustScreen(
                                        product: product,
                                      ),
                                    ),
                                  );

                                  if (!mounted) return;

                                  setState(() {
                                    _product =
                                        _api.fetchProduct(product.id);

                                    _movements =
                                        _api.fetchMovements(
                                      productId: product.id,
                                    );
                                  });
                                },
                                icon: const Icon(Icons.inventory),
                                label: const Text('Adjust stock'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'Stock movement history',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    FutureBuilder<List<Map<String, dynamic>>>(
                      future: _movements,
                      builder: (context, movementSnapshot) {
                        if (movementSnapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        if (movementSnapshot.hasError) {
                          return Text(
                            '${movementSnapshot.error}',
                          );
                        }

                        final rows =
                            movementSnapshot.data ?? [];

                        if (rows.isEmpty) {
                          return const Text(
                            'No stock movements yet',
                          );
                        }

                        return Column(
                          children: rows.map((row) {
                            final movement =
                                StockMovement.fromJson(row);

                            final stockIn =
                                movement.type == 'in';

                            return Card(
                              child: ListTile(
                                leading: Icon(
                                  stockIn
                                      ? Icons.south_west
                                      : Icons.north_east,
                                  color: stockIn
                                      ? Colors.green
                                      : Colors.deepOrange,
                                ),
                                title: Text(
                                  '${stockIn ? 'Stock in' : 'Stock out'}${movement.size == null ? '' : ' · ${movement.size}'} · ${movement.quantity}',
                                ),
                                subtitle: Text(
                                  '${movement.reason} · ${movement.createdAt.toLocal()}',
                                ),
                                trailing: Text(
                                  '${movement.previousStock} → ${movement.newStock}',
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ],
                );
              },
            ),
    ));
  }

  Widget _line(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.black54,
                ),
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
}

// RESPONSIVE PRODUCT IMAGE GALLERY

class ProductImageGallery extends StatefulWidget {
  final Product product;

  const ProductImageGallery({
    super.key,
    required this.product,
  });

  @override
  State<ProductImageGallery> createState() =>
      _ProductImageGalleryState();
}

class _ProductImageGalleryState
    extends State<ProductImageGallery> {
  int currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final images = widget.product.images.isNotEmpty
        ? widget.product.images
        : (widget.product.imageUrl != null &&
                widget.product.imageUrl!.isNotEmpty
            ? [widget.product.imageUrl!]
            : <String>[]);

    if (images.isEmpty) {
      return Container(
        height: 190,
        alignment: Alignment.center,
        child: const Icon(
          Icons.image_outlined,
          size: 60,
          color: Colors.grey,
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {

      
        
// LAPTOP / DESKTOP VIEW - HORIZONTAL GALLERY
if (constraints.maxWidth >= 700) {
  return SizedBox(
    height: 240,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: images.map((image) {
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                color: Colors.white,
                child: Image.network(
                  image,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) {
                    return const Icon(
                      Icons.broken_image_outlined,
                      size: 40,
                    );
                  },
                ),
              ),
            ),
          ),
        );
      }).toList(),
    ),
  );
}


        // MOBILE VIEW - SWIPE GALLERY
        return Column(
          children: [
            SizedBox(
              height: 220,
              child: ScrollConfiguration(
                behavior:
                    const MaterialScrollBehavior().copyWith(
                  dragDevices: {
                    PointerDeviceKind.touch,
                    PointerDeviceKind.mouse,
                  },
                ),
                child: PageView.builder(
                  itemCount: images.length,
                  onPageChanged: (index) {
                    setState(() {
                      currentIndex = index;
                    });
                  },
                  itemBuilder: (context, index) {
                    return Center(
                      child: ClipRRect(
                        borderRadius:
                            BorderRadius.circular(12),
                        child: Image.network(
                          images[index],
                          height: 220,
                          width: double.infinity,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) {
                            return const Icon(
                              Icons.broken_image_outlined,
                              size: 48,
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            if (images.length > 1) ...[
              const SizedBox(height: 12),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  images.length,
                  (index) => AnimatedContainer(
                    duration:
                        const Duration(milliseconds: 200),
                    margin:
                        const EdgeInsets.symmetric(horizontal: 4),
                    width: currentIndex == index ? 20 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: currentIndex == index
                          ? AppColors.burgundy
                          : Colors.grey.shade400,
                      borderRadius:
                          BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 6),

              Text(
                '${currentIndex + 1} / ${images.length}',
                style: const TextStyle(
                  color: Colors.black54,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
