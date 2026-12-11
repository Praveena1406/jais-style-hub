import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'providers/notification_provider.dart';

/// MEMBER 3
final List<SingleChildWidget> notificationsProviders = [
  ChangeNotifierProvider(create: (_) => NotificationProvider()),
];
