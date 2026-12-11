import 'dart:typed_data';
import 'dart:math' as math;

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/product.dart';

/// Vector Code 128 labels, one label per PDF page for thermal label printers.
class BarcodePrintService {
  static PdfPageFormat formatFor(List<Product> products) {
    final longest = products.fold<int>(0, (n, p) => math.max(n, p.barcode?.length ?? 0));
    // Give Code 128 enough physical width to keep narrow bars printable.
    final widthMm = math.max(80.0, longest * 4.5 + 18.0);
    // Leave enough vertical room for the bars, human-readable code and price.
    return PdfPageFormat(widthMm * PdfPageFormat.mm, 45 * PdfPageFormat.mm,
        marginAll: 3 * PdfPageFormat.mm);
  }

  static String _labelName(Product product) {
    // Built-in PDF Helvetica is Latin-only. Keep the SKU readable if a name
    // needs a non-Latin font, without changing the actual product name.
    return RegExp(r'^[ -~]+$').hasMatch(product.name)
        ? product.name
        : (product.code ?? product.id).replaceAll(RegExp(r'[^ -~]'), '?');
  }

  static Future<Uint8List> buildPdf(List<Product> products, {int copies = 1}) async {
    if (products.isEmpty || copies < 1 || copies > 100 || products.length * copies > 500) {
      throw ArgumentError('Select between 1 and 500 labels (maximum 100 copies per product).');
    }
    final doc = pw.Document();
    final format = formatFor(products);
    for (final product in products) {
      final code = product.barcode;
      if (code == null || !RegExp(r'^[ -~]{1,48}$').hasMatch(code)) {
        throw StateError('Product ${product.id} has no valid barcode. Run the database migration.');
      }
      final barcodeWidth = format.width - (2 * format.marginLeft) - 10;
      for (var i = 0; i < copies; i++) {
        doc.addPage(pw.Page(
          pageFormat: format,
          build: (_) => pw.Center(
            child: pw.Column(
              mainAxisSize: pw.MainAxisSize.min,
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text("JAI'S STYLE HUB", textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 2),
                pw.Text(
                  _labelName(product),
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontSize: 10),
                ),
                pw.SizedBox(height: 4),
                pw.SizedBox(
                  width: barcodeWidth,
                  height: 45,
                  child: pw.BarcodeWidget(
                    barcode: pw.Barcode.code128(),
                    data: code,
                    width: barcodeWidth,
                    height: 45,
                    drawText: false,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  code,
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontSize: 9),
                ),
                pw.SizedBox(height: 2),
                pw.Text('INR ${product.sellingPrice.toStringAsFixed(2)}',
                    textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 9)),
              ],
            ),
          ),
        ));
      }
    }
    return doc.save();
  }

  static Future<void> printLabels(List<Product> products, {int copies = 1}) async {
    final bytes = await buildPdf(products, copies: copies);
    await Printing.layoutPdf(
      name: 'JSH-barcode-labels.pdf',
      format: formatFor(products),
      dynamicLayout: false,
      onLayout: (_) async => bytes,
    );
  }
}
