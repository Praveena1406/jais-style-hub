import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'core/routes/app_router.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'features/products/products_providers.dart';
import 'features/billing/billing_providers.dart';
import 'features/birthdays/birthdays_providers.dart';
import 'features/notifications/notifications_providers.dart';
import 'features/notifications/services/local_notification_service.dart';

// CORE - do not edit. Each member registers providers/routes inside their own feature folder.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalNotificationService.initialize();
  final List<SingleChildWidget> providers = [
    ...productsProviders,       // Member 1
    ...billingProviders,        // Member 2
    ...birthdaysProviders,      // Member 3
    ...notificationsProviders,  // Member 3
  ];
  runApp(MultiProvider(providers: providers, child: const JaisApp()));
}

class JaisApp extends StatelessWidget {
  const JaisApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: "Jai's Style Hub",
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        locale: const Locale('en', 'GB'),
        supportedLocales: const [Locale('en', 'GB')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        initialRoute: AppRoutes.splash,
        routes: appRoutes,
      );
}
