import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/core/utils/app_navigator.dart';
import 'package:mugut_gelsin/providers/cart_provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:provider/provider.dart';

/// Persistent bottom checkout bar shown whenever the cart has items.
/// Styled after CartPage's bottom summary bar with Android/iOS safe bottom inset
/// so system navigation bars never obscure the action button.
class FloatingCartBar extends StatelessWidget {
  const FloatingCartBar({super.key});

  void _openCart(BuildContext context) {
    AppNavigator.openCart(context);
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    if (cart.items.isEmpty) return const SizedBox.shrink();

    final lang = context.watch<LanguageProvider>().selectedLang;
    final int totalCount = cart.items.fold<int>(0, (sum, item) => sum + item.quantity);
    final double totalPrice = cart.totalPrice;
    final String priceStr = totalPrice % 1 == 0 ? totalPrice.toInt().toString() : totalPrice.toStringAsFixed(2);
    final String restaurantName = (cart.restaurantName ?? '').trim();

    final String buttonLabel = lang == 'RU'
        ? 'ПЕРЕЙТИ В КОРЗИНУ'
        : (lang == 'TR' ? 'SEPETE GİT' : 'SEBEDE GIT');
    final String countSuffix = lang == 'RU' ? 'товар(ов)' : (lang == 'TR' ? 'ürün' : 'haryt');
    final String cartTitle = restaurantName.isNotEmpty
        ? "$totalCount $countSuffix • $restaurantName"
        : "$totalCount $countSuffix";

    final mq = MediaQuery.of(context);
    final double systemBottom = [
      mq.padding.bottom,
      mq.viewPadding.bottom,
    ].reduce(math.max);
    // Guarantee clearance above Android 3-button / gesture nav bars and iOS home indicator
    final double bottomPad = systemBottom > 0 ? (systemBottom + 26.0) : 48.0;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          top: BorderSide(color: Color(0xFFE5E7EB), width: 1.0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(18, 10, 18, bottomPad),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF531ABF).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.shopping_bag_outlined,
                      color: Color(0xFF531ABF),
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      cartTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.nunito(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF475569),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    "$priceStr TMT",
                    style: GoogleFonts.nunito(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF531ABF),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () => _openCart(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFD500),
                    foregroundColor: const Color(0xFF130A2A),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        buttonLabel,
                        style: GoogleFonts.nunito(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF130A2A),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 20,
                        color: Color(0xFF130A2A),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
