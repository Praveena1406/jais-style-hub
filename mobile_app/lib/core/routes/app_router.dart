import 'package:flutter/material.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/splash_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/products/products_routes.dart';
import '../../features/billing/billing_routes.dart';
import '../../features/birthdays/birthdays_routes.dart';
import '../../features/notifications/notifications_routes.dart';
import '../../features/settings/settings_routes.dart';
import 'app_routes.dart';

/// CORE - each member keeps their own routes in <feature>_routes.dart.
final Map<String, WidgetBuilder> appRoutes = {
  AppRoutes.splash: (_) => const SplashScreen(),
  AppRoutes.login: (_) => const LoginScreen(),
  AppRoutes.home: (_) => const HomeScreen(),
  ...productsRoutes,       // Member 1
  ...billingRoutes,        // Member 2
  ...birthdaysRoutes,      // Member 3
  ...notificationsRoutes,  // Member 3
  ...settingsRoutes,       // Member 3
};
