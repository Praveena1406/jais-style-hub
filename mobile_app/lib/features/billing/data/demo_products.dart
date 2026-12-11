import '../../products/models/product.dart';

/// Demo-only catalogue. These records are in-memory constants and are never
/// sent to the backend or written to the products database.
class DemoProducts {
  static const List<Product> all = [
    Product(id: 'DEMO-001', name: 'Chocolate Truffle Cake', code: 'CAKE001', category: 'Cakes', stockQuantity: 20, actualPrice: 450, sellingPrice: 650, stockLimit: 3),
    Product(id: 'DEMO-002', name: 'Strawberry Cream Cake', code: 'CAKE002', category: 'Cakes', stockQuantity: 15, actualPrice: 520, sellingPrice: 750, stockLimit: 3),
    Product(id: 'DEMO-003', name: 'Black Forest Cake', code: 'CAKE003', category: 'Cakes', stockQuantity: 12, actualPrice: 380, sellingPrice: 550, stockLimit: 3),
    Product(id: 'DEMO-004', name: 'Red Velvet Cake', code: 'CAKE004', category: 'Cakes', stockQuantity: 10, actualPrice: 500, sellingPrice: 720, stockLimit: 2),
    Product(id: 'DEMO-005', name: 'Butterscotch Cake', code: 'CAKE005', category: 'Cakes', stockQuantity: 18, actualPrice: 400, sellingPrice: 600, stockLimit: 3),
    Product(id: 'DEMO-006', name: 'Vanilla Cupcake', code: 'CUP001', category: 'Cupcakes', stockQuantity: 50, actualPrice: 35, sellingPrice: 60, stockLimit: 8),
  ];

  static List<Product> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return List<Product>.of(all);
    return all.where((p) => p.name.toLowerCase().contains(q) ||
      (p.code ?? '').toLowerCase().contains(q) ||
      (p.category ?? '').toLowerCase().contains(q)).toList();
  }
}
