import '../../../core/constants/app_config.dart';
import '../constants/product_sizes.dart';

class Product {
  final String id, name;
  final String? code, barcode, category, size, color, imageUrl;
  final List<String> images;
  final int stockQuantity, stockLimit;
  final double actualPrice, sellingPrice;
  final Map<String, int> sizeStocks;
  final Map<String, double?> sizePrices;
  final Map<String, int> lowStockSizes;

  const Product({
    required this.id,
    required this.name,
    this.code,
    this.barcode,
    this.category,
    this.size,
    this.color,
    this.imageUrl,
    this.images = const [],
    this.sizeStocks = const {},
    this.sizePrices = const {},
    this.lowStockSizes = const {},
    required this.stockQuantity,
    required this.actualPrice,
    required this.sellingPrice,
    required this.stockLimit,
  });

  bool get isLowStock =>
      lowStockSizes.isNotEmpty || stockQuantity <= stockLimit;

  factory Product.fromJson(Map<String, dynamic> json) {
    final sizeStocks = _stockMap(json['sizeStocks']);
    final sizePrices = _priceMap(json['sizePrices']);
    final lowStockSizes = _stockMap(json['lowStockSizes']);
    final rawSize = json['size']?.toString();

    final rawImage = json['imageUrl']?.toString();

    final rawImages = json['images'] is List
        ? (json['images'] as List)
            .map((image) => image.toString())
            .where((image) => image.isNotEmpty)
            .toList()
        : <String>[];

    final resolvedImages = rawImages
        .map(_resolveImageUrl)
        .toList();

    // Backward compatibility for products created with one image.
    if (resolvedImages.isEmpty && rawImage != null && rawImage.isNotEmpty) {
      resolvedImages.add(_resolveImageUrl(rawImage));
    }

    final resolvedMainImage = rawImage == null || rawImage.isEmpty
        ? (resolvedImages.isNotEmpty ? resolvedImages.first : null)
        : _resolveImageUrl(rawImage);

    return Product(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      code: json['code']?.toString(),
      barcode: json['barcode']?.toString(),
      category: json['category']?.toString(),
      size: productSizeOptions.contains(rawSize) ? rawSize : null,
      color: json['color']?.toString(),
      imageUrl: resolvedMainImage,
      images: resolvedImages,
      sizeStocks: sizeStocks,
      sizePrices: sizePrices,
      lowStockSizes: lowStockSizes,
      stockQuantity: (json['stockQuantity'] as num? ??
              sizeStocks.values.fold<int>(
                0,
                (total, value) => total + value,
              ))
          .toInt(),
      actualPrice: (json['actualPrice'] as num? ?? 0).toDouble(),
      sellingPrice: (json['sellingPrice'] as num? ?? 0).toDouble(),
      stockLimit: (json['stockLimit'] as num? ?? 5).toInt(),
    );
  }

  static String _resolveImageUrl(String image) {
    if (image.startsWith('http')) return image;

    return Uri.parse(
      AppConfig.baseUrl.replaceFirst(RegExp(r'/api/?$'), '/'),
    ).resolve(image).toString();
  }

  static Map<String, int> _stockMap(dynamic value) {
    if (value is! Map) return const {};

    return {
      for (final size in productSizeOptions)
        if (value[size] is num) size: (value[size] as num).toInt(),
    };
  }

  static Map<String, double?> _priceMap(dynamic value) {
  if (value is! Map) return const {};

  return {
    for (final size in productSizeOptions)
      if (value.containsKey(size))
        size: value[size] == null
            ? null
            : (value[size] as num).toDouble(),
  };
}

  Map<String, dynamic> toJson() => {
        'name': name,
        'code': code,
        if (barcode != null) 'barcode': barcode,
        'category': category,
        'size': size,
        'color': color,
        'sizeStocks': sizeStocks,
        'sizePrices': sizePrices,
        'stockQuantity': stockQuantity,
        'actualPrice': actualPrice,
        'sellingPrice': sellingPrice,
        'stockLimit': stockLimit,
        'imageUrl': imageUrl,
        'images': images,
      };
}
