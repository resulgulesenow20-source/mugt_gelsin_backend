import 'package:flutter/material.dart';
import 'package:mugut_gelsin/pages/cart/cart_page.dart';

/// Shared navigation utilities that prevent duplicate route pushes,
/// stale deactivated-context SnackBar actions, and overlapping SnackBars
/// during transitions to CartPage.
class AppNavigator {
  static DateTime? _lastCartPushAt;

  /// Pushes [CartPage] onto the root navigator (full-screen above bottom tabs),
  /// hiding any active SnackBar first and debouncing rapid double-taps.
  static void openCart(
    BuildContext context, {
    NavigatorState? rootNavigator,
    ScaffoldMessengerState? messenger,
  }) {
    final now = DateTime.now();
    if (_lastCartPushAt != null &&
        now.difference(_lastCartPushAt!) < const Duration(milliseconds: 450)) {
      return;
    }

    final NavigatorState? nav = rootNavigator ??
        (context.mounted ? Navigator.of(context, rootNavigator: true) : null);
    if (nav == null || !nav.mounted) return;

    (messenger ?? (context.mounted ? ScaffoldMessenger.maybeOf(context) : null))
        ?.hideCurrentSnackBar();

    _lastCartPushAt = now;
    nav.push(
      MaterialPageRoute(
        settings: const RouteSettings(name: '/cart'),
        builder: (_) => const CartPage(),
      ),
    );
  }
}
