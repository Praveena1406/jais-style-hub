
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers/billing_provider.dart';
import '../services/print_service.dart';
import '../widgets/invoice_template.dart';
import '../models/invoice.dart';

class InvoiceViewScreen extends StatefulWidget {
  const InvoiceViewScreen({super.key});

  @override
  State<InvoiceViewScreen> createState() =>
      _InvoiceViewScreenState();
}

class _InvoiceViewScreenState extends State<InvoiceViewScreen> {
  Future<Invoice>? _future;
  String? _id;

  bool _printing = false;
  bool _sharing = false;
  bool _downloading = false;

  // Jai's Style Hub Color Palette
  static const Color burgundy = Color(0xFF7A2838);
  static const Color gold = Color(0xFFC49A45);
  static const Color charcoal = Color(0xFF332927);
  static const Color cream = Color(0xFFF5EFE6);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final id =
        ModalRoute.of(context)?.settings.arguments?.toString();

    if (id != null && id != _id) {
      _id = id;
      _future =
          context.read<BillingProvider>().loadInvoice(id);
    }
  }

  // Print / Save Invoice PDF
  Future<void> _print(Invoice invoice) async {
    setState(() => _printing = true);

    try {
      await PrintService.printInvoice(
        context.read<BillingProvider>(),
        invoice.id,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Print failed: $e'),
          backgroundColor: burgundy,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _printing = false);
      }
    }
  }

  // Open the customer's WhatsApp chat with a prefilled invoice message.
  Future<void> _shareViaWhatsApp(Invoice invoice) async {
    final savedWhatsApp = invoice.customerWhatsapp?.trim() ?? '';
    final rawPhone = savedWhatsApp.isNotEmpty
        ? savedWhatsApp
        : invoice.customerPhone.trim();

    if (rawPhone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Customer WhatsApp number is missing.'),
          backgroundColor: burgundy,
        ),
      );
      return;
    }

    final whatsappNumber =
        PrintService.normalizeWhatsAppNumber(rawPhone);

    setState(() => _sharing = true);

    try {
      final message =
          'Hi ${invoice.customerName}, please check your invoice '
          '${invoice.invoiceNumber} from Jai\'s Style Hub. '
          'Thank you for shopping with us!';
      final whatsappUrl = Uri.https(
        'wa.me',
        '/$whatsappNumber',
        {'text': message},
      );
      final opened = await launchUrl(
        whatsappUrl,
        mode: LaunchMode.externalApplication,
      );

      if (!opened) {
        throw Exception('Unable to open WhatsApp.');
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'WhatsApp opened with the message. Attach the downloaded PDF before sending.',
          ),
          backgroundColor: burgundy,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('WhatsApp sharing failed: $e'),
          backgroundColor: burgundy,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _sharing = false);
      }
    }
  }

  Future<void> _downloadPdf(Invoice invoice) async {
    setState(() => _downloading = true);

    final fileName = PrintService.invoicePdfFileName(
      customerName: invoice.customerName,
      invoiceNumber: invoice.invoiceNumber,
    );

    try {
      final saved = await PrintService.downloadInvoicePdf(
        context.read<BillingProvider>(),
        invoice.id,
        fileName: fileName,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saved ? 'Invoice downloaded as $fileName.' : 'Download cancelled.',
          ),
          backgroundColor: burgundy,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Invoice download failed: $e'),
          backgroundColor: burgundy,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _downloading = false);
      }
    }
  }

  ButtonStyle _buttonStyle({
    required Color background,
    required Color foreground,
  }) {
    return FilledButton.styleFrom(
      backgroundColor: background,
      foregroundColor: foreground,
      side: const BorderSide(
        color: gold,
        width: 1.2,
      ),
      padding: const EdgeInsets.symmetric(
        vertical: 15,
        horizontal: 18,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      textStyle: const TextStyle(
        fontWeight: FontWeight.w600,
        fontSize: 14,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: const Text(
          'Invoice',
          style: TextStyle(
            color: cream,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: burgundy,
        foregroundColor: cream,
      ),
      body: _future == null
          ? const Center(
              child: Text(
                'Invoice not selected',
                style: TextStyle(color: charcoal),
              ),
            )
          : FutureBuilder<Invoice>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: burgundy,
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      snapshot.error.toString(),
                      style: const TextStyle(
                        color: charcoal,
                      ),
                    ),
                  );
                }

                final invoice = snapshot.data!;

                return ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: 560,
                        ),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.stretch,
                          children: [
                            // Invoice Preview
                            Card(
                              color: cream,
                              clipBehavior: Clip.antiAlias,
                              elevation: 3,
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(12),
                                side: const BorderSide(
                                  color: gold,
                                  width: 0.8,
                                ),
                              ),
                              child: InvoiceTemplate(
                                invoice: invoice,
                              ),
                            ),

                            const SizedBox(height: 20),

                            // PRINT / SAVE PDF
                            FilledButton.icon(
                              onPressed:
                                  _printing || _sharing || _downloading
                                      ? null
                                      : () => _print(invoice),
                              icon: _printing
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child:
                                          CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: cream,
                                      ),
                                    )
                                  : const Icon(Icons.print),
                              label: Text(
                                _printing
                                    ? 'Preparing PDF...'
                                    : 'Print / Save PDF',
                              ),
                              style: _buttonStyle(
                                background: burgundy,
                                foreground: cream,
                              ),
                            ),

                            const SizedBox(height: 12),

                            // DOWNLOAD A NAMED INVOICE PDF
                            FilledButton.icon(
                              onPressed:
                                  _downloading || _printing || _sharing
                                      ? null
                                      : () => _downloadPdf(invoice),
                              icon: _downloading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: cream,
                                      ),
                                    )
                                  : const Icon(Icons.download),
                              label: Text(
                                _downloading
                                    ? 'Preparing download...'
                                    : 'Download Invoice PDF',
                              ),
                              style: _buttonStyle(
                                background: burgundy,
                                foreground: cream,
                              ),
                            ),

                            const SizedBox(height: 12),

                            // OPEN THE CUSTOMER'S WHATSAPP CHAT WITH A MESSAGE
                            FilledButton.icon(
                              onPressed:
                                  _sharing || _printing || _downloading
                                      ? null
                                      : () => _shareViaWhatsApp(invoice),
                              icon: _sharing
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child:
                                          CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: gold,
                                      ),
                                    )
                                  : const Icon(Icons.share),
                              label: Text(
                                _sharing
                                    ? 'Opening WhatsApp...'
                                    : 'Share via WhatsApp',
                              ),
                              style: _buttonStyle(
                                background: gold,
                                foreground: charcoal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}
