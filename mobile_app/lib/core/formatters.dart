import 'package:intl/intl.dart';

/// Shared formatters so every screen shows money/dates the same way.
class Fmt {
  static final _money = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);
  static String money(num v) => _money.format(v);
  static String date(DateTime d) => DateFormat('dd MMM yyyy').format(d);
  static String dayMonth(DateTime d) => DateFormat('dd MMM').format(d);
}
