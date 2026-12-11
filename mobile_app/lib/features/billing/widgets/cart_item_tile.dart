
import 'package:flutter/material.dart';
import '../../../core/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../products/models/product.dart';

class CartItemTile extends StatelessWidget {
  final Product product;
  final String? size;
  final int quantity;
  final ValueChanged<int> onQuantityChange;
  final VoidCallback onRemove;

  const CartItemTile({
    super.key,
    required this.product,
    this.size,
    required this.quantity,
    required this.onQuantityChange,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    // Selected size price; if empty, use default product selling price
    final sizePrice = size == null
        ? null
        : product.sizePrices[size];

    final unitPrice = sizePrice ?? product.sellingPrice;
    final itemTotal = unitPrice * quantity;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    size == null
                        ? product.name
                        : '${product.name} · Size $size',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: onRemove,
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.danger,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Text('${Fmt.money(unitPrice)} × $quantity'),
                const Spacer(),
                IconButton(
                  onPressed: () => onQuantityChange(-1),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text(
                  '$quantity',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  onPressed: () => onQuantityChange(1),
                  icon: const Icon(Icons.add_circle_outline),
                ),
                const SizedBox(width: 8),
                Text(
                  Fmt.money(itemTotal),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.burgundy,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
