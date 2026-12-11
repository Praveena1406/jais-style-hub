import '../../../core/widgets/responsive_layout.dart';

import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../constants/product_sizes.dart';
import '../models/product.dart';
import '../providers/product_provider.dart';
import 'product_detail_screen.dart';
import '../widgets/product_barcode_panel.dart';

class ProductFormScreen extends StatefulWidget {
  final Product? product;
  final String? scannedBarcode;

  const ProductFormScreen({super.key, this.product, this.scannedBarcode});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _form = GlobalKey<FormState>();

  late final TextEditingController _name,
      _code,
      _totalStock,
      _category,
      _color,
      _actual,
      _selling,
      _limit;

  final Map<String, TextEditingController> _stock = {};
  final Map<String, TextEditingController> _sizePrices = {};
  final Set<String> _selectedSizes = {};

  final List<String> _existingImages = [];
  final List<String> _newImages = [];

  bool _imagesChanged = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();

    final product = widget.product;

    _name = TextEditingController(text: product?.name ?? '');
    _code = TextEditingController(
      text: product?.code ?? 'Auto-generated',
    );
    _totalStock = TextEditingController(
      text: product?.stockQuantity.toString() ?? '0',
    );
    _category = TextEditingController(
      text: product?.category ?? '',
    );
    _color = TextEditingController(
      text: product?.color ?? '',
    );
    _actual = TextEditingController(
      text: product?.actualPrice.toString() ?? '',
    );
    _selling = TextEditingController(
      text: product?.sellingPrice.toString() ?? '',
    );
    _limit = TextEditingController(
      text: product?.stockLimit.toString() ?? '',
    );

    // Listen for price changes to update profit live.
    _actual.addListener(_onPriceChanged);
    _selling.addListener(_onPriceChanged);

    if (product != null) {
      _existingImages.addAll(product.images);

      if (_existingImages.isEmpty &&
          product.imageUrl != null &&
          product.imageUrl!.isNotEmpty) {
        _existingImages.add(product.imageUrl!);
      }
    }

    if (product != null && product.sizeStocks.isNotEmpty) {
      _selectedSizes.addAll(
        product.sizeStocks.keys.where(
          (size) => productSizeOptions.contains(size),
        ),
      );
    } else if (product?.size != null &&
        product!.size!.isNotEmpty &&
        productSizeOptions.contains(product.size)) {
      _selectedSizes.add(product.size!);
    }

    for (final size in productSizeOptions) {
      final qty = product?.sizeStocks[size] ??
          (product?.size == size ? product?.stockQuantity : null);

      _stock[size] = TextEditingController(
        text: qty?.toString() ?? '0',
      );

      final savedPrice = product?.sizePrices[size];

      _sizePrices[size] = TextEditingController(
        text: savedPrice?.toString() ?? '',
      );
    }
  }

  void _onPriceChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _actual.removeListener(_onPriceChanged);
    _selling.removeListener(_onPriceChanged);

    for (final controller in [
      _name,
      _code,
      _totalStock,
      _category,
      _color,
      _actual,
      _selling,
      _limit,
      ..._stock.values,
      ..._sizePrices.values,
    ]) {
      controller.dispose();
    }

    super.dispose();
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Required' : null;

  String? _number(String? value, {bool integer = false}) {
    final number = integer
        ? int.tryParse(value ?? '')
        : double.tryParse(value ?? '');

    return number == null || number < 0
        ? 'Enter a valid non-negative value'
        : null;
  }

  int get _totalImageCount =>
      _existingImages.length + _newImages.length;

  Future<void> _pickPhotos() async {
    final remaining = 4 - _totalImageCount;

    if (remaining <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maximum 4 product images allowed'),
        ),
      );
      return;
    }

    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: true,
      withData: true,
    );

    if (result == null) return;

    final acceptedImages = <String>[];
    String? errorMessage;

    for (final file in result.files) {
      if (acceptedImages.length >= remaining) {
        errorMessage = 'You can select only $remaining more image(s)';
        break;
      }

      final bytes = file.bytes;

      if (bytes == null ||
          bytes.isEmpty ||
          bytes.length > 5 * 1024 * 1024) {
        errorMessage = 'Each image must be smaller than 5 MB';
        continue;
      }

      final extension = (file.extension ?? '').toLowerCase();

      final mime = switch (extension) {
        'jpg' || 'jpeg' => 'image/jpeg',
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => null,
      };

      if (mime == null) {
        errorMessage = 'Choose JPG, PNG or WebP images only';
        continue;
      }

      acceptedImages.add(
        'data:$mime;base64,${base64Encode(bytes)}',
      );
    }

    if (!mounted) return;

    setState(() {
      _newImages.addAll(acceptedImages);

      if (acceptedImages.isNotEmpty) {
        _imagesChanged = true;
      }
    });

    if (errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMessage)),
      );
    }
  }

  void _removeExistingImage(int index) {
    setState(() {
      _existingImages.removeAt(index);
      _imagesChanged = true;
    });
  }

  void _removeNewImage(int index) {
    setState(() {
      _newImages.removeAt(index);
      _imagesChanged = true;
    });
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;

    setState(() => _saving = true);

    try {
      final sizeStocks = <String, int>{
        for (final size in _selectedSizes)
          size: int.parse(_stock[size]!.text),
      };
      final sizePrices = <String, double?>{
  for (final size in _selectedSizes)
    size: _sizePrices[size]!.text.trim().isEmpty
        ? null
        : double.parse(_sizePrices[size]!.text.trim()),
};

      final totalStock = sizeStocks.isEmpty
          ? int.parse(_totalStock.text)
          : sizeStocks.values.fold<int>(
              0,
              (a, b) => a + b,
            );

      final data = <String, dynamic>{
        'name': _name.text.trim(),
        if (widget.product == null && widget.scannedBarcode != null)
          'barcode': widget.scannedBarcode,

        if (widget.product?.code != null &&
            widget.product!.code!.isNotEmpty)
          'code': widget.product!.code,

        'category': _category.text.trim(),
        'size': sizeStocks.keys.join(', '),
        'sizeStocks': sizeStocks,
        'sizePrices': sizePrices,
        'color': _color.text.trim(),
        'stockQuantity': totalStock,
        'actualPrice': double.parse(_actual.text),
        'sellingPrice': double.parse(_selling.text),
        'stockLimit': _limit.text.trim().isEmpty
            ? null
            : int.parse(_limit.text),
      };

      // Send all images only when the gallery has changed.
      if (_imagesChanged) {
        data['images'] = [
          ..._existingImages,
          ..._newImages,
        ];
      }

      final saved = await context.read<ProductProvider>().save(
        data,
        id: widget.product?.id,
      );

      if (mounted) {
        if (widget.product == null) {
          // Show the persisted barcode and print controls immediately after creation.
          Navigator.pushReplacement(context, MaterialPageRoute(
            settings: RouteSettings(arguments: saved.id),
            builder: (_) => const ProductDetailScreen(),
          ));
        } else {
          Navigator.pop(context);
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => ResponsiveLayout(child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.product == null
                ? 'Add product'
                : 'Edit product',
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 650),
            child: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text(
                    'PRODUCT DETAILS',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.burgundy,
                    ),
                  ),

                  const SizedBox(height: 14),

                  _field(
                    _name,
                    'Product name *',
                    validator: _required,
                  ),

                  TextFormField(
                    controller: _code,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Product ID',
                      helperText:
                          'Assigned automatically when the product is saved',
                      prefixIcon: Icon(Icons.tag),
                    ),
                  ),

                  const SizedBox(height: 12),
                  if (widget.product != null)
                    ProductBarcodePanel(product: widget.product!)
                  else
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Barcode ID',
                        prefixIcon: Icon(Icons.qr_code_2),
                      ),
                      child: Text(widget.scannedBarcode ?? 'Auto-generated on save'),
                    ),
                  const SizedBox(height: 12),

                  _field(
                    _category,
                    'Category (enter a new or existing category)',
                  ),

                  _field(_color, 'Colour'),

                  const SizedBox(height: 8),

                  const Text(
                    'Product photos (maximum 4)',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    '$_totalImageCount of 4 images selected',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),

                  const SizedBox(height: 10),

                  _buildPhotoGallery(),

                  const SizedBox(height: 10),

                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed:
                          _totalImageCount >= 4 ? null : _pickPhotos,
                      icon: const Icon(
                        Icons.photo_library_outlined,
                      ),
                      label: const Text('Upload photos'),
                    ),
                  ),

                  const SizedBox(height: 18),

                  const Text(
                    'PRICING',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.burgundy,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: _field(
                          _actual,
                          'Purchase price (₹)',
                          numeric: true,
                          validator: _number,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _field(
                          _selling,
                          'Selling price (₹)',
                          numeric: true,
                          validator: _number,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 4),

                  // Live expected profit card.
                  _buildProfitCard(),

                  const SizedBox(height: 18),

                  const Text(
                    'SIZE & STOCK',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.burgundy,
                    ),
                  ),

                  const SizedBox(height: 4),

                  const Text(
                    'Choose sizes only when this product has size variants. '
                    'Leave all sizes unselected for products without sizes.',
                  ),

                  const SizedBox(height: 8),

                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: productSizeOptions
                        .map(
                          (size) => FilterChip(
                            label: Text(size),
                            selected: _selectedSizes.contains(size),
                            onSelected: (selected) => setState(() {
                              if (selected) {
                                _selectedSizes.add(size);
                                _stock.putIfAbsent(
                                  size,
                                  () => TextEditingController(
                                    text: '0',
                                  ),
                                );
                                _sizePrices.putIfAbsent(
  size,
  () => TextEditingController(text: ''),
);
                              } else {
                                _selectedSizes.remove(size);
                              }
                            }),
                          ),
                        )
                        .toList(),
                  ),

                  const SizedBox(height: 16),

                  if (_selectedSizes.isEmpty)
                    _field(
                      _totalStock,
                      'Available quantity',
                      numeric: true,
                      validator: (value) => _number(
                        value,
                        integer: true,
                      ),
                    ),

                  ..._selectedSizes.map(
  (size) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: _field(
          _stock[size]!,
          '$size stock',
          numeric: true,
          validator: (value) => _number(
            value,
            integer: true,
          ),
        ),
      ),

      _field(
        _sizePrices[size]!,
        '$size selling price (₹)',
        numeric: true,
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return null;
          }

          return _number(value);
        },
      ),
    ],
  ),
),

                  const SizedBox(height: 8),

                  _field(
                    _limit,
                    'Low-stock alert per size',
                    numeric: true,
                    validator: (value) =>
                        value == null || value.trim().isEmpty
                            ? null
                            : _number(value, integer: true),
                  ),

                  const SizedBox(height: 24),

                  SizedBox(
                    height: 52,
                    child: FilledButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(
                        _saving ? 'Saving...' : 'Save product',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ));

  // EXPECTED PROFIT CARD
  // EXPECTED PROFIT CARD - JAI'S STYLE HUB BRAND COLORS
Widget _buildProfitCard() {
  const burgundy = Color(0xFF7A2838);
  const gold = Color(0xFFC49A45);
  const charcoal = Color(0xFF332927);
  const cream = Color(0xFFF5EFE6);

  final purchase = double.tryParse(_actual.text) ?? 0;
  final selling = double.tryParse(_selling.text) ?? 0;

  final profit = selling - purchase;
  final percentage =
      purchase > 0 ? (profit / purchase) * 100 : 0.0;

  final isProfit = profit >= 0;

  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: cream,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: gold.withOpacity(0.7),
        width: 1.2,
      ),
    ),
    child: Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: const BoxDecoration(
            color: gold,
            shape: BoxShape.circle,
          ),
          child: Icon(
            isProfit
                ? Icons.trending_up
                : Icons.trending_down,
            color: charcoal,
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'EXPECTED PROFIT',
                style: TextStyle(
                  color: burgundy,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Profit per item',
                style: TextStyle(
                  color: charcoal,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),

        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '₹${profit.toStringAsFixed(2)}',
              style: const TextStyle(
                color: burgundy,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '${percentage.toStringAsFixed(1)}%',
              style: const TextStyle(
                color: charcoal,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
  Widget _buildPhotoGallery() {
    if (_totalImageCount == 0) {
      return _photoPlaceholder();
    }

    return SizedBox(
      height: 105,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          ...List.generate(
            _existingImages.length,
            (index) => Padding(
              padding: const EdgeInsets.only(right: 10),
              child: _existingPhotoPreview(index),
            ),
          ),

          ...List.generate(
            _newImages.length,
            (index) => Padding(
              padding: const EdgeInsets.only(right: 10),
              child: _newPhotoPreview(index),
            ),
          ),
        ],
      ),
    );
  }

  Widget _existingPhotoPreview(int index) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.network(
            _existingImages[index],
            width: 90,
            height: 90,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _photoPlaceholder(),
          ),
        ),

        Positioned(
          right: 2,
          top: 2,
          child: _removeButton(
            () => _removeExistingImage(index),
          ),
        ),
      ],
    );
  }

  Widget _newPhotoPreview(int index) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.memory(
            base64Decode(_newImages[index].split(',').last),
            width: 90,
            height: 90,
            fit: BoxFit.cover,
          ),
        ),

        Positioned(
          right: 2,
          top: 2,
          child: _removeButton(
            () => _removeNewImage(index),
          ),
        ),
      ],
    );
  }

  Widget _removeButton(VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.black54,
          shape: BoxShape.circle,
        ),
        padding: const EdgeInsets.all(4),
        child: const Icon(
          Icons.close,
          color: Colors.white,
          size: 16,
        ),
      ),
    );
  }

  Widget _photoPlaceholder() => Container(
        width: 90,
        height: 90,
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(
          Icons.image_outlined,
          color: AppColors.burgundy,
        ),
      );

  Widget _field(
    TextEditingController controller,
    String label, {
    bool numeric = false,
    String? Function(String?)? validator,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: controller,
          keyboardType: numeric
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
          validator: validator,
          decoration: InputDecoration(
            labelText: label,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      );
}
