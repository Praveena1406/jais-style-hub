
import 'package:flutter/foundation.dart';

import '../../products/models/product.dart';
import '../../products/services/product_api.dart';
import '../models/invoice.dart';
import '../services/invoice_api.dart';

typedef CartEntry = ({
  String key,
  Product product,
  String? size,
  int quantity,
});

class BillingProvider extends ChangeNotifier {
  final _productApi = ProductApi();
  final _invoiceApi = InvoiceApi();

  final Map<String, CartEntry> _cart = {};

  List<Invoice> invoices = [];

  bool loading = false;
  String? error;

  // Discount percentage
  double discountPercentage = 0;

  List<CartEntry> get cart => _cart.values.toList();

  // Subtotal before discount
  
  double get total => _cart.values.fold(
        0,
        (sum, entry) {
          final sizePrice = entry.size == null
              ? null
              : entry.product.sizePrices[entry.size];

          final price = sizePrice ?? entry.product.sellingPrice;

          return sum + price * entry.quantity;
        },
      );


  double get subtotal => total;

  // Discount amount
  double get discountAmount =>
      subtotal * discountPercentage / 100;

  // Final payable amount
  double get finalTotal =>
      subtotal - discountAmount;

  // Update discount percentage
  void setDiscountPercentage(double value) {
    if (value < 0) value = 0;
    if (value > 100) value = 100;

    discountPercentage = value;

    notifyListeners();
  }

  Future<List<Product>> searchProducts(String query) =>
      _productApi.fetchProducts(search: query);

  void addProduct(
    Product product, {
    String? size,
    int quantity = 1,
  }) {
    final key = '${product.id}:${size ?? ''}';
    final old = _cart[key]?.quantity ?? 0;

    final available = size == null
        ? product.stockQuantity
        : product.sizeStocks[size] ?? 0;

    if (quantity < 1 || old + quantity > available) {
      error =
          'Only $available unit(s) available${size == null ? '' : ' in size $size'}';
      notifyListeners();
      return;
    }

    _cart[key] = (
      key: key,
      product: product,
      size: size,
      quantity: old + quantity,
    );

    error = null;
    notifyListeners();
  }

  void changeQuantity(String key, int delta) {
    final entry = _cart[key];

    if (entry == null) return;

    final next = entry.quantity + delta;

    if (next <= 0) {
      _cart.remove(key);
    } else {
      final available = entry.size == null
          ? entry.product.stockQuantity
          : entry.product.sizeStocks[entry.size] ?? 0;

      if (next <= available) {
        _cart[key] = (
          key: key,
          product: entry.product,
          size: entry.size,
          quantity: next,
        );
      } else {
        error =
            'Only $available unit(s) available${entry.size == null ? '' : ' in size ${entry.size}'}';
      }
    }

    notifyListeners();
  }

  void removeProduct(String key) {
    _cart.remove(key);
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    discountPercentage = 0;
    error = null;
    notifyListeners();
  }

  Future<Invoice> createInvoice({
    required String name,
    required String phone,
    required String dob,
    String? email,
    String? whatsapp,
    required String paymentMethod,
  }) async {
    if (_cart.isEmpty) {
      throw Exception('Add at least one product');
    }

    loading = true;
    error = null;
    notifyListeners();

    try {
      final customer = <String, dynamic>{
        'name': name.trim(),

        'phone': phone.trim().isEmpty
            ? null
            : phone.trim(),

        'whatsapp':
            whatsapp == null || whatsapp.trim().isEmpty
                ? null
                : whatsapp.trim(),

        'dob': dob.trim().isEmpty
            ? null
            : dob.trim(),

        'email': email == null || email.trim().isEmpty
            ? null
            : email.trim(),
      };

      final invoice = await _invoiceApi.createInvoice(
        customer: customer,
        items: _cart.values.map((entry) => {
          'productId': int.parse(entry.product.id),
          'size': entry.size,
          'quantity': entry.quantity,
        }).toList(),
        paymentMethod: paymentMethod,
        discountPercentage: discountPercentage,
      );

      clearCart();

      return invoice;
    } catch (exception) {
      error = exception.toString();
      rethrow;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> loadInvoices({String search = ''}) async {
    loading = true;
    error = null;
    notifyListeners();

    try {
      invoices = await _invoiceApi.fetchInvoices(
        search: search,
      );
    } catch (exception) {
      error = exception.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<List<Invoice>> fetchCustomerPurchases({
    String search = '',
    String? from,
    String? to,
  }) async {
    final all = <Invoice>[];
    var page = 1;

    while (true) {
      final batch = await _invoiceApi.fetchInvoices(
        search: search,
        from: from,
        to: to,
        limit: 100,
        page: page++,
      );

      all.addAll(batch);

      if (batch.length < 100) {
        return all;
      }
    }
  }

  Future<Invoice> loadInvoice(String id) =>
      _invoiceApi.fetchInvoice(id);

  Future<Map<String, dynamic>?> findCustomerByPhone(
    String phone,
  ) =>
      _invoiceApi.searchCustomerByPhone(phone);

  Future<List<int>> loadPdf(String id) =>
      _invoiceApi.fetchInvoicePdf(id);

  // Send invoice PDF to customer's WhatsApp through InvoiceApi
  Future<Map<String, dynamic>> sendInvoiceWhatsApp(
    String invoiceId,
  ) =>
      _invoiceApi.sendInvoiceWhatsApp(invoiceId);
}
