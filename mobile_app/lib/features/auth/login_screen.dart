import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/shop_info.dart';
import '../../core/network/api_client.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _user = TextEditingController();
  final _pass = TextEditingController();
  bool _loading = false, _hidePassword = true;
  String? _error;

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_loading || !_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ApiClient.instance.post('/auth/login',
          body: {'username': _user.text.trim(), 'password': _pass.text});
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(ApiClient.tokenKey, data['token']);
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, AppRoutes.home);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Unable to log in. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.cream,
        body: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 820) {
              return Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/login_background.png',
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.burgundy.withOpacity(.12),
                    ),
                  ),
                  SafeArea(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(28),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1000),
                          child: Container(
                            padding: const EdgeInsets.all(28),
                            decoration: BoxDecoration(
                              color: AppColors.cream.withOpacity(.94),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(
                                color: AppColors.gold.withOpacity(.75),
                                width: 1.4,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.burgundy.withOpacity(.22),
                                  blurRadius: 34,
                                  offset: const Offset(0, 16),
                                ),
                              ],
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    child: _brandHeader(),
                                  ),
                                ),
                                Container(
                                  width: 1,
                                  height: 390,
                                  color: AppColors.gold.withOpacity(.45),
                                ),
                                const SizedBox(width: 28),
                                Expanded(
                                  child: Center(child: _loginCard()),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }

            return Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/images/login_background.png',
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.cream.withOpacity(.02),
                        AppColors.cream.withOpacity(.02),
                        AppColors.cream.withOpacity(.25),
                      ],
                      stops: const [0, .55, 1],
                    ),
                  ),
                ),
                SafeArea(
                  child: Align(
                    alignment: Alignment.center,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(22, 16, 22, 20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _brandHeader(),
                          const SizedBox(height: 18),
                          _loginCard(),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      );

  Widget _brandHeader() => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 86,
              height: 86,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: AppColors.cream,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.gold, width: 1.8),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.burgundy.withOpacity(.16),
                    blurRadius: 16,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/login_logo_woman.png',
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: 176,
              height: 1.5,
              color: AppColors.gold.withOpacity(.8),
            ),
            const SizedBox(height: 16),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                ShopInfo.name.replaceAll("'", '’'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'serif',
                  fontSize: 35,
                  height: 1.05,
                  fontWeight: FontWeight.w700,
                  color: AppColors.burgundy,
                ),
              ),
            ),
            const SizedBox(height: 11),
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 1.5,
                    color: AppColors.gold.withOpacity(.8),
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(child: Text(
                  ShopInfo.tagline.replaceAll("'", '’'),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.gold,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                )),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    height: 1.5,
                    color: AppColors.gold.withOpacity(.8),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 13),
            Text(
              ShopInfo.slogan.toUpperCase(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.burgundy,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                letterSpacing: 3.3,
              ),
            ),
          ],
        ),
      );

  Widget _loginCard() => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(.94),
            borderRadius: BorderRadius.circular(34),
            border: Border.all(color: AppColors.gold.withOpacity(.55)),
            boxShadow: [
              BoxShadow(
                color: AppColors.burgundy.withOpacity(.14),
                blurRadius: 26,
                offset: const Offset(0, 11),
              ),
            ],
          ),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Admin Login',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                    color: AppColors.burgundy,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Sign in to manage your shop',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54, fontSize: 15),
                ),
                const SizedBox(height: 18),
                TextFormField(
                  controller: _user,
                  textInputAction: TextInputAction.next,
                  decoration: _fieldDecoration(
                    hint: 'Username',
                    icon: Icons.person_outline_rounded,
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Enter username'
                      : null,
                ),
                const SizedBox(height: 11),
                TextFormField(
                  controller: _pass,
                  obscureText: _hidePassword,
                  onFieldSubmitted: (_) => _login(),
                  decoration: _fieldDecoration(
                    hint: 'Password',
                    icon: Icons.lock_outline_rounded,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _hidePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: AppColors.burgundy,
                      ),
                      onPressed: () =>
                          setState(() => _hidePassword = !_hidePassword),
                    ),
                  ),
                  validator: (v) => v == null || v.isEmpty
                      ? 'Enter password'
                      : null,
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 11),
                    child: Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.danger),
                    ),
                  ),
                const SizedBox(height: 17),
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.burgundy,
                      foregroundColor: Colors.white,
                      elevation: 7,
                      shadowColor: AppColors.burgundy.withOpacity(.32),
                      shape: const StadiumBorder(),
                    ),
                    child: _loading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'LOGIN',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: .6,
                                ),
                              ),
                              SizedBox(width: 12),
                              Icon(Icons.arrow_circle_right_outlined, size: 29),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  InputDecoration _fieldDecoration({
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(40),
      borderSide: const BorderSide(color: Color(0xFFF4D7D3)),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.black54, fontSize: 17),
      prefixIcon: Icon(icon, color: AppColors.burgundy, size: 25),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFFFFF7F5),
      contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
      enabledBorder: outline,
      border: outline,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(40),
        borderSide: const BorderSide(color: AppColors.burgundy, width: 1.5),
      ),
    );
  }
}
