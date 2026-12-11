import 'dart:async';
import '../../core/widgets/responsive_layout.dart';
import '../../core/widgets/web_sidebar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../notifications/providers/notification_provider.dart';
import '../dashboard/dashboard_screen.dart';
import '../billing/screens/invoice_list_screen.dart';

import '../notifications/screens/notification_list_screen.dart';
import '../products/screens/product_list_screen.dart';
import '../customers/customer_purchases_screen.dart';
import '../settings/screens/settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;
  Timer? _alertRefresh;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<NotificationProvider>().load();
      _alertRefresh = Timer.periodic(const Duration(minutes: 1), (_) {
        if (mounted) context.read<NotificationProvider>().load();
      });
    });
  }

  @override
  void dispose() {
    _alertRefresh?.cancel();
    super.dispose();
  }
  List<Widget> get _tabs => [
    const DashboardScreen(),
    const ProductListScreen(),
    const InvoiceListScreen(),
    const CustomerPurchasesScreen(),
    const NotificationListScreen(),
    const SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final desktop = ResponsiveLayout.desktop(constraints.maxWidth);
      final alerts = context.watch<NotificationProvider>();
      // Keep a single keyed content subtree when resizing the browser.
      return Scaffold(
        body: SafeArea(top: desktop, child: Column(children: [
          Expanded(key: const ValueKey('content-row'), child: Row(children: [
            if (desktop) WebSidebar(index: _index, unread: alerts.unread,
              onSelected: (i) => setState(() => _index = i)),
            Expanded(key: const ValueKey('tab-content'), child: DesktopShellScope(
              child: IndexedStack(index: _index, children: _tabs),
            )),
          ])),
        ])),
        bottomNavigationBar: desktop ? null : BottomNavigationBar(
          currentIndex: _index,
          onTap: (index) => setState(() => _index = index),
          type: BottomNavigationBarType.fixed,
          selectedFontSize: 10,
          unselectedFontSize: 9,
          iconSize: 21,
          items: [
            const BottomNavigationBarItem(icon: Icon(Icons.dashboard_outlined), activeIcon: Icon(Icons.dashboard), label: 'Home'),
            const BottomNavigationBarItem(icon: Icon(Icons.checkroom_outlined), activeIcon: Icon(Icons.checkroom), label: 'Products'),
            const BottomNavigationBarItem(icon: Icon(Icons.receipt_long_outlined), activeIcon: Icon(Icons.receipt_long), label: 'Bills'),
            const BottomNavigationBarItem(icon: Icon(Icons.people_outline), activeIcon: Icon(Icons.people), label: 'Customers'),
            BottomNavigationBarItem(icon: Badge(isLabelVisible: alerts.unread > 0,
              label: Text(alerts.unread > 99 ? '99+' : '${alerts.unread}'),
              child: const Icon(Icons.notifications_none)), label: 'Alerts'),
            const BottomNavigationBarItem(icon: Icon(Icons.settings_outlined), activeIcon: Icon(Icons.settings), label: 'Settings'),
          ],
        ),
      );
    },
  );
}
