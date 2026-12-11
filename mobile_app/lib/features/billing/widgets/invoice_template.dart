
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../models/invoice.dart';

class InvoiceTemplate extends StatelessWidget {
  final Invoice invoice;

  const InvoiceTemplate({super.key, required this.invoice});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 420.0;

        final scale = (width / 420).clamp(0.60, 1.20).toDouble();

        final isSingleProduct = invoice.items.length == 1;

        final pageHeight = width * 297 / 210;
        final horizontalPadding = 26 * scale;

        // Keep logo and customer details in their original position.
        final topPadding = (isSingleProduct ? 126 : 136) * scale;
        final bottomPadding = 95 * scale;

        final contentHeight =
            pageHeight - topPadding - bottomPadding;

        final contentWidth = width - (horizontalPadding * 2);

        final tableHeaderHeight = 36 * scale;
        final firstPageHeaderHeight =
            (isSingleProduct ? 115 : 130) * scale;

        // Footer space for subtotal, discount, payment, total and QR.
        final footerHeight = invoice.qrUrl.isNotEmpty
            ? (isSingleProduct ? 175 : 230) * scale
            : (isSingleProduct ? 90 : 125) * scale;

        final itemWidth = contentWidth * 5 / 8;

        double itemHeight(dynamic item) {
          final name =
              '${item.name}${item.size == null ? '' : ' · Size ${item.size}'}\n'
              '${Fmt.money(item.unitPrice)} each';

          final painter = TextPainter(
            text: TextSpan(
              text: name,
              style: TextStyle(
                fontSize: 12 * scale,
                height: 1.2,
              ),
            ),
            textDirection: TextDirection.ltr,
          );

          painter.layout(maxWidth: itemWidth);

          return painter.height + 18 * scale;
        }

        final firstPageSpace = contentHeight -
            firstPageHeaderHeight -
            tableHeaderHeight;

        final nextPageSpace =
            contentHeight - tableHeaderHeight;

        final firstLastPageSpace =
            firstPageSpace - footerHeight;

        final nextLastPageSpace =
            nextPageSpace - footerHeight;

        // Dynamic A4 pagination.
        final pages = <List<dynamic>>[];

        var itemIndex = 0;

        while (itemIndex < invoice.items.length) {
          final isFirstPage = pages.isEmpty;

          final pageCapacity =
              isFirstPage ? firstPageSpace : nextPageSpace;

          final lastPageCapacity =
              isFirstPage ? firstLastPageSpace : nextLastPageSpace;

          var remainingHeight = 0.0;

          for (int i = itemIndex;
              i < invoice.items.length;
              i++) {
            remainingHeight += itemHeight(invoice.items[i]);
          }

          if (remainingHeight <= lastPageCapacity) {
            pages.add(invoice.items.sublist(itemIndex));
            itemIndex = invoice.items.length;
            break;
          }

          final currentPage = <dynamic>[];
          var usedHeight = 0.0;

          while (itemIndex < invoice.items.length) {
            if (itemIndex == invoice.items.length - 1) {
              break;
            }

            final item = invoice.items[itemIndex];
            final height = itemHeight(item);

            if (currentPage.isNotEmpty &&
                usedHeight + height > pageCapacity) {
              break;
            }

            currentPage.add(item);
            usedHeight += height;
            itemIndex++;
          }

          if (currentPage.isEmpty) {
            currentPage.add(invoice.items[itemIndex]);
            itemIndex++;
          }

          pages.add(currentPage);
        }

        if (pages.isEmpty) {
          pages.add([]);
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(pages.length, (index) {
            final isFirstPage = index == 0;
            final isLastPage = index == pages.length - 1;

            return Padding(
              padding: EdgeInsets.only(bottom: 16 * scale),
              child: SizedBox(
                width: width,
                height: pageHeight,
                child: Container(
                  decoration: const BoxDecoration(
                    image: DecorationImage(
                      image: AssetImage(
                        'assets/images/Jai’s Style Hub Invoice Template.png',
                      ),
                      fit: BoxFit.fill,
                    ),
                  ),
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    topPadding,
                    horizontalPadding,
                    bottomPadding,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Customer details on first page.
                      if (isFirstPage) ...[
                        Center(
                          child: ConstrainedBox(
                            constraints:
                                const BoxConstraints(maxWidth: 460),
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.stretch,
                              children: [
                                _line(
                                  'Invoice number',
                                  invoice.invoiceNumber,
                                  scale,
                                ),
                                _line(
                                  'Date',
                                  '${Fmt.date(invoice.createdAt)} '
                                  '${TimeOfDay.fromDateTime(invoice.createdAt).format(context)}',
                                  scale,
                                ),
                                _line(
                                  'Customer',
                                  invoice.customerName,
                                  scale,
                                ),
                                if (invoice.customerPhone.trim().isNotEmpty)
                                  _line(
                                    'Phone',
                                    invoice.customerPhone,
                                    scale,
                                  ),
                                if (invoice.customerDob != null &&
                                    invoice.customerDob!.isNotEmpty)
                                  _line(
                                    'Date of birth',
                                    _formatDob(invoice.customerDob!),
                                    scale,
                                  ),
                              ],
                            ),
                          ),
                        ),
                        Divider(
                          height: (isSingleProduct ? 12 : 20) * scale,
                        ),
                      ],

                      // Product table header.
                      _buildTableHeader(scale),

                      Divider(height: 16 * scale),

                      // Product rows.
                      ...pages[index].map(
                        (item) => _buildItemRow(item, scale),
                      ),

                      const Spacer(),

                      // Footer only on the final page.
                      if (isLastPage) ...[
                        Divider(
                          color: AppColors.gold,
                          height: (isSingleProduct ? 8 : 16) * scale,
                        ),

                        _buildPaymentRow(scale),

                        SizedBox(
                          height: (isSingleProduct ? 2 : 7) * scale,
                        ),

                        _buildAmountRow(
                          'Subtotal',
                          Fmt.money(invoice.subtotalAmount),
                          scale,
                        ),

                        _buildAmountRow(
                          'Discount (${invoice.discountPercentage.toStringAsFixed(2).replaceAll(RegExp(r'\.00$'), '')}%)',
                          '- ${Fmt.money(invoice.discountAmount)}',
                          scale,
                          valueColor: AppColors.burgundy,
                        ),

                        SizedBox(height: 5 * scale),

                        _buildGrandTotal(scale),

                        if (invoice.qrUrl.isNotEmpty) ...[
                          SizedBox(
                            height: (isSingleProduct ? 0 : 4) * scale,
                          ),

                          Center(
                            child: QrImageView(
                              data: invoice.qrUrl,
                              size: 80 * scale,
                            ),
                          ),

                          SizedBox(
                            height: (isSingleProduct ? 0 : 3) * scale,
                          ),

                          Text(
                            'Scan to view this invoice',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 9 * scale,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }

  String _formatDob(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return value;

    return '${date.day.toString().padLeft(2, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.year.toString().padLeft(4, '0')}';
  }

  // TABLE HEADER
  Widget _buildTableHeader(double scale) {
    return Row(
      children: [
        Expanded(
          flex: 5,
          child: Text(
            'ITEM',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12 * scale,
            ),
          ),
        ),
        Expanded(
          child: Text(
            'QTY',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12 * scale,
            ),
          ),
        ),
        Expanded(
          flex: 2,
          child: Text(
            'TOTAL',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12 * scale,
            ),
          ),
        ),
      ],
    );
  }

  // PRODUCT ROW
  Widget _buildItemRow(dynamic item, double scale) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 7 * scale),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              '${item.name}${item.size == null ? '' : ' · Size ${item.size}'}\n'
              '${Fmt.money(item.unitPrice)} each',
              style: TextStyle(
                fontSize: 12 * scale,
                height: 1.2,
              ),
            ),
          ),
          Expanded(
            child: Text(
              '${item.quantity}',
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 12 * scale),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              Fmt.money(item.lineTotal),
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 12 * scale),
            ),
          ),
        ],
      ),
    );
  }

  // PAYMENT ROW
  Widget _buildPaymentRow(double scale) {
    return Row(
      children: [
        SizedBox(
          width: 68 * scale,
          child: Text(
            'Payment',
            style: TextStyle(
              color: Colors.black54,
              fontSize: 12 * scale,
            ),
          ),
        ),
        Text(
          invoice.paymentMethod.toUpperCase(),
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 12 * scale,
          ),
        ),
      ],
    );
  }

  // SUBTOTAL / DISCOUNT ROW
  Widget _buildAmountRow(
    String label,
    String amount,
    double scale, {
    Color? valueColor,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: (invoice.items.length == 1 ? 0 : 2) * scale,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12 * scale,
                color: Colors.black54,
              ),
            ),
          ),
          Text(
            amount,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 12 * scale,
              fontWeight: FontWeight.w600,
              color: valueColor ?? Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  // FINAL PAYABLE
  Widget _buildGrandTotal(double scale) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'FINAL PAYABLE',
            style: TextStyle(
              fontSize: 17 * scale,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Text(
          Fmt.money(invoice.totalAmount),
          style: TextStyle(
            fontSize: 20 * scale,
            fontWeight: FontWeight.bold,
            color: AppColors.burgundy,
          ),
        ),
      ],
    );
  }

  // CUSTOMER DETAILS
  Widget _line(String label, String value, double scale) {
    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: (invoice.items.length == 1 ? 1 : 3) * scale,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final labelWidth = (constraints.maxWidth * 0.36)
              .clamp(80 * scale, 132 * scale)
              .toDouble();

          return Row(
            children: [
              SizedBox(
                width: labelWidth,
                child: Text(
                  label,
                  style: TextStyle(
                    color: Colors.black54,
                    fontSize: 12 * scale,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  value,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12 * scale,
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
