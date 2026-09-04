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

    // Campaign Header Text (Matching Visual 2: "%20 Geri Ödeme (Cashback)" style)
    String topBadgeLine1;
    String topBadgeLine2;

    if (food.oldPrice != null && food.oldPrice! > food.price) {
      final discount = ((food.oldPrice! - food.price) / food.oldPrice! * 100).round();
      if (langProvider.selectedLang == 'TR') {
        topBadgeLine1 = "%$discount Geri Ödeme";
        topBadgeLine2 = "(Cashback)";
      } else if (langProvider.selectedLang == 'TM') {
        topBadgeLine1 = "%$discount Arzanlaşyk";
        topBadgeLine2 = "(Yza Gaýtaryş)";
      } else {
        topBadgeLine1 = "Кэшбэк $discount%";
        topBadgeLine2 = "(Возврат)";
      }
    } else if (food.isCampaign) {
      topBadgeLine1 = "%20 Geri Ödeme";
      topBadgeLine2 = "(Cashback)";
    } else if (food.price <= 15.0) {
      topBadgeLine1 = "Amatly Baha";
      topBadgeLine2 = "(Super Teklip)";
    } else {
      topBadgeLine1 = "%20 Geri Ödeme";
      topBadgeLine2 = "(Cashback)";
    }

    final quickAddText = langProvider.selectedLang == 'TR'
        ? "+ Ekle"
        : (langProvider.selectedLang == 'TM' ? "+ Goş" : "+ Добавить");

    return HoverWrapper(
      child: Container(
        width: 155,
        margin: const EdgeInsets.only(right: 14, bottom: 6, top: 2),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF1F5F9), width: 1.0),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2B0F6B).withValues(alpha: 0.07),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // 1. Food Image with Bottom Purple Cashback Badge (Flush at bottom edge of image)
                SizedBox(
                  height: 120,
                  child: Stack(
                    children: [
                      // Full Top Image with rounded top corners
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                        child: SizedBox(
                          key: _imageKey,
                          width: double.infinity,
                          height: 120,
                          child: restaurantIsOpen
                              ? Image.network(
                                  food.imageUrl,
                                  fit: BoxFit.cover,
                                  alignment: Alignment.center,
                                  errorBuilder: (context, error, stackTrace) => Container(
                                    color: const Color(0xFFF8FAFC),
                                    child: const Icon(Icons.fastfood_rounded, color: Color(0xFF5D3EBC), size: 28),
                                  ),
                                  loadingBuilder: (context, child, loadingProgress) {
                                    if (loadingProgress == null) return child;
                                    return Container(
                                      color: const Color(0xFFF8FAFC),
                                      child: const Center(
                                        child: SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D3EBC)),
                                        ),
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
                                      fit: BoxFit.cover,
                                      alignment: Alignment.center,
                                    ),
                                  ),
                                ),
                        ),
                      ),

                      // Purple Rounded Campaign Badge on the very bottom edge of Image
                      Positioned(
                        bottom: 0,
                        left: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF7C3AED), // Vibrant purple badge from Visual 2
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.25),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                          child: Text(
                            "$topBadgeLine1\n$topBadgeLine2",
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // 2. Card Details & Bottom-Aligned Action Area
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Food Title (e.g. Juicy Burger Combo / tamdyr somsa 2)
                      Text(
                        food.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w900,
                          fontSize: 13.5,
                          color: const Color(0xFF0F172A),
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),

                      // Subtitle / Restaurant Name or Description
                      Text(
                        restaurantName ?? (food.description.isNotEmpty ? food.description : "Mugt Gelsin"),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          color: const Color(0xFF94A3B8),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Price & + Ekle / + Goş Button Row (Bottom aligned)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Price (Ince / Açık Siyah)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (food.oldPrice != null && food.oldPrice! > food.price)
                                Text(
                                  "${food.oldPrice!.toInt()} TMT",
                                  style: GoogleFonts.inter(
                                    decoration: TextDecoration.lineThrough,
                                    color: Colors.grey.shade400,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              Text(
                                "${food.price.toStringAsFixed(food.price % 1 == 0 ? 0 : 2)} TMT",
                                style: GoogleFonts.inter(
                                  color: const Color(0xFF64748B), // Açık siyah / gri-siyah (soft slate black)
                                  fontWeight: FontWeight.w500, // İnce (slender font)
                                  fontSize: 13.0,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ],
                          ),

                          // Dark Navy/Purple + Ekle / + Goş Button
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
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: restaurantIsOpen ? const Color(0xFF1E0A45) : Colors.grey.shade400,
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.15),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Text(
                                quickAddText,
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w900,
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
