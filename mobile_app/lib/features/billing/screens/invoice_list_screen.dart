import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/formatters.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/web_footer.dart';
import '../providers/billing_provider.dart';

class InvoiceListScreen extends StatefulWidget {
  const InvoiceListScreen({super.key});

  @override
  State<InvoiceListScreen> createState() => _InvoiceListScreenState();
}

class _InvoiceListScreenState extends State<InvoiceListScreen> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() =>
      context.read<BillingProvider>().loadInvoices(search: _search.text);

  bool get _desktop =>
      ResponsiveLayout.desktop(MediaQuery.sizeOf(context).width);

  Widget _statusView(Widget content) => CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Column(children: [
              Expanded(child: Center(child: content)),
              if (_desktop) const WebFooter(),
            ]),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BillingProvider>();

    return ResponsiveLayout(
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Invoices'),
          actions: [
            IconButton(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh',
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () =>
              Navigator.pushNamed(context, AppRoutes.newBill).then((_) => _load()),
          icon: const Icon(Icons.add),
          label: const Text('New Bill'),
        ),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _search,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                hintText: 'Search invoice, customer or phone',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: _load,
                  icon: const Icon(Icons.arrow_forward),
                ),
              ),
            ),
          ),
          Expanded(
            child: state.loading && state.invoices.isEmpty
                ? _statusView(const CircularProgressIndicator())
                : state.error != null && state.invoices.isEmpty
                    ? _statusView(Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(state.error!, textAlign: TextAlign.center),
                        TextButton(
                          onPressed: _load,
                          child: const Text('Retry'),
                        ),
                      ]))
                    : state.invoices.isEmpty
                        ? _statusView(
                            const Text('No invoices yet. Create your first invoice.'),
                          )
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: CustomScrollView(
                              slivers: [
                                SliverPadding(
                                  padding:
                                      const EdgeInsets.fromLTRB(12, 8, 12, 24),
                                  sliver: SliverList(
                                    delegate: SliverChildBuilderDelegate(
                                      (context, index) {
                                        final invoice = state.invoices[index];
                                        return Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 6),
                                          child: Card(
                                            child: ListTile(
                                              leading: const CircleAvatar(
                                                backgroundColor: AppColors.cream,
                                                child: Icon(
                                                  Icons.receipt_long,
                                                  color: AppColors.burgundy,
                                                ),
                                              ),
                                              title: Text(
                                                invoice.invoiceNumber,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              subtitle: Text(
                                                '${invoice.customerName} | ${invoice.customerPhone}\n${Fmt.date(invoice.createdAt)} | ${invoice.paymentMethod.toUpperCase()}',
                                              ),
                                              isThreeLine: true,
                                              trailing: Text(
                                                Fmt.money(invoice.totalAmount),
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  color: AppColors.burgundy,
                                                ),
                                              ),
                                              onTap: () => Navigator.pushNamed(
                                                context,
                                                AppRoutes.invoiceView,
                                                arguments: invoice.id,
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                      childCount: state.invoices.length,
                                    ),
                                  ),
                                ),
                                if (_desktop)
                                  const SliverFillRemaining(
                                    hasScrollBody: false,
                                    child: Align(
                                      alignment: Alignment.bottomCenter,
                                      child: WebFooter(),
                                    ),
                                  ),
                              ],
                            ),
                          ),
          ),
        ]),
      ),
    );
  }
}
