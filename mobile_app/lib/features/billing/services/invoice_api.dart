
import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../models/invoice.dart';

class InvoiceApi {
  final _api = ApiClient.instance;

  Future<Invoice> createInvoice({
    required Map<String, dynamic> customer,
    required List<Map<String, dynamic>> items,
    required String paymentMethod,
    double discountPercentage = 0,
  }) async {
    final data = await _api.post('/invoices', body: {
      'customer': customer,
      'items': items,
      'paymentMethod': paymentMethod,
      'discountPercentage': discountPercentage,
    });

    return Invoice.fromJson(
      Map<String, dynamic>.from(data as Map),
    );
  }

  Future<List<Invoice>> fetchInvoices({
    String search = '',
    int page = 1,
    String? from,
    String? to,
    int limit = 50,
  }) async {
    final data = await _api.get('/invoices', query: {
      if (search.trim().isNotEmpty) 'search': search.trim(),
      'page': page,
      'limit': limit,
      if (from != null) 'from': from,
      if (to != null) 'to': to,
    });

    final list =
        data is Map ? (data['items'] as List? ?? []) : data as List;

    return list
        .map((e) => Invoice.fromJson(
              Map<String, dynamic>.from(e),
            ))
        .toList();
  }

  Future<Invoice> fetchInvoice(String id) async {
    final data = await _api.get('/invoices/$id');

    return Invoice.fromJson(
      Map<String, dynamic>.from(data as Map),
    );
  }

  Future<Map<String, dynamic>?> searchCustomerByPhone(
    String phone,
  ) async {
    final data = await _api.get(
      '/customers/search',
      query: {'phone': phone},
    );

    return data == null
        ? null
        : Map<String, dynamic>.from(data as Map);
  }

  Future<List<int>> fetchInvoicePdf(String id) async {
    final response = await _api.dio.get<List<int>>(
      '/invoices/$id/pdf',
      options: Options(
        responseType: ResponseType.bytes,
      ),
    );

    return response.data ?? <int>[];
  }

  // Send invoice PDF to customer's WhatsApp through backend
  Future<Map<String, dynamic>> sendInvoiceWhatsApp(
    String invoiceId,
  ) async {
    final data = await _api.post(
      '/invoices/$invoiceId/send-whatsapp',
      body: {},
    );

    return Map<String, dynamic>.from(data as Map);
  }
}
