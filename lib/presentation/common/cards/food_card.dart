import 'package:flutter/material.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/providers/cart_provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/presentation/common/widgets/hover_wrapper.dart';
import 'package:mugut_gelsin/pages/restaurant/food_detail_page.dart';
import 'package:mugut_gelsin/widgets/cart_dialogs.dart';

class FoodCard extends StatelessWidget {
  final Food food;
  final String? restaurantId;
  final String? restaurantName;
  final double? minOrderAmount;
  final double? deliveryFee;
  final bool restaurantIsOpen;
  final String? deliveryTime;
  final VoidCallback? onTap;

  final GlobalKey _imageKey = GlobalKey();

  FoodCard({
    super.key, 
    required this.food,
    this.restaurantId,
    this.restaurantName,
    this.minOrderAmount,
    this.deliveryFee,
    this.restaurantIsOpen = true,
    this.deliveryTime,
    this.onTap,
  });

  Widget _buildSmartImage(String url) {
    final imageWidget = (url.startsWith('https') || url.startsWith('http'))
        ? Image.network(
            url,
            width: 78,
            height: 78,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            errorBuilder: (context, error, stackTrace) => _errorWidget(),
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return Container(
                width: 78,
                height: 78,
                color: const Color(0xFFF8FAFC),
                child: const Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2B0F6B)),
                  ),
                ),
              );
            },
          )
        : Image.asset(
            url,
            width: 78,
            height: 78,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            errorBuilder: (context, error, stackTrace) => _errorWidget(),
          );

    if (restaurantIsOpen) {
      return imageWidget;
    } else {
      return ColorFiltered(
        colorFilter: const ColorFilter.matrix(<double>[
          0.2126, 0.7152, 0.0722, 0, 0,
          0.2126, 0.7152, 0.0722, 0, 0,
          0.2126, 0.7152, 0.0722, 0, 0,
          0,      0,      0,      1, 0,
        ]),
        child: Opacity(
          opacity: 0.6,
          child: imageWidget,
        ),
      );
    }
  }

  Widget _errorWidget() {
    return Container(
      width: 78,
      height: 78,
      color: const Color(0xFFF8FAFC),
      child: const Icon(Icons.fastfood_rounded, color: Color(0xFF5D3EBC), size: 24),
    );
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);

    return HoverWrapper(
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF1F5F9), width: 1.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap ?? () {
                Navigator.of(context, rootNavigator: true).push(
                  MaterialPageRoute(
                    builder: (context) => FoodDetailPage(
                      food: food,
                      restaurantId: restaurantId,
                      restaurantName: restaurantName,
                      minOrderAmount: minOrderAmount,
                      deliveryFee: deliveryFee,
                      restaurantIsOpen: restaurantIsOpen,
                      deliveryTime: deliveryTime,
                    ),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Image (78x78 px, 12px corner radius)
                    Hero(
                      tag: 'food_${food.id}_$restaurantId',
                      child: Container(
                        key: _imageKey,
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: _buildSmartImage(food.imageUrl),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Details
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (food.isCampaign)
                            Container(
                              margin: const EdgeInsets.only(bottom: 2),
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3E8FF),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.local_fire_department, size: 10, color: Color(0xFF2B0F6B)),
                                  const SizedBox(width: 2),
                                  Text(
                                    langProvider.selectedLang == 'RU' ? "Популярное" : "Meşhur",
                                    style: GoogleFonts.inter(
                                      color: const Color(0xFF2B0F6B),
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (restaurantName != null) ...[
                            Text(
                              restaurantName!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                color: Colors.grey.shade500,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 1),
                          ],
                          Text(
                            food.name,
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: const Color(0xFF130A2A),
                              letterSpacing: -0.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (food.description.isNotEmpty) ...[
                            const SizedBox(height: 1),
                            Text(
                              food.description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                color: Colors.grey.shade500,
                                height: 1.15,
                                fontWeight: FontWeight.w400,
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              const Icon(Icons.access_time_rounded, size: 11, color: Colors.grey),
                              const SizedBox(width: 3),
                              Text(
                                langProvider.selectedLang == 'RU' ? "30-40 мин" : "30-40 min",
                                style: GoogleFonts.inter(fontSize: 10, color: Colors.grey.shade600, fontWeight: FontWeight.w500),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 4),
                                child: Text("•", style: TextStyle(color: Colors.grey, fontSize: 10)),
                              ),
                              const Icon(Icons.local_fire_department_outlined, size: 11, color: Colors.grey),
                              const SizedBox(width: 3),
                              Text(
                                "425 kcal",
                                style: GoogleFonts.inter(fontSize: 10, color: Colors.grey.shade600, fontWeight: FontWeight.w500),
                              ),
                              const Spacer(),
                              if (food.isCampaign && food.oldPrice != null && food.oldPrice! > food.price)
                                Padding(
                                  padding: const EdgeInsets.only(right: 5),
                                  child: Text(
                                    "${food.oldPrice}",
                                    style: GoogleFonts.inter(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.grey,
                                      decoration: TextDecoration.lineThrough,
                                    ),
                                  ),
                                ),
                              Text(
                                "${food.price} TMT",
                                style: GoogleFonts.inter(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w900,
                                  color: const Color(0xFF2B0F6B),
                                ),
                              ),
                              const SizedBox(width: 8),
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
                                  padding: const EdgeInsets.all(4.5),
                                  decoration: BoxDecoration(
                                    color: restaurantIsOpen ? const Color(0xFF2B0F6B) : Colors.grey.shade400,
                                    borderRadius: BorderRadius.circular(7),
                                    boxShadow: restaurantIsOpen ? [
                                      BoxShadow(
                                        color: const Color(0xFF2B0F6B).withValues(alpha: 0.25),
                                        blurRadius: 5,
                                        offset: const Offset(0, 2),
                                      ),
                                    ] : null,
                                  ),
                                  child: Icon(
                                    restaurantIsOpen ? Icons.add_rounded : Icons.lock_outline,
                                    color: Colors.white,
                                    size: 15,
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
        ),
      ),
    );
  }
}
