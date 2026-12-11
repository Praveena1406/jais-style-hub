class InvoiceItem {
  final int? id;
  final String productId;
  final String name;
  final String? size;
  final String? category;
  final int quantity;
  final double unitPrice;
  final double costPrice;
  final double lineTotal;

  const InvoiceItem({
    this.id,
    required this.productId,
    required this.name,
    this.size,
    this.category,
    required this.quantity,
    required this.unitPrice,
    this.costPrice = 0,
    required this.lineTotal,
  });

  factory InvoiceItem.fromJson(Map<String, dynamic> j) => InvoiceItem(
    id: (j['id'] as num?)?.toInt(),
    productId: (j['productId'] ?? '').toString(),
    name: (j['name'] ?? '').toString(),
    size: j['size']?.toString(),
    category: j['category']?.toString(),
    quantity: (j['quantity'] as num?)?.toInt() ?? 0,
    unitPrice: (j['unitPrice'] as num?)?.toDouble() ?? 0,
    costPrice: (j['costPrice'] as num? ?? 0).toDouble(),
    lineTotal: (j['lineTotal'] as num?)?.toDouble() ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'productId': int.tryParse(productId) ?? productId,
    'size': size,
    'quantity': quantity,
  };
}
