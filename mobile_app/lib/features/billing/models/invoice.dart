
import 'invoice_item.dart';

class Invoice {
  final String id;
  final String invoiceNumber;
  final String customerName;
  final String customerPhone;
  final String? customerWhatsapp;
  final String? customerDob;

  // Billing amounts
  final double subtotalAmount;
  final double discountPercentage;
  final double discountAmount;
  final double totalAmount;

  final String paymentMethod;
  final DateTime createdAt;
  final List<InvoiceItem> items;
  final String qrUrl;

  const Invoice({
    required this.id,
    required this.invoiceNumber,
    required this.customerName,
    required this.customerPhone,
    this.customerWhatsapp,
    this.customerDob,
    this.subtotalAmount = 0,
    this.discountPercentage = 0,
    this.discountAmount = 0,
    required this.totalAmount,
    required this.paymentMethod,
    required this.createdAt,
    this.items = const [],
    this.qrUrl = '',
  });

  factory Invoice.fromJson(Map<String, dynamic> j) {
    final items = ((j['items'] as List?) ?? [])
        .map((e) => InvoiceItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final itemSubtotal = items.fold<double>(
      0,
      (sum, item) => sum + item.lineTotal,
    );
    final storedSubtotal = (j['subtotalAmount'] as num?)?.toDouble();
    final discountPercentage =
        (j['discountPercentage'] as num? ?? 0).toDouble();
    final storedDiscount = (j['discountAmount'] as num?)?.toDouble() ?? 0;
    final storedTotal = (j['totalAmount'] as num? ?? 0).toDouble();

    // Prefer item rows when the persisted invoice totals are missing or stale.
    // This keeps the printed/displayed summary consistent with its line items.
    final itemTotalsAvailable = items.isNotEmpty && itemSubtotal > 0;
    final totalsMatchItems = storedSubtotal != null &&
        (storedSubtotal - itemSubtotal).abs() < 0.01 &&
        (storedSubtotal - storedDiscount - storedTotal).abs() < 0.01;
    final subtotalAmount = itemTotalsAvailable && !totalsMatchItems
        ? itemSubtotal
        : storedSubtotal ?? (j['totalAmount'] as num? ?? 0).toDouble();
    final calculatedDiscount =
        (subtotalAmount * discountPercentage).roundToDouble() / 100;
    final discountAmount = itemTotalsAvailable && !totalsMatchItems
        ? calculatedDiscount
        : storedDiscount;
    final totalAmount = itemTotalsAvailable && !totalsMatchItems
        ? subtotalAmount - discountAmount
        : storedTotal;

    return Invoice(
      id: (j['id'] ?? '').toString(),
      invoiceNumber: (j['invoiceNumber'] ?? '').toString(),
      customerName: (j['customerName'] ?? '').toString(),
      customerPhone: (j['customerPhone'] ?? '').toString(),
      customerWhatsapp: j['customerWhatsapp']?.toString(),
      customerDob: j['customerDob']?.toString(),
      subtotalAmount: subtotalAmount,
      discountPercentage: discountPercentage,
      discountAmount: discountAmount,
      totalAmount: totalAmount,
      paymentMethod: (j['paymentMethod'] ?? 'cash').toString(),
      createdAt: DateTime.tryParse((j['createdAt'] ?? '').toString()) ??
          DateTime.now(),
      items: items,
      qrUrl: (j['qrUrl'] ?? '').toString(),
    );
  }
}
