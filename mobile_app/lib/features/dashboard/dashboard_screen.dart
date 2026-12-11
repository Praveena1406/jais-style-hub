import '../../core/widgets/responsive_layout.dart';
import '../../core/widgets/web_footer.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/constants/shop_info.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../birthdays/screens/birthday_list_screen.dart';
import 'dashboard_api.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _api = DashboardApi();

  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;

  final _money = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      _data = await _api.fetchSummary();
    } catch (e) {
      _error = e.toString();
    }

    if (mounted) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _data ?? {};

    return ResponsiveLayout(child: LayoutBuilder(builder: (context, constraints) => Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const BirthdayListScreen(),
                ),
              );
            },
            icon: const Icon(Icons.cake_outlined, size: 24),
            tooltip: 'Birthdays',
          ),
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh, size: 24),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _load,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(18),
                    children: [
                      Text(
                        'Welcome to ${ShopInfo.name}',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.burgundy,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Here is your shop overview',
                        style: const TextStyle(color: Colors.black54),
                      ),
                      const SizedBox(height: 18),

                      // Existing dashboard metric cards - same size
                      GridView(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: constraints.maxWidth >= 780 ? 4 : (constraints.maxWidth < 340 ? 1 : 2),
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          mainAxisExtent: 120,
                        ),
                        children: [
                          _metric(
                            'Today sales',
                            _money.format(d['todaySales'] ?? 0),
                            Icons.today,
                            AppColors.burgundy,
                          ),
                          _metric(
                            'This month',
                            _money.format(d['monthSales'] ?? 0),
                            Icons.currency_rupee,
                            AppColors.gold,
                          ),
                          _metric(
                            'Customers',
                            '${d['totalCustomers'] ?? 0}',
                            Icons.people_alt_outlined,
                            AppColors.burgundy,
                          ),
                          _metric(
                            'Invoices',
                            '${d['totalInvoices'] ?? 0}',
                            Icons.receipt_long,
                            AppColors.gold,
                          ),
                        ],
                      ),

                      const SizedBox(height: 26),

                      // New profit summary design - no cards or boxes
                      _profitSummary(d, constraints.maxWidth),

                      const SizedBox(height: 24),

                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () => Navigator.pushNamed(
                                context,
                                AppRoutes.newBill,
                              ),
                              icon: const Icon(Icons.add_card),
                              label: const Text('New invoice'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => Navigator.pushNamed(
                                context,
                                AppRoutes.productForm,
                              ),
                              icon: const Icon(Icons.add_box_outlined),
                              label: const Text('Add product'),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 22),

                      Row(
                        children: [
                          const Expanded(child: Text('Sales overview', style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold,
                          ))),
                          Text('Last 7 days', style: TextStyle(
                          color: Colors.grey.shade600, fontSize: 12,
                          )),
                        ],
                      ),

                      const SizedBox(height: 12),

                      Container(
                        height: 230,
                        padding: const EdgeInsets.fromLTRB(8, 18, 16, 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: _salesChart(
                          (d['weeklySales'] as List? ?? []).cast<Map>(),
                        ),
                      ),

                      const SizedBox(height: 20),

                      const Text(
                        'Recent invoices',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 8),

                      if ((d['recentInvoices'] as List? ?? []).isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(12),
                          child: Text('No invoices created yet'),
                        )
                      else
                        ...(d['recentInvoices'] as List).map((raw) {
                          final invoice =
                              Map<String, dynamic>.from(raw as Map);

                          return Card(
                            child: ListTile(
                              leading: const Icon(
                                Icons.receipt_long,
                                color: AppColors.burgundy,
                              ),
                              title: Text(
                                '${invoice['invoiceNumber'] ?? ''}',
                              ),
                              subtitle: Text(
                                '${invoice['customerName'] ?? ''}',
                              ),
                              trailing: Text(
                                _money.format(invoice['totalAmount'] ?? 0),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.burgundy,
                                ),
                              ),
                              onTap: () => Navigator.pushNamed(
                                context,
                                AppRoutes.invoiceView,
                                arguments: invoice['id'].toString(),
                              ),
                            ),
                          );
                        }),

                      Card(
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: AppColors.cream,
                            child: Icon(
                              Icons.inventory_2_outlined,
                              color: AppColors.burgundy,
                            ),
                          ),
                          title: const Text('Active products'),
                          trailing: Text(
                            '${d['activeProducts'] ?? 0}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 48),
                      if (ResponsiveLayout.desktop(constraints.maxWidth))
                        const WebFooter(),
                    ],
                  ),
                ),
    )));
  }

  Widget _profitSummary(Map<String, dynamic> d, double screenWidth) {
    Widget profitRow({
      required String title,
      required String amount,
      required IconData icon,
      required Color color,
    }) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 12),
          Expanded(child: Text(title, style: const TextStyle(
            fontSize: 14, fontWeight: FontWeight.w500, color: Colors.black87,
          ))),
          Text(amount, style: TextStyle(fontSize: 18,
            fontWeight: FontWeight.bold, color: color)),
        ]),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Profit Summary', style: TextStyle(
        fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.burgundy,
      )),
      const SizedBox(height: 4),
      const Text('Profit earned from customer purchases',
        style: TextStyle(color: Colors.black54, fontSize: 13)),
      const SizedBox(height: 8),
      profitRow(title: "Today's Profit", amount: _money.format(d['todayProfit'] ?? 0),
        icon: Icons.trending_up, color: Colors.green.shade700),
      Divider(color: Colors.grey.shade300, height: 1),
      profitRow(title: 'Monthly Profit', amount: _money.format(d['monthProfit'] ?? 0),
        icon: Icons.calendar_month, color: AppColors.gold),
      Divider(color: Colors.grey.shade300, height: 1),
      profitRow(title: 'Total Profit', amount: _money.format(d['totalProfit'] ?? 0),
        icon: Icons.account_balance_wallet_outlined, color: AppColors.burgundy),
    ]);
  }

  Widget _metric(
    String title,
    String value,
    IconData icon,
    Color color,
  ) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFFFFCF8),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Icon(icon, color: color, size: 25),
        FittedBox(fit: BoxFit.scaleDown, child: Text(value,
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800,
            color: AppColors.charcoal))),
        Text(title, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
      ],
    ),
  );

  Widget _salesChart(List<Map> rows) {
    if (rows.isEmpty) {
      return const Center(
        child: Text('No sales data available'),
      );
    }

    final values = rows
        .map((r) => (r['sales'] as num?)?.toDouble() ?? 0)
        .toList();

    final maxY =
        values.fold<double>(0, (a, b) => a > b ? a : b) * 1.25;

    return LineChart(
      LineChartData(
        minY: 0,
        maxY: maxY <= 0 ? 100 : maxY,
        gridData: const FlGridData(
          show: true,
          drawVerticalLine: false,
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 42,
              getTitlesWidget: (v, _) => Text(
                v >= 1000
                    ? '${(v / 1000).toStringAsFixed(0)}k'
                    : v.toInt().toString(),
                style: const TextStyle(fontSize: 10),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              getTitlesWidget: (v, _) {
                final i = v.toInt();

                if (i < 0 || i >= rows.length) {
                  return const SizedBox.shrink();
                }

                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '${rows[i]['label'] ?? ''}',
                    style: const TextStyle(fontSize: 10),
                  ),
                );
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < values.length; i++)
                FlSpot(i.toDouble(), values[i]),
            ],
            isCurved: true,
            color: AppColors.burgundy,
            barWidth: 3,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: AppColors.burgundy.withOpacity(.10),
            ),
          ),
        ],
      ),
    );
  }
}
