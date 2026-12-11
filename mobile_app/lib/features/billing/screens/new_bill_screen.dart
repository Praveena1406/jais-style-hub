import '../../../core/widgets/responsive_layout.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../providers/billing_provider.dart';
import '../widgets/product_picker_sheet.dart';
import '../widgets/cart_item_tile.dart';
import '../../products/screens/barcode_scan_screen.dart';
import '../../products/services/product_api.dart';

class NewBillScreen extends StatefulWidget {
  const NewBillScreen({super.key});

  @override
  State<NewBillScreen> createState() => _NewBillScreenState();
}

class _NewBillScreenState extends State<NewBillScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _whatsapp = TextEditingController();
  final _email = TextEditingController();
  final _discount = TextEditingController(text: '0');

  DateTime? _dob;
  String _payment = 'cash';
  bool _customerLookup = false;
  bool _whatsappSameAsPhone = false;
  bool _scanning = false;

  Future<void> _scanProduct() async {
    if (_scanning) return;
    setState(() => _scanning = true);
    try {
      final code = await BarcodeScanScreen.open(context);
      if (code == null || !mounted) return;
      final product = await ProductApi().findByBarcode(code);
      if (!mounted) return;
      if (product == null) throw Exception('Barcode not registered. Add the product in Products first.');
      final billing = context.read<BillingProvider>();
      String? size;
      if (product.sizeStocks.isNotEmpty) {
        size = await showDialog<String>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('Choose size · ${product.name}'),
            content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                for (final entry in product.sizeStocks.entries)
                  Builder(builder: (_) {
                    final inCart = billing.cart.where((item) => item.product.id == product.id && item.size == entry.key)
                        .fold<int>(0, (total, item) => total + item.quantity);
                    final remaining = entry.value - inCart;
                    return ListTile(
                      title: Text(entry.key),
                      trailing: Text('${remaining > 0 ? remaining : 0} available'),
                      enabled: remaining > 0,
                      onTap: remaining > 0 ? () => Navigator.pop(ctx, entry.key) : null,
                    );
                  }),
              ]),
            ),
          ),
        );
        if (size == null || !mounted) return;
      }
      billing.addProduct(product, size: size);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(billing.error ?? '${product.name}${size == null ? '' : ' · $size'} added to bill'),
      ));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$error')));
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }


  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _whatsapp.dispose();
    _email.dispose();
    _discount.dispose();
    super.dispose();
  }

  Future<void> _lookupCustomer() async {
    final phone = _phone.text.trim();

    // Phone is optional; lookup only when a valid-length number is entered.
    if (phone.length < 7 || _customerLookup) return;

    setState(() => _customerLookup = true);

    try {
      final c = await context
          .read<BillingProvider>()
          .findCustomerByPhone(phone);

      if (c != null && mounted) {
        _name.text = (c['name'] ?? '').toString();
        _email.text = (c['email'] ?? '').toString();

        final rawDob = (c['dob'] ?? '').toString();
        _dob = DateTime.tryParse(rawDob);

        setState(() {});

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Existing customer details filled'),
          ),
        );
      }
    } catch (_) {
      // Customer lookup is optional; invoice can still be created.
    } finally {
      if (mounted) {
        setState(() => _customerLookup = false);
      }
    }
  }

  Future<void> _addProduct() async {
    final selection = await showModalBottomSheet<ProductSelection>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const ProductPickerSheet(),
    );

    if (selection != null && mounted) {
      context.read<BillingProvider>().addProduct(
            selection.product,
            size: selection.size,
          );
    }
  }

  Future<void> _chooseDob() async {
    final controller = TextEditingController(
      text: _dob == null ? '' : _formatDobInput(_dob!),
    );

    final selected = await showDialog<DateTime>(
      context: context,
      builder: (dialogContext) {
        String? error;

        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Date of birth (Optional)'),
            content: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              inputFormatters: [_DobInputFormatter()],
              decoration: InputDecoration(
                labelText: 'DD/MM/YYYY',
                hintText: 'DD/MM/YYYY',
                errorText: error,
                suffixIcon: IconButton(
                  tooltip: 'Choose from calendar',
                  icon: const Icon(Icons.calendar_month),
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: dialogContext,
                      initialEntryMode: DatePickerEntryMode.calendarOnly,
                      initialDate: _dob ?? DateTime(2000, 1, 1),
                      firstDate: DateTime(1920),
                      lastDate: DateTime.now(),
                    );

                    if (picked != null) {
                      controller.text = _formatDobInput(picked);
                      setDialogState(() => error = null);
                    }
                  },
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () {
                  // Empty DOB is allowed.
                  if (controller.text.trim().isEmpty) {
                    Navigator.pop(dialogContext, null);
                    return;
                  }

                  final date = _parseDobInput(controller.text);

                  if (date == null) {
                    setDialogState(
                      () => error = 'Enter a valid date as DD/MM/YYYY',
                    );
                  } else if (date.isAfter(DateTime.now())) {
                    setDialogState(
                      () => error = 'Date of birth cannot be in the future',
                    );
                  } else {
                    Navigator.pop(dialogContext, date);
                  }
                },
                child: const Text('OK'),
              ),
            ],
          ),
        );
      },
    );

    controller.dispose();

    if (selected != null) {
      setState(() => _dob = selected);
    } else {
      // If user confirms an empty DOB, clear the previous selection.
      // Cancel button is handled separately by leaving the value unchanged.
    }
  }

  String _formatDobInput(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year.toString().padLeft(4, '0')}';

  DateTime? _parseDobInput(String value) {
    final match = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$')
        .firstMatch(value);

    if (match == null) return null;

    final day = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final year = int.parse(match[3]!);

    final date = DateTime(year, month, day);

    if (date.year != year ||
        date.month != month ||
        date.day != day) {
      return null;
    }

    return date;
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;

    final provider = context.read<BillingProvider>();

    if (provider.cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add at least one product'),
        ),
      );
      return;
    }

    try {
      final invoice = await provider.createInvoice(
        name: _name.text.trim(),
        phone: _phone.text.trim(),
        whatsapp: _whatsappSameAsPhone
            ? _phone.text.trim()
            : _whatsapp.text.trim(),
        email: _email.text.trim(),

        // DOB optional. Send empty string if not selected.
        dob: _dob == null
            ? ''
            : '${_dob!.year.toString().padLeft(4, '0')}-'
                '${_dob!.month.toString().padLeft(2, '0')}-'
                '${_dob!.day.toString().padLeft(2, '0')}',

        paymentMethod: _payment,
      );

      if (!mounted) return;

      Navigator.pushReplacementNamed(
        context,
        '/billing/invoice',
        arguments: invoice.id,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final billing = context.watch<BillingProvider>();

    return ResponsiveLayout(child: Scaffold(
      appBar: AppBar(
        title: const Text('Create Invoice'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 30),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        AppColors.burgundy,
                        Color(0xFF985466),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Colors.white24,
                        child: Icon(
                          Icons.receipt_long,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Create a new bill',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Add customer details and select products',
                              style: TextStyle(color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                const Text(
                  'CUSTOMER DETAILS',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.burgundy,
                  ),
                ),

                const SizedBox(height: 10),

                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Customer name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty)
                          ? 'Enter customer name'
                          : null,
                ),

                const SizedBox(height: 10),

                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Phone number (optional)',
                    prefixIcon: const Icon(Icons.phone_outlined),
                    suffixIcon: IconButton(
                      onPressed: _lookupCustomer,
                      icon: _customerLookup
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.search),
                    ),
                  ),
                  onFieldSubmitted: (_) => _lookupCustomer(),
                  validator: (v) {
                    final phone = v?.trim() ?? '';

                    // Empty phone is allowed.
                    if (phone.isEmpty) return null;

                    // Validate only when phone is entered.
                    return RegExp(r'^[0-9+\-\s()]{7,20}$')
                            .hasMatch(phone)
                        ? null
                        : 'Enter a valid phone number';
                  },
                ),

                const SizedBox(height: 10),

                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text(
                    'WhatsApp number same as phone number',
                  ),
                  value: _whatsappSameAsPhone,
                  onChanged: (value) {
                    setState(() {
                      _whatsappSameAsPhone = value ?? false;
                    });
                  },
                ),

                if (!_whatsappSameAsPhone) ...[
                  TextFormField(
                    controller: _whatsapp,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'WhatsApp number (optional)',
                      prefixIcon: Icon(Icons.chat_outlined),
                    ),
                    validator: (v) {
                      final number = v?.trim() ?? '';

                      if (number.isEmpty) return null;

                      return RegExp(r'^[0-9+\-\s()]{7,20}$')
                              .hasMatch(number)
                          ? null
                          : 'Enter a valid WhatsApp number';
                    },
                  ),
                  const SizedBox(height: 10),
                ],

                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email (optional)',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (v) =>
                      v != null &&
                              v.trim().isNotEmpty &&
                              !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                  .hasMatch(v.trim())
                          ? 'Enter a valid email'
                          : null,
                ),

                const SizedBox(height: 10),

                OutlinedButton.icon(
                  onPressed: _chooseDob,
                  icon: const Icon(Icons.cake_outlined),
                  label: Text(
                    _dob == null
                        ? 'Date of birth (optional)'
                        : 'DOB: ${Fmt.date(_dob!)}',
                  ),
                ),

                const Divider(height: 30),

                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'INVOICE ITEMS',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.burgundy,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Scan barcode to add product',
                      onPressed: _scanning || billing.loading ? null : _scanProduct,
                      icon: const Icon(Icons.qr_code_scanner),
                    ),
                    FilledButton.icon(
                      onPressed: _scanning || billing.loading ? null : _addProduct,
                      icon: const Icon(Icons.add),
                      label: const Text('Add product'),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                if (billing.cart.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: Text('No products added yet'),
                    ),
                  )
                else
                  ...billing.cart.map(
                    (entry) => CartItemTile(
                      key: ValueKey(entry.key),
                      product: entry.product,
                      size: entry.size,
                      quantity: entry.quantity,
                      onQuantityChange: (d) =>
                          context.read<BillingProvider>()
                              .changeQuantity(entry.key, d),
                      onRemove: () =>
                          context.read<BillingProvider>()
                              .removeProduct(entry.key),
                    ),
                  ),

                const SizedBox(height: 12),

                // Discount percentage input
                TextFormField(
                  controller: _discount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*\.?\d{0,2}'),
                    ),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Discount percentage (%)',
                    hintText: 'Enter discount percentage',
                    prefixIcon: Icon(Icons.discount_outlined),
                    suffixText: '%',
                  ),
                  onChanged: (value) {
                    final percentage = double.tryParse(value) ?? 0;

                    context
                        .read<BillingProvider>()
                        .setDiscountPercentage(percentage);
                  },
                  validator: (value) {
                    final percentage = double.tryParse(value ?? '') ?? 0;

                    if (percentage < 0 || percentage > 100) {
                      return 'Discount must be between 0 and 100';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 12),

                // Subtotal, discount and final payable summary
                Card(
                  color: AppColors.cream,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text('Subtotal'),
                            ),
                            Text(Fmt.money(billing.subtotal)),
                          ],
                        ),

                        const SizedBox(height: 8),

                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Discount (${billing.discountPercentage.toStringAsFixed(2)}%)',
                              ),
                            ),
                            Text(
                              '- ${Fmt.money(billing.discountAmount)}',
                              style: const TextStyle(
                                color: AppColors.burgundy,
                              ),
                            ),
                          ],
                        ),

                        const Divider(height: 24),

                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'FINAL PAYABLE',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Text(
                              Fmt.money(billing.finalTotal),
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: AppColors.burgundy,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                const Text(
                  'PAYMENT METHOD',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.burgundy,
                  ),
                ),

                const SizedBox(height: 8),

                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'cash',
                      label: Text('Cash'),
                      icon: Icon(Icons.payments_outlined),
                    ),
                    ButtonSegment(
                      value: 'upi',
                      label: Text('UPI'),
                      icon: Icon(Icons.qr_code),
                    ),
                    ButtonSegment(
                      value: 'card',
                      label: Text('Card'),
                      icon: Icon(Icons.credit_card),
                    ),
                  ],
                  selected: {_payment},
                  onSelectionChanged: (v) =>
                      setState(() => _payment = v.first),
                ),

                const SizedBox(height: 22),

                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: billing.loading || _scanning ? null : _submit,
                    icon: billing.loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_circle_outline),
                    label: Text(
                      billing.loading
                          ? 'Saving invoice...'
                          : 'Create Invoice · ${Fmt.money(billing.finalTotal)}',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ));
  }
}

class _DobInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final value = digits.substring(
      0,
      digits.length > 8 ? 8 : digits.length,
    );

    final formatted = StringBuffer();

    if (value.isNotEmpty) {
      formatted.write(
        value.substring(0, value.length > 2 ? 2 : value.length),
      );
    }

    if (value.length > 2) {
      formatted.write('/');
      formatted.write(
        value.substring(2, value.length > 4 ? 4 : value.length),
      );
    }

    if (value.length > 4) {
      formatted.write('/');
      formatted.write(value.substring(4));
    }

    final text = formatted.toString();

    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
