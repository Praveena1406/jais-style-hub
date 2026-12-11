
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:printing/printing.dart';

import '../providers/billing_provider.dart';
import 'pdf_download_stub.dart'
    if (dart.library.html) 'pdf_download_web.dart' as web_pdf_download;

class PrintService {
  static Future<Uint8List> getInvoicePdf(
    BillingProvider provider,
    String invoiceId,
  ) async {
    final bytes = await provider.loadPdf(invoiceId);

    if (bytes.isEmpty) {
      throw Exception('Invoice PDF is empty. Please try again.');
    }

    return Uint8List.fromList(bytes);
  }

  static Future<void> printInvoice(
    BillingProvider provider,
    String invoiceId,
  ) async {
    final data = await getInvoicePdf(provider, invoiceId);

    await Printing.layoutPdf(
      name: 'Jai-Style-Hub-$invoiceId.pdf',
      onLayout: (_) async => data,
    );
  }

  static String invoicePdfFileName({
    required String customerName,
    required String invoiceNumber,
  }) {
    String safePart(String value) => value
        .trim()
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '-')
        .replaceAll(RegExp(r'\s+'), '_');

    final safeCustomer = safePart(customerName);
    final safeInvoice = safePart(invoiceNumber);

    return 'Invoice_${safeCustomer}_$safeInvoice.pdf';
  }

  static Future<bool> downloadInvoicePdf(
    BillingProvider provider,
    String invoiceId, {
    required String fileName,
  }) async {
    final data = await getInvoicePdf(provider, invoiceId);

    if (kIsWeb) {
      await web_pdf_download.downloadPdf(data, fileName);
      return true;
    }

    final savedFile = await FilePicker.platform.saveFile(
      dialogTitle: 'Download invoice PDF',
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
      bytes: data,
    );

    return savedFile != null;
  }

  // Normalize Indian mobile numbers for WhatsApp.
  static String normalizeWhatsAppNumber(String phone) {
    String digits = phone.replaceAll(RegExp(r'[^0-9]'), '');

    if (digits.length == 10) {
      digits = '91$digits';
    } else if (digits.length == 11 && digits.startsWith('0')) {
      digits = '91${digits.substring(1)}';
    }

    if (digits.length != 12 || !digits.startsWith('91')) {
      throw Exception(
        'Please enter a valid Indian WhatsApp number with country code.',
      );
    }

    return digits;
  }

}
