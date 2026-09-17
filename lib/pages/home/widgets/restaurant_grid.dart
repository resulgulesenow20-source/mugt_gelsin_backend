import 'package:flutter/material.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/models/campaign_model.dart';
import 'package:mugut_gelsin/pages/restaurant/restaurant_detail_page.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/cart_provider.dart';
import 'package:mugut_gelsin/widgets/cart_dialogs.dart';

class RestaurantGrid extends StatelessWidget {
  final List<Restaurant> restaurants;
  final List<Campaign> campaigns;

  const RestaurantGrid({
    super.key, 
    required this.restaurants,
    this.campaigns = const [],
  });

  @override
  Widget build(BuildContext context) {
    if (restaurants.isEmpty) {
      return const SizedBox();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        children: restaurants.map((res) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14.0),
            child: _RestaurantListTile(res: res, campaigns: campaigns),
          );
        }).toList(),
      ),
    );
  }
}

class _RestaurantListTile extends StatelessWidget {
  final Restaurant res;
  final List<Campaign> campaigns;

  const _RestaurantListTile({required this.res, this.campaigns = const []});

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);
    final isRu = langProvider.selectedLang == 'RU';

    // 1. Featured Food / Menu Item from restaurant
    Food? featuredFood;
    if (res.menu.isNotEmpty) {
      // Find campaign food or first food
      featuredFood = res.menu.firstWhere(
        (f) => f.isCampaign && f.oldPrice != null && f.oldPrice! > f.price,
        orElse: () => res.menu.firstWhere(
          (f) => f.isCampaign || f.isDailyOffer,
          orElse: () => res.menu.first,
        ),
      );
    }

    // Food image fallback to restaurant image
    final String foodImageUrl = (featuredFood?.imageUrl.isNotEmpty == true) 
        ? featuredFood!.imageUrl 
        : res.imageUrl;

    // Badge text calculation (e.g. -40%, 1+1 Hediye, -35%)
    String badgeText = "";
    if (featuredFood != null && featuredFood.oldPrice != null && featuredFood.oldPrice! > featuredFood.price) {
      final discountPercent = ((featuredFood.oldPrice! - featuredFood.price) / featuredFood.oldPrice! * 100).round();
      badgeText = "-$discountPercent%";
    } else {
      final resCampaigns = campaigns.where((c) => c.shopId == res.id || c.shopId == res.docId).toList();
      if (resCampaigns.isNotEmpty) {
        badgeText = resCampaigns.first.title;
      } else {
        final hash = res.id.hashCode.abs() % 3;
        if (hash == 0) {
          badgeText = "-40%";
        } else if (hash == 1) {
          badgeText = isRu ? "1+1 Подарок" : "1+1 Sowgat";
        } else {
          badgeText = "-35%";
        }
      }
    }

    // Food / Menu Title
    final String foodTitle = featuredFood?.name ?? (isRu ? "Специальное меню ${res.name}" : "${res.name} Ýörite Menýu");

    // Pricing
    double currentPrice = featuredFood?.price ?? (res.minOrderAmount > 0 ? res.minOrderAmount : 45.0);
    double? oldPrice = featuredFood?.oldPrice;
    if (oldPrice == null || oldPrice <= currentPrice) {
      if (badgeText.contains("-40%")) {
        oldPrice = (currentPrice / 0.6).roundToDouble();
      } else if (badgeText.contains("-35%")) {
        oldPrice = (currentPrice / 0.65).roundToDouble();
      } else if (badgeText.contains("1+1")) {
        oldPrice = currentPrice * 2;
      }
    }

    // Review Count String
    final int reviewCountNum = 800 + (res.id.hashCode.abs() % 1600);
    final String reviewCountStr = reviewCountNum >= 1000 
        ? "${(reviewCountNum / 1000).toStringAsFixed(1)}k" 
        : "$reviewCountNum";

    final String buttonText = isRu ? "+ В корзину" : "+ Sebede goş";

    final String deliverySubtext = isRu ? "Бесплатная Доставка" : "Mugt Eltip Bermek";

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => RestaurantDetailPage(restaurant: res),
              ),
            );
          },
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 📸 LEFT SIDE: Food Image with Badge + Restaurant Branding Underneath
                SizedBox(
                  width: 128,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Image with Badge
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              height: 108,
                              width: 128,
                              color: const Color(0xFFF8FAFC),
                              child: Image.network(
                                foodImageUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Container(
                                  color: const Color(0xFFF1F5F9),
                                  child: const Center(
                                    child: Icon(Icons.fastfood_rounded, color: Color(0xFF94A3B8), size: 36),
                                  ),
                                ),
                                loadingBuilder: (context, child, loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  return Container(
                                    color: const Color(0xFFF8FAFC),
                                    child: const Center(
                                      child: SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFFFC20E)),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          // Amber / Golden Yellow Badge on top left
                          if (badgeText.isNotEmpty)
                            Positioned(
                              top: 6,
                              left: 6,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFC20E),
                                  borderRadius: BorderRadius.circular(8),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.12),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  badgeText,
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color: const Color(0xFF1E1E1E),
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      
                      const SizedBox(height: 8),

                      // Circular Logo + Restaurant Name
                      Row(
                        children: [
                          Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
                              color: const Color(0xFFF1F5F9),
                            ),
                            child: ClipOval(
                              child: res.imageUrl.startsWith('http')
                                  ? Image.network(
                                      res.imageUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) => const Icon(
                                        Icons.storefront_rounded,
                                        size: 12,
                                        color: Color(0xFF64748B),
                                      ),
                                    )
                                  : Image.asset(
                                      res.imageUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) => const Icon(
                                        Icons.storefront_rounded,
                                        size: 12,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              res.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF1E293B),
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 12),

                // 📝 RIGHT SIDE: Title, Rating, Delivery & Price + Button
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Menu / Food Title
                          Text(
                            foodTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF0F172A),
                              letterSpacing: -0.3,
                              height: 1.25,
                            ),
                          ),

                          const SizedBox(height: 5),

                          // Rating & Delivery Info (⭐ 4.8 (2.1k) | 🛵 20-30 dk)
                          Row(
                            children: [
                              const Icon(Icons.star_rounded, color: Color(0xFFFFB800), size: 16),
                              const SizedBox(width: 2),
                              Text(
                                "${res.rating} ($reviewCountStr)",
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF334155),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                "|",
                                style: TextStyle(color: Colors.grey.shade300, fontSize: 12),
                              ),
                              const SizedBox(width: 6),
                              const Icon(Icons.two_wheeler_rounded, color: Color(0xFFD97706), size: 15),
                              const SizedBox(width: 3),
                              Text(
                                res.deliveryTime.isNotEmpty ? res.deliveryTime : "20-30 dk",
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: const Color(0xFF475569),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 4),

                          // Delivery Subtext ("Ücretsiz Teslimat" / "Mugt Eltip Bermek")
                          Text(
                            deliverySubtext,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      // Bottom Row: Price & + Sepete Ekle Button
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          // Price Block
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (oldPrice != null && oldPrice > currentPrice)
                                Text(
                                  "${oldPrice.toStringAsFixed(oldPrice % 1 == 0 ? 0 : 1)} TMT",
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF94A3B8),
                                    decoration: TextDecoration.lineThrough,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              Text(
                                "${currentPrice.toStringAsFixed(currentPrice % 1 == 0 ? 0 : 1)} TMT",
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: const Color(0xFF0F172A),
                                  letterSpacing: -0.4,
                                ),
                              ),
                            ],
                          ),

                          // Amber/Yellow "+ Sepete Ekle" / "+ Sebede goş" Button
                          GestureDetector(
                            onTap: () {
                              if (!res.isOpen) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(isRu ? "Ресторан сейчас закрыт" : "Restoran häzirki wagtda ýapyk"),
                                    backgroundColor: AppColors.error,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                                return;
                              }

                              final itemToAdd = featuredFood ?? Food(
                                id: "${res.id}_featured",
                                name: foodTitle,
                                description: res.category,
                                price: currentPrice,
                                imageUrl: foodImageUrl,
                                isCampaign: true,
                                oldPrice: oldPrice,
                              );

                              final cartProvider = context.read<CartProvider>();
                              if (cartProvider.canAddToCart(res.id)) {
                                cartProvider.addToCart(
                                  itemToAdd,
                                  restaurantId: res.id,
                                  restaurantName: res.name,
                                  minOrderAmount: res.minOrderAmount,
                                  deliveryFee: 0.0,
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(isRu ? "Добавлено в корзину!" : "Sebede goşuldy!"),
                                    duration: const Duration(seconds: 1),
                                    behavior: SnackBarBehavior.floating,
                                    backgroundColor: const Color(0xFF1E0A45),
                                  ),
                                );
                              } else {
                                CartDialogs.showDifferentRestaurantDialog(
                                  context: context,
                                  food: itemToAdd,
                                  restaurantId: res.id,
                                  restaurantName: res.name,
                                  minOrderAmount: res.minOrderAmount,
                                  deliveryFee: 0.0,
                                  onSuccess: () {},
                                );
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFBF00),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFFFBF00).withValues(alpha: 0.35),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Text(
                                buttonText,
                                style: GoogleFonts.inter(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF1E1E1E),
                                  letterSpacing: -0.2,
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
