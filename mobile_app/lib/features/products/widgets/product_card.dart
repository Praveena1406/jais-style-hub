import 'package:flutter/material.dart';
import '../models/product.dart';

/// MEMBER 1 - Products & Stock
/// TODO: card showing name, category, stock (red when low), selling price.
class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback? onTap;
  const ProductCard({super.key, required this.product, this.onTap});

  @override
  Widget build(BuildContext context) => ListTile(title: Text(product.name), onTap: onTap);
}
