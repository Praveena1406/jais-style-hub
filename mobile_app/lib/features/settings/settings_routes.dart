import 'package:flutter/material.dart';
import '../../core/routes/app_routes.dart';
import 'screens/settings_screen.dart';

/// MEMBER 3
final Map<String, WidgetBuilder> settingsRoutes = {
  AppRoutes.settings: (_) => const SettingsScreen(),
};
