import 'package:flutter/material.dart';
import '../constants/shop_info.dart';
import '../theme/app_colors.dart';

class WebFooter extends StatelessWidget {
  const WebFooter({super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        color: AppColors.burgundy,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Text(
          '${String.fromCharCode(0x00A9)} ${DateTime.now().year} ${ShopInfo.name} | ${ShopInfo.tagline}',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.cream, fontSize: 12),
        ),
      );
}
