import 'package:flutter/material.dart';
import '../../core/routes/app_routes.dart';
import 'screens/birthday_list_screen.dart';

final Map<String, WidgetBuilder> birthdaysRoutes = {
  AppRoutes.birthdays: (_) => const BirthdayListScreen(),
};
