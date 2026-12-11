import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class LocalNotificationService {
  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> initialize() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android || _ready) return;
    try {
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const settings = InitializationSettings(android: android);
      await _plugin.initialize(settings);
      const channel = AndroidNotificationChannel(
        'jsh_alerts',
        'Jai’s Style Hub alerts',
        description: 'Low stock and shop alerts',
        importance: Importance.high,
      );
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(channel);
      await androidPlugin?.requestNotificationsPermission();
      _ready = true;
    } catch (error) {
      debugPrint('Local notification initialization failed: $error');
    }
  }

  static Future<void> show(String title, String body, int id) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    await initialize();
    if (!_ready) return;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'jsh_alerts',
        'Jai’s Style Hub alerts',
        channelDescription: 'Low stock and shop alerts',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
    );
    try {
      await _plugin.show(id, title, body, details);
    } catch (error) {
      debugPrint('Unable to show local notification: $error');
    }
  }
}
