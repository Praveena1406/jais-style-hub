import 'package:flutter/material.dart';
import '../../core/routes/app_routes.dart';
import 'screens/low_stock_screen.dart';
import 'screens/product_detail_screen.dart';
import 'screens/product_form_screen.dart';
import 'screens/stock_adjust_screen.dart';
import 'screens/stock_history_screen.dart';

/// MEMBER 1 - routes of this feature (names come from AppRoutes).
final Map<String, WidgetBuilder> productsRoutes = {
  AppRoutes.productForm: (_) => const ProductFormScreen(),
  AppRoutes.productDetail: (_) => const ProductDetailScreen(),
  AppRoutes.stockAdjust: (_) => const StockAdjustScreen(),
  AppRoutes.stockHistory: (_) => const StockHistoryScreen(),
  AppRoutes.lowStock: (_) => const LowStockScreen(),
};