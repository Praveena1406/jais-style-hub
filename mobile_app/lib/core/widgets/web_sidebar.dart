import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../constants/shop_info.dart';

class WebSidebar extends StatelessWidget {
  const WebSidebar({super.key, required this.index, required this.onSelected, required this.unread});
  final int index;
  final ValueChanged<int> onSelected;
  final int unread;
  static const labels = ['Dashboard', 'Products', 'Bills', 'Customers', 'Alerts', 'Settings'];
  static const icons = [Icons.dashboard_outlined, Icons.checkroom_outlined, Icons.receipt_long_outlined,
    Icons.people_outline, Icons.notifications_none, Icons.settings_outlined];

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFFFBF1E6),
    child: SizedBox(width: 260, child: ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 16, 8, 24),
          child: Column(children: [
            SizedBox(
              height: 112,
              width: double.infinity,
              child: Image.asset(
                'assets/images/login_logo_woman.png',
                fit: BoxFit.contain,
                alignment: Alignment.center,
              ),
            ),
            const SizedBox(height: 10),
            Text(ShopInfo.name, textAlign: TextAlign.center, style: const TextStyle(
              color: AppColors.burgundy, fontSize: 18, fontWeight: FontWeight.bold,
            )),
          ]),
        ),
        ...List.generate(labels.length, (i) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: ListTile(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            selected: i == index,
            selectedColor: AppColors.white,
            selectedTileColor: AppColors.burgundy,
            iconColor: i == index ? AppColors.white : AppColors.burgundy,
            textColor: i == index ? AppColors.white : AppColors.burgundy,
            leading: Icon(icons[i]),
            title: Text(labels[i], style: TextStyle(
              color: i == index ? AppColors.white : AppColors.burgundy,
              fontWeight: i == index ? FontWeight.w700 : FontWeight.w500,
            )),
            trailing: i == 4 && unread > 0 ? Badge(
              backgroundColor: AppColors.gold,
              textColor: AppColors.charcoal,
              label: Text(unread > 99 ? '99+' : '$unread'),
            ) : null,
            onTap: () => onSelected(i),
          ),
        )),
      ],
    )),
  );
}
