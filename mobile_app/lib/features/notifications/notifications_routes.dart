import 'package:flutter/material.dart';
import '../../core/routes/app_routes.dart';
import 'screens/notification_list_screen.dart';

/// MEMBER 3
final Map<String, WidgetBuilder> notificationsRoutes = {
  AppRoutes.notifications: (_) => const NotificationListScreen(),
};
