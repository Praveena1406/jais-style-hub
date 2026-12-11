import '../../core/widgets/responsive_layout.dart';
import '../../core/widgets/web_footer.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../core/formatters.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../billing/models/invoice.dart';
import '../billing/providers/billing_provider.dart';
import '../products/services/product_api.dart';

class CustomerPurchasesScreen extends StatefulWidget {
  const CustomerPurchasesScreen({super.key});

  @override
  State<CustomerPurchasesScreen> createState() =>
      _CustomerPurchasesScreenState();
}

class _CustomerPurchasesScreenState
    extends State<CustomerPurchasesScreen> {
  final _search = TextEditingController();
  final _minPrice = TextEditingController();
  final _maxPrice = TextEditingController();

  DateTimeRange? _range;
  String? _category;
  double? _minimum;
  double? _maximum;

  List<Invoice> _invoices = [];
  List<String> _productCategories = [];

  final _productApi = ProductApi();

  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _search.dispose();
    _minPrice.dispose();
    _maxPrice.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final range = _range;

      final result =
          await context.read<BillingProvider>().fetchCustomerPurchases(
        from: range == null ? null : _dateKey(range.start),
        to: range == null ? null : _dateKey(range.end),
      );

      List<String> productCategories = _productCategories;

      try {
        final products = await _productApi.fetchProducts();

        productCategories = products
            .map((product) => product.category?.trim() ?? '')
            .where((category) => category.isNotEmpty)
            .toSet()
            .toList();
      } catch (_) {
        // Keep categories from purchases if product list is unavailable.
      }

      if (mounted) {
        setState(() {
          _invoices = result;
          _productCategories = productCategories;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  List<String> get _categories {
    final categories = <String>[];

    void addCategory(String? value) {
      final category = value?.trim() ?? '';

      if (category.isEmpty ||
          categories.any((existing) =>
              existing.toLowerCase() == category.toLowerCase())) {
        return;
      }

      categories.add(category);
    }

    for (final category in _productCategories) {
      addCategory(category);
    }

    for (final invoice in _invoices) {
      for (final item in invoice.items) {
        addCategory(item.category);
      }
    }

    addCategory(_category);

    categories.sort(
      (a, b) => a.toLowerCase().compareTo(b.toLowerCase()),
    );

    return categories;
  }

  Future<void> _openFilters() async {
    var draftRange = _range;
    var draftCategory = _category;

    _minPrice.text = _minimum?.toStringAsFixed(0) ?? '';
    _maxPrice.text = _maximum?.toStringAsFixed(0) ?? '';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              8,
              20,
              20 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Filter customers',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 16),

                  DropdownButtonFormField<String?>(
                    value: draftCategory,
                    decoration: const InputDecoration(
                      labelText: 'Product category',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('All categories'),
                      ),
                      ..._categories.map(
                        (category) => DropdownMenuItem<String?>(
                          value: category,
                          child: Text(category),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setSheetState(() => draftCategory = value);
                    },
                  ),

                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _minPrice,
                          keyboardType:
                              const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Minimum bill (₹)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: TextField(
                          controller: _maxPrice,
                          keyboardType:
                              const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Maximum bill (₹)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  OutlinedButton.icon(
                    onPressed: () async {
                      final now = DateTime.now();

                      final picked = await showDateRangePicker(
                        context: sheetContext,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(now.year + 1),
                        initialDateRange: draftRange,
                        helpText: 'Filter by purchase date',
                      );

                      if (picked != null) {
                        setSheetState(() => draftRange = picked);
                      }
                    },
                    icon: const Icon(Icons.date_range),
                    label: Text(
                      draftRange == null
                          ? 'Any purchase date'
                          : '${Fmt.date(draftRange!.start)} – '
                              '${Fmt.date(draftRange!.end)}',
                    ),
                  ),

                  const SizedBox(height: 18),

                  Row(
                    children: [
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _range = null;
                            _category = null;
                            _minimum = null;
                            _maximum = null;

                            _minPrice.clear();
                            _maxPrice.clear();
                          });

                          Navigator.pop(sheetContext);
                          _load();
                        },
                        child: const Text('Clear filters'),
                      ),

                      const Spacer(),

                      FilledButton(
                        onPressed: () {
                          final minimum =
                              double.tryParse(_minPrice.text.trim());

                          final maximum =
                              double.tryParse(_maxPrice.text.trim());

                          if ((_minPrice.text.trim().isNotEmpty &&
                                  minimum == null) ||
                              (_maxPrice.text.trim().isNotEmpty &&
                                  maximum == null) ||
                              (minimum != null &&
                                  maximum != null &&
                                  minimum > maximum)) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Enter a valid bill amount range',
                                ),
                              ),
                            );
                            return;
                          }

                          setState(() {
                            _range = draftRange;
                            _category = draftCategory;
                            _minimum = minimum;
                            _maximum = maximum;
                          });

                          Navigator.pop(sheetContext);
                          _load();
                        },
                        child: const Text('Apply filters'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Normalize phone numbers for customer grouping.
  String _phoneKey(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');

    return digits.length > 10
        ? digits.substring(digits.length - 10)
        : digits;
  }

  List<_CustomerPurchases> get _customers {
    final byPhone = <String, List<Invoice>>{};

    for (final invoice in _invoices.where((invoice) {
      if (_category != null &&
          !invoice.items.any(
            (item) =>
                item.category?.trim().toLowerCase() ==
                _category!.toLowerCase(),
          )) {
        return false;
      }

      if (_minimum != null &&
          invoice.totalAmount < _minimum!) {
        return false;
      }

      if (_maximum != null &&
          invoice.totalAmount > _maximum!) {
        return false;
      }

      return true;
    })) {
      final key = _phoneKey(invoice.customerPhone);

      byPhone.putIfAbsent(
        key.isEmpty ? 'invoice:${invoice.id}' : key,
        () => [],
      ).add(invoice);
    }

    final query = _search.text.trim().toLowerCase();

    final customers = byPhone.values
        .map(_CustomerPurchases.new)
        .where((customer) {
      if (query.isEmpty) return true;

      return customer.invoices.any(
        (invoice) =>
            invoice.customerName.toLowerCase().contains(query) ||
            invoice.customerPhone.toLowerCase().contains(query) ||
            invoice.invoiceNumber.toLowerCase().contains(query),
      );
    }).toList();

    customers.sort(
      (a, b) => b.latest.createdAt.compareTo(a.latest.createdAt),
    );

    return customers;
  }

  @override
  Widget build(BuildContext context) => ResponsiveLayout(child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Customers'),
          actions: [
            IconButton(
              tooltip: 'Refresh',
              onPressed: _load,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),

        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search name, phone or invoice',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _search.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close),
                        ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _openFilters,
                      icon: const Icon(Icons.filter_alt_outlined),
                      label: Text(
                        _range == null &&
                                _category == null &&
                                _minimum == null &&
                                _maximum == null
                            ? 'Filter'
                            : 'Filter · ${[
                                _category,
                                if (_minimum != null ||
                                    _maximum != null)
                                  'Price',
                                if (_range != null) 'Date',
                              ].whereType<String>().join(', ')}',
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: _loading
                  ? _emptyWithFooter(const CircularProgressIndicator())
                  : _error != null
                      ? _emptyWithFooter(Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                              ),
                              TextButton(
                                onPressed: _load,
                                child: const Text('Retry'),
                              ),
                            ],
                          ))
                      : _customers.isEmpty
                          ? _emptyWithFooter(const Text('No customer purchases found.'))
                          : RefreshIndicator(
                              onRefresh: _load,
                              child: CustomScrollView(slivers: [
                                SliverPadding(
                                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                                  sliver: SliverList(
                                    delegate: SliverChildBuilderDelegate((context, index) {
                                  final customer = _customers[index];
                                  final latest = customer.latest;

                                  final showDate = index == 0 ||
                                      !_sameDay(
                                        latest.createdAt,
                                        _customers[index - 1]
                                            .latest.createdAt,
                                      );

                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (showDate)
                                        Padding(
                                          padding:
                                              const EdgeInsets.fromLTRB(
                                            4,
                                            14,
                                            4,
                                            6,
                                          ),
                                          child: Text(
                                            Fmt.date(latest.createdAt),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.burgundy,
                                            ),
                                          ),
                                        ),

                                      Card(
                                        child: ListTile(
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 6,
                                          ),
                                          leading: const CircleAvatar(
                                            backgroundColor:
                                                AppColors.cream,
                                            child: Icon(
                                              Icons.person_outline,
                                              color: AppColors.burgundy,
                                            ),
                                          ),
                                          title: Text(
                                            latest.customerName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          subtitle: Text(
                                            '${latest.customerPhone}\n'
                                            'Latest purchase: '
                                            '${Fmt.date(latest.createdAt)} · '
                                            '${customer.invoices.length} '
                                            'purchase${customer.invoices.length == 1 ? '' : 's'}',
                                          ),
                                          isThreeLine: true,
                                          trailing: const Icon(
                                            Icons.chevron_right,
                                          ),
                                          onTap: () => Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  _CustomerPurchaseHistoryScreen(
                                                customer: customer,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                    }, childCount: _customers.length),
                                  ),
                                ),
                                if (ResponsiveLayout.desktop(MediaQuery.sizeOf(context).width))
                                  const SliverFillRemaining(
                                    hasScrollBody: false,
                                    child: Align(
                                      alignment: Alignment.bottomCenter,
                                      child: WebFooter(),
                                    ),
                                  ),
                              ]),
                            ),
            ),
          ],
        ),
      ));

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year &&
      a.month == b.month &&
      a.day == b.day;

  Widget _emptyWithFooter(Widget content) => CustomScrollView(slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Column(children: [
            Expanded(child: Center(child: content)),
            if (ResponsiveLayout.desktop(MediaQuery.sizeOf(context).width))
              const WebFooter(),
          ]),
        ),
      ]);
}

class _CustomerPurchases {
  final List<Invoice> invoices;

  _CustomerPurchases(List<Invoice> source)
      : invoices = (List<Invoice>.from(source)
          ..sort(
            (a, b) => b.createdAt.compareTo(a.createdAt),
          ));

  Invoice get latest => invoices.first;
}

class _CustomerPurchaseHistoryScreen extends StatelessWidget {
  final _CustomerPurchases customer;

  const _CustomerPurchaseHistoryScreen({
    required this.customer,
  });

  @override
  Widget build(BuildContext context) {
    final latest = customer.latest;

    return ResponsiveLayout(child: Scaffold(
      appBar: AppBar(
        title: const Text('Customer purchase history'),
      ),

      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    latest.customerName,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 12),

                  _detail('Phone', latest.customerPhone),

                  _detail(
                    'Birthday',
                    latest.customerDob?.isNotEmpty == true
                        ? latest.customerDob!
                        : 'Not provided',
                  ),

                  _detail(
                    'Latest purchase',
                    Fmt.date(latest.createdAt),
                  ),

                  _detail(
                    'Total purchases',
                    '${customer.invoices.length}',
                  ),
                ],
              ),
            ),
          ),

          const Padding(
            padding: EdgeInsets.fromLTRB(4, 18, 4, 8),
            child: Text(
              'Purchase history',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          ...customer.invoices.map(
            (invoice) => Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _detail(
                      'Invoice number',
                      invoice.invoiceNumber,
                    ),

                    _detail(
                      'Date',
                      _dateTime(invoice.createdAt),
                    ),

                    _detail(
                      'Customer',
                      invoice.customerName,
                    ),

                    _detail(
                      'Phone',
                      invoice.customerPhone,
                    ),

                    if (invoice.customerDob?.isNotEmpty == true)
                      _detail(
                        'Date of birth',
                        invoice.customerDob!,
                      ),

                    const Divider(height: 22),

                    const Text(
                      'ITEMS',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.burgundy,
                      ),
                    ),

                    const SizedBox(height: 6),

                    if (invoice.items.isEmpty)
                      const Text('Product details unavailable')
                    else
                      ...invoice.items.map(
  (item) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Product name
        Expanded(
          child: Text(
            '${item.name}${item.size == null ? '' : ' · Size ${item.size}'}',
            maxLines: 2,
          ),
        ),

        const SizedBox(width: 12),

        // Quantity - fixed column
        SizedBox(
          width: 55,
          child: Text(
            '× ${item.quantity}',
            textAlign: TextAlign.right,
            maxLines: 1,
          ),
        ),

        const SizedBox(width: 12),

        // Amount - wider fixed column
        SizedBox(
          width: 115,
          child: Text(
            Fmt.money(item.lineTotal),
            textAlign: TextAlign.right,
            maxLines: 1,
            softWrap: false,
          ),
        ),
      ],
    ),
  ),
),

                    const Divider(height: 22),

                    // PAYMENT - EXISTING ALIGNMENT
                    Row(
                      children: [
                        const SizedBox(
                          width: 68,
                          child: Text(
                            'Payment',
                            style: TextStyle(
                              color: Colors.black54,
                            ),
                          ),
                        ),

                        Text(
                          invoice.paymentMethod.toUpperCase(),
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),

                    // BILL AMOUNT - EXISTING ALIGNMENT
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'BILL AMOUNT',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        Text(
                          Fmt.money(invoice.totalAmount),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.burgundy,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => Navigator.pushNamed(
                          context,
                          AppRoutes.invoiceView,
                          arguments: invoice.id,
                        ),
                        icon: const Icon(Icons.open_in_new),
                        label: const Text('Open this invoice'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ));
  }

  static Widget _detail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.black54,
              ),
            ),
          ),

          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _dateTime(DateTime date) =>
      DateFormat('dd MMM yyyy h:mm a').format(date);
}
