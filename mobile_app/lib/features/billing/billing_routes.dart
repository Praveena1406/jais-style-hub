import 'package:flutter/material.dart';
import '../../core/routes/app_routes.dart';
import 'screens/invoice_list_screen.dart';
import 'screens/invoice_view_screen.dart';
import 'screens/new_bill_screen.dart';

/// MEMBER 2 - routes of this feature.
final Map<String, WidgetBuilder> billingRoutes = {
  AppRoutes.newBill: (_) => const NewBillScreen(),
  AppRoutes.invoiceView: (_) => const InvoiceViewScreen(),
  AppRoutes.invoiceList: (_) => const InvoiceListScreen(),
};
