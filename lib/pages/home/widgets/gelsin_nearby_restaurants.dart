import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/pages/restaurant/restaurant_detail_page.dart';
import 'package:mugut_gelsin/pages/restaurant/all_restaurants_page.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:provider/provider.dart';

class GelsinNearbyRestaurants extends StatelessWidget {
  final List<Restaurant> restaurants;

  const GelsinNearbyRestaurants({
    super.key,
    required this.restaurants,
  });

  @override
  Widget build(BuildContext context) {
    if (restaurants.isEmpty) return const SizedBox.shrink();

    final sortedList = List<Restaurant>.from(restaurants)
      ..sort((a, b) {
        if (a.isOpen && !b.isOpen) return -1;
        if (!a.isOpen && b.isOpen) return 1;
        return 0;
      });

    final lang = context.watch<LanguageProvider>();
    final isRu = lang.selectedLang == 'RU';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header Row
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                isRu ? 'Популярные места поблизости' : 'Ýakyndaky meşhur ýerler',
                style: GoogleFonts.nunito(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF111827),
                  letterSpacing: -0.3,
                ),
              ),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AllRestaurantsPage(restaurants: sortedList),
                    ),
                  );
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isRu ? 'Все' : 'Ählisini gör',
                      style: GoogleFonts.nunito(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF5D3EBC),
                      ),
                    ),
                    const SizedBox(width: 3),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFF5D3EBC),
                      size: 18,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Horizontal Restaurant Cards List
        SizedBox(
          height: 195,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
            itemCount: sortedList.length,
            itemBuilder: (context, index) {
              final res = sortedList[index];
              return _buildRestaurantCard(context, res, isRu);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildRestaurantCard(BuildContext context, Restaurant res, bool isRu) {
    final rating = (res.reviewCount > 0 && res.rating.isNotEmpty && res.rating != '0' && res.rating != '0.0')
        ? res.rating
        : "0.0";
    final deliveryTime = Restaurant.formatDeliveryTime(res.deliveryTime, isRu ? 'RU' : 'TM');
    final deliveryFeeText = res.deliveryFee <= 0
        ? (isRu ? "Бесплатно" : "Mugt")
        : "${res.deliveryFee.toStringAsFixed(0)} TMT-dan";

    return Container(
      width: 170,
      margin: const EdgeInsets.only(right: 10),
      child: GestureDetector(
        onTap: () {
          Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute(
              builder: (context) => RestaurantDetailPage(restaurant: res),
            ),
          );
        },
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFECE7F6), width: 1),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2B0F6B).withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image with Overlays
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(17)),
                    child: SizedBox(
                      height: 100,
                      width: double.infinity,
                      child: kIsWeb && res.imageUrl.startsWith('http')
                          ? Image.network(
                              res.imageUrl,
                              fit: BoxFit.cover,
                              loadingBuilder: (context, child, progress) {
                                if (progress == null) return child;
                                return Container(
                                  color: Colors.white,
                                  child: const Center(
                                    child: SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D3EBC)),
                                    ),
                                  ),
                                );
                              },
                              errorBuilder: (_, __, ___) => _buildFallbackImage(),
                            )
                          : res.imageUrl.startsWith('http')
                              ? CachedNetworkImage(
                                  imageUrl: res.imageUrl,
                                  fit: BoxFit.cover,
                                  memCacheWidth: 400,
                                  memCacheHeight: 260,
                                  placeholder: (_, __) => Container(
                                    color: Colors.white,
                                    child: const Center(
                                      child: SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D3EBC)),
                                      ),
                                    ),
                                  ),
                                  errorWidget: (_, __, ___) => _buildFallbackImage(),
                                )
                              : res.imageUrl.trim().startsWith('assets/')
                                  ? Image.asset(
                                      res.imageUrl,
                                      fit: BoxFit.cover,
                                      cacheWidth: kIsWeb ? null : 400,
                                      cacheHeight: kIsWeb ? null : 260,
                                      errorBuilder: (_, __, ___) => _buildFallbackImage(),
                                    )
                                  : _buildFallbackImage(),
                    ),
                  ),
                  // Rating Pill (Top Right)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.68),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star_rounded, color: Color(0xFFFFD500), size: 14),
                          const SizedBox(width: 3),
                          Text(
                            rating,
                            style: GoogleFonts.nunito(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Delivery Time Pill (Bottom Left)
                  Positioned(
                    bottom: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.95),
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.08),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Text(
                        deliveryTime,
                        style: GoogleFonts.nunito(
                          color: const Color(0xFF1F2937),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  // Closed Badge
                  if (!res.isOpen)
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.4),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(17)),
                        ),
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.8),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.white24),
                            ),
                            child: Text(
                              isRu ? 'ЗАКРЫТО' : 'ÝAPYK',
                              style: GoogleFonts.nunito(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              // Details
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      res.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.nunito(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      res.category.isNotEmpty ? res.category : (isRu ? 'Кухня' : 'Tagamlar'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.delivery_dining_rounded,
                          color: Color(0xFF4B5563),
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          deliveryFeeText,
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF374151),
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
    );
  }

  Widget _buildFallbackImage() {
    return Container(
      color: Colors.white,
      child: const Center(
        child: Icon(Icons.restaurant_rounded, color: Color(0xFFE2E8F0), size: 36),
      ),
    );
  }
}
