import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:jais_style_hub/features/products/models/product.dart';
import 'package:jais_style_hub/features/products/services/barcode_print_service.dart';
import 'package:jais_style_hub/features/billing/providers/billing_provider.dart';

void main() {
  final product = Product.fromJson({
    'id': 1, 'name': 'Cotton shirt', 'code': 'SKU-1',
    'barcode': 'JSH0000000001', 'stockQuantity': 2,
    'actualPrice': 100, 'sellingPrice': 200,
    'sizeStocks': {'M': 2},
  });
  test('barcode is separate from SKU and survives JSON serialization', () {
    expect(product.code, 'SKU-1');
    expect(product.barcode, 'JSH0000000001');
    expect(product.toJson()['barcode'], product.barcode);
  });
  test('label service builds a printable PDF', () async {
    final data = await BarcodePrintService.buildPdf([product], copies: 2);
    expect(ascii.decode(data.take(4).toList()), '%PDF');
  });
  test('scanning the same product and size increments quantity only within stock', () {
    final billing = BillingProvider();
    billing.addProduct(product, size: 'M');
    billing.addProduct(product, size: 'M');
    billing.addProduct(product, size: 'M');
    expect(billing.cart.single.quantity, 2);
    expect(billing.error, isNotNull);
    billing.dispose();
  });
}
