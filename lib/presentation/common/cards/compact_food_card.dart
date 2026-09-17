import 'package:flutter/material.dart';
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

    final quickAddText = langProvider.translate('quick_add');

    return HoverWrapper(
      child: Container(
        width: 148,
        margin: const EdgeInsets.only(right: 10, bottom: 4, top: 2),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.04),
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
              mainAxisSize: MainAxisSize.min,
              children: [
                // 1. Food Image Container with uniform aspect ratio & scale
                Container(
                  height: 90,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                    border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0), width: 0.8)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(6.0),
                      child: SizedBox(
                        key: _imageKey,
                        child: restaurantIsOpen
                            ? Image.network(
                                food.imageUrl,
                                fit: BoxFit.contain,
                                alignment: Alignment.center,
                                errorBuilder: (context, error, stackTrace) => const Icon(
                                  Icons.fastfood_rounded,
                                  color: Color(0xFF5D3EBC),
                                  size: 28,
                                ),
                                loadingBuilder: (context, child, loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  return const Center(
                                    child: SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D3EBC)),
                                    ),
                                  );
                                },
                              )
                            : ColorFiltered(
                                colorFilter: const ColorFilter.matrix(<double>[
                                  0.2126, 0.7152, 0.0722, 0, 0,
                                  0.2126, 0.7152, 0.0722, 0, 0,
                                  0.2126, 0.7152, 0.0722, 0, 0,
                                  0,      0,      0,      1, 0,
                                ]),
                                child: Opacity(
                                  opacity: 0.6,
                                  child: Image.network(
                                    food.imageUrl,
                                    fit: BoxFit.contain,
                                    alignment: Alignment.center,
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),
                ),

                // 2. Card Details & Bottom-Aligned Action Area
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Food Title
                      Text(
                        food.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                          color: const Color(0xFF1E293B),
                          letterSpacing: -0.1,
                        ),
                      ),
                      const SizedBox(height: 2),

                      // Subtitle / Restaurant Name
                      Text(
                        restaurantName ?? (food.description.isNotEmpty ? food.description : "Mugt Gelsin"),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          color: const Color(0xFF94A3B8),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 6),

                      // Price & + Goş Button Row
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
                                    style: GoogleFonts.inter(
                                      decoration: TextDecoration.lineThrough,
                                      color: Colors.grey.shade400,
                                      fontSize: 9.0,
                                      height: 1.0,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                Text(
                                  "${food.price.toStringAsFixed(food.price % 1 == 0 ? 0 : 2)} TMT",
                                  style: GoogleFonts.inter(
                                    color: const Color(0xFF0F172A),
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                    height: 1.1,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 4),

                          // Dark Navy/Purple + Goş Button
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
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: restaurantIsOpen ? const Color(0xFF1E0A45) : Colors.grey.shade400,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.12),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                              child: Text(
                                quickAddText,
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11.5,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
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
