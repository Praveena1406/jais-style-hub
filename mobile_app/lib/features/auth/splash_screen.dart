import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/network/api_client.dart';
import '../../core/routes/app_routes.dart';
import '../../core/widgets/state_views.dart';

/// CORE (pre-built). Sends the admin to login or home depending on the saved token.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final prefs = await SharedPreferences.getInstance();
    final hasToken = prefs.getString(ApiClient.tokenKey) != null;
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, hasToken ? AppRoutes.home : AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) => const Scaffold(body: LoadingView());
}
