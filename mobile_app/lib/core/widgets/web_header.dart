import 'package:flutter/material.dart';
import '../constants/shop_info.dart';
import '../theme/app_colors.dart';

class WebHeader extends StatelessWidget {
  const WebHeader({super.key, this.trailing});
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Container(
    height: 64,
    color: AppColors.burgundy,
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Row(children: [
      const Icon(Icons.checkroom, color: AppColors.cream),
      const SizedBox(width: 12),
      const Expanded(child: Text(ShopInfo.name,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: AppColors.cream, fontSize: 22, fontWeight: FontWeight.bold))),
      if (trailing != null) trailing!,
    ]),
  );
}
