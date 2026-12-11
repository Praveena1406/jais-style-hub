/// ALL route names live here so nobody clashes.
/// Pass arguments with Navigator.pushNamed(context, name, arguments: ...)
class AppRoutes {
  static const splash = '/';
  static const login = '/login';
  static const home = '/home';

  // Member 1
  static const productForm = '/products/form';       // arguments: Product? (null = new)
  static const productDetail = '/products/detail';   // arguments: String productId
  static const stockAdjust = '/products/stock';      // arguments: Product
  static const stockHistory = '/products/history';   // arguments: String? productId (null = all)
  static const lowStock = '/products/low-stock';

  // Member 2
  static const newBill = '/billing/new';
  static const invoiceView = '/billing/invoice';     // arguments: String invoiceId
  static const invoiceList = '/billing/invoices';

  // Member 3
  static const birthdays = '/birthdays';
  static const notifications = '/notifications';
  static const settings = '/settings';
}
