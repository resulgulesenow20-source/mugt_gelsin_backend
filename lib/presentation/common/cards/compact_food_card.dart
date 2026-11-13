import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/providers/cart_provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:mugut_gelsin/presentation/common/widgets/hover_wrapper.dart';
import 'package:mugut_gelsin/widgets/cart_dialogs.dart';

class CompactFoodCard extends StatefulWidget {
  final Food food;
  final String? restaurantId;
  final String? restaurantName;
  final double? minOrderAmount;
  final double? deliveryFee;
  final bool restaurantIsOpen;
  final VoidCallback? onTap;

  const CompactFoodCard({
    super.key,
    required this.food,
    this.restaurantId,
    this.restaurantName,
    this.minOrderAmount,
    this.deliveryFee,
    this.restaurantIsOpen = true,
    this.onTap,
  });

  @override
  State<CompactFoodCard> createState() => _CompactFoodCardState();
}

class _CompactFoodCardState extends State<CompactFoodCard> {
  final GlobalKey _imageKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);
    final food = widget.food;
    final restaurantId = widget.restaurantId;
    final restaurantName = widget.restaurantName;
    final minOrderAmount = widget.minOrderAmount;
    final deliveryFee = widget.deliveryFee;
    final restaurantIsOpen = widget.restaurantIsOpen;
    final onTap = widget.onTap;

    return HoverWrapper(
      child: Container(
        width: 148,
        height: 206,
        margin: const EdgeInsets.only(right: 10, bottom: 4, top: 2),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFFF1F5F9),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Food Image Container with full-bleed cover (no white borders)
                      Container(
                        height: 112,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.25),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                          border: Border(
                            bottom: BorderSide(
                              color: Colors.black.withValues(alpha: 0.05),
                              width: 0.8,
                            ),
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      SizedBox(
                        key: _imageKey,
                        width: double.infinity,
                        height: 112,
                        child: Builder(
                          builder: (context) {
                            final imgWidget = food.imageUrl.startsWith('http')
                                ? (kIsWeb
                                    ? Image.network(
                                        food.imageUrl,
                                        width: double.infinity,
                                        height: 112,
                                        fit: BoxFit.cover,
                                        alignment: Alignment.center,
                                        loadingBuilder: (context, child, progress) {
                                          if (progress == null) return child;
                                          return Container(
                                            color: Colors.white,
                                            child: const Center(
                                              child: SizedBox(
                                                width: 16,
                                                height: 16,
                                                child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D3EBC)),
                                              ),
                                            ),
                                          );
                                        },
                                        errorBuilder: (context, error, stackTrace) => Container(
                                          color: Colors.white,
                                          child: const Center(
                                            child: Icon(
                                              Icons.fastfood_rounded,
                                              color: Color(0xFFE2E8F0),
                                              size: 28,
                                            ),
                                          ),
                                        ),
                                      )
                                    : CachedNetworkImage(
                                        imageUrl: food.imageUrl,
                                        width: double.infinity,
                                        height: 112,
                                        fit: BoxFit.cover,
                                        alignment: Alignment.center,
                                        memCacheWidth: 250,
                                        memCacheHeight: 200,
                                        placeholder: (context, url) => Container(
                                          color: Colors.white,
                                          child: const Center(
                                            child: SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D3EBC)),
                                            ),
                                          ),
                                        ),
                                        errorWidget: (context, url, error) => Container(
                                          color: Colors.white,
                                          child: const Center(
                                            child: Icon(
                                              Icons.fastfood_rounded,
                                              color: Color(0xFFE2E8F0),
                                              size: 28,
                                            ),
                                          ),
                                        ),
                                      ))
                                : Image.asset(
                                    food.imageUrl,
                                    width: double.infinity,
                                    height: 112,
                                    fit: BoxFit.cover,
                                    alignment: Alignment.center,
                                    cacheWidth: kIsWeb ? null : 250,
                                    cacheHeight: kIsWeb ? null : 200,
                                    errorBuilder: (context, error, stackTrace) => Container(
                                      color: Colors.white,
                                      child: const Center(
                                        child: Icon(
                                          Icons.fastfood_rounded,
                                          color: Color(0xFFE2E8F0),
                                          size: 28,
                                        ),
                                      ),
                                    ),
                                  );

                            if (restaurantIsOpen) {
                              return imgWidget;
                            } else {
                              return Opacity(
                                opacity: 0.55,
                                child: imgWidget,
                              );
                            }
                          },
                        ),
                      ),
                      // 🏷️ İndirim Rozeti (-%25 vb.)
                      if (food.oldPrice != null && food.oldPrice! > food.price) ...[
                        Positioned(
                          top: 7,
                          left: 7,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFE11D48), Color(0xFFBE123C)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(6),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFE11D48).withValues(alpha: 0.4),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1.5),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.bolt_rounded, size: 10, color: Colors.white),
                                const SizedBox(width: 1),
                                Text(
                                  "-%${(((food.oldPrice! - food.price) / food.oldPrice!) * 100).round()}",
                                  style: GoogleFonts.nunito(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 10,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // 2. Card Details & Bottom-Aligned Action Area
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 7, 10, 9),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Food Title
                        Text(
                          food.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.nunito(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                            color: const Color(0xFF0F172A),
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 2),

                        // Subtitle / Restaurant Name
                        Text(
                          restaurantName ?? (food.description.isNotEmpty ? food.description : "Gelsin"),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.nunito(
                            color: const Color(0xFF334155),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        const Spacer(),

                        // Price & + Goş Button Row (at the bottom)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Price
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (food.oldPrice != null && food.oldPrice! > food.price)
                                    Text(
                                      "${food.oldPrice!.toInt()} TMT",
                                      style: GoogleFonts.nunito(
                                        decoration: TextDecoration.lineThrough,
                                        decorationColor: const Color(0xFF94A3B8),
                                        color: const Color(0xFF64748B),
                                        fontSize: 10.0,
                                        height: 1.1,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  Text(
                                    "${food.price.toStringAsFixed(food.price % 1 == 0 ? 0 : 2)} TMT",
                                    style: GoogleFonts.nunito(
                                      color: (food.oldPrice != null && food.oldPrice! > food.price)
                                          ? const Color(0xFFE11D48)
                                          : const Color(0xFF5D3EBC),
                                      fontWeight: FontWeight.w900,
                                      fontSize: (food.oldPrice != null && food.oldPrice! > food.price) ? 15.5 : 13.5,
                                      height: 1.1,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 4),

                            // Vibrant Purple + Goş Button
                            GestureDetector(
                            onTap: () {
                              if (!restaurantIsOpen) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(langProvider.get('shop_closed_warning')),
                                    backgroundColor: AppColors.error,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                                return;
                              }

                              final cartProvider = context.read<CartProvider>();
                              if (cartProvider.canAddToCart(restaurantId)) {
                                cartProvider.addToCart(
                                  food,
                                  restaurantId: restaurantId,
                                  restaurantName: restaurantName,
                                  minOrderAmount: minOrderAmount,
                                  deliveryFee: deliveryFee,
                                );

                                final navProvider = context.read<NavigationProvider>();
                                if (navProvider.runAddToCartAnimation != null) {
                                  navProvider.runAddToCartAnimation!(_imageKey);
                                }
                              } else {
                                CartDialogs.showDifferentRestaurantDialog(
                                  context: context,
                                  food: food,
                                  restaurantId: restaurantId,
                                  restaurantName: restaurantName,
                                  minOrderAmount: minOrderAmount,
                                  deliveryFee: deliveryFee,
                                  onSuccess: () {
                                    final navProvider = context.read<NavigationProvider>();
                                    if (navProvider.runAddToCartAnimation != null) {
                                      navProvider.runAddToCartAnimation!(_imageKey);
                                    }
                                  },
                                );
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: restaurantIsOpen ? const Color(0xFF5D3EBC) : Colors.grey.shade400,
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: restaurantIsOpen
                                    ? [
                                        BoxShadow(
                                          color: const Color(0xFF5D3EBC).withValues(alpha: 0.28),
                                          blurRadius: 5,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Icon(
                                restaurantIsOpen ? Icons.add_rounded : Icons.lock_outline,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
}
