import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'web_footer.dart';

// Only wide browser windows receive desktop chrome. Android keeps its UI.
class ResponsiveLayout extends StatelessWidget {
  const ResponsiveLayout({super.key, required this.child});
  final Widget child;
  static const double breakpoint = 1024;
  static bool desktop(double width) => kIsWeb && width >= breakpoint;

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb || _DesktopShellScope.of(context)) return child;
    return LayoutBuilder(builder: (context, constraints) {
      final wide = desktop(constraints.maxWidth);
      return Material(child: SafeArea(top: wide, bottom: wide, child: Column(children: [
        Expanded(key: const ValueKey('page-content'), child: SizedBox.expand(
          child: DesktopShellScope(child: child),
        )),
        if (wide) const WebFooter(),
      ])));
    });
  }
}

// Marks screens already inside the desktop header/footer to avoid duplication.
class DesktopShellScope extends StatelessWidget {
  const DesktopShellScope({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => _DesktopShellScope(child: child);
}
class _DesktopShellScope extends InheritedWidget {
  const _DesktopShellScope({required super.child});
  static bool of(BuildContext context) =>
    context.dependOnInheritedWidgetOfExactType<_DesktopShellScope>() != null;
  @override
  bool updateShouldNotify(_DesktopShellScope oldWidget) => false;
}
