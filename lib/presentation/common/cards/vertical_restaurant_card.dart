import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/address_provider.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart';
import 'package:mugut_gelsin/providers/region_provider.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/pages/restaurant/restaurant_detail_page.dart';
import 'package:mugut_gelsin/models/campaign_model.dart';
import 'package:mugut_gelsin/utils/distance_helper.dart';
import 'package:mugut_gelsin/presentation/common/widgets/restaurant_rating_text.dart';
import 'package:google_fonts/google_fonts.dart';

class VerticalRestaurantCard extends StatelessWidget {
  final Restaurant res;
  final List<Campaign> campaigns;
  final double? distance; // Mesafe bilgisini almak için

  const VerticalRestaurantCard({
    super.key,
    required this.res,
    this.campaigns = const [],
    this.distance,
  });

  @override
  Widget build(BuildContext context) {
    final langProvider = context.watch<LanguageProvider>();
    final isRu = langProvider.selectedLang == 'RU';

    final addressProvider = Provider.of<AddressProvider>(context);
    final defaultAddress = addressProvider.defaultAddress;

    final regionProvider = Provider.of<RegionProvider>(context);
    final userRegionOrCity = defaultAddress?.district.isNotEmpty == true
        ? defaultAddress!.district
        : (defaultAddress?.city.isNotEmpty == true
            ? defaultAddress!.city
            : (regionProvider.selectedGuestDistrict ?? regionProvider.selectedGuestRegion ?? 'Balkanabat'));

    final (double, double) userCoords;
    if (defaultAddress != null && defaultAddress.latitude != null && defaultAddress.longitude != null) {
      userCoords = (defaultAddress.latitude!, defaultAddress.longitude!);
    } else {
      userCoords = DistanceHelper.getCityCoordinates(userRegionOrCity);
    }

    final resCoords = res.latitude != null && res.longitude != null
        ? (res.latitude!, res.longitude!)
        : DistanceHelper.getCityCoordinates(res.city.isNotEmpty ? res.city : res.address);

    double actualDistance = distance ?? DistanceHelper.calculateShopDistance(
      userCoords.$1, 
      userCoords.$2, 
      resCoords.$1, 
      resCoords.$2,
      shopId: res.docId ?? res.id,
    );

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    String? currentRegion;
    String? currentDistrict;
    if (authProvider.isLoggedIn && defaultAddress != null) {
      currentRegion = defaultAddress.city;
      currentDistrict = defaultAddress.district;
    } else {
      currentRegion = regionProvider.selectedGuestRegion;
    }

    final activeZone = res.getActiveZone(
      defaultAddress?.latitude, 
      defaultAddress?.longitude, 
      userRegion: currentRegion, 
      userDistrict: currentDistrict,
    );

    double displayMinOrder = activeZone != null ? activeZone.minOrder : res.minOrderAmount;
    String displayDeliveryTime = Restaurant.formatDeliveryTime(
        activeZone != null && activeZone.deliveryTime.isNotEmpty
            ? activeZone.deliveryTime
            : res.deliveryTime,
        langProvider.selectedLang);

    final double effectiveFee = res.getEffectiveDeliveryFee(
      defaultAddress?.latitude, 
      defaultAddress?.longitude, 
      userRegion: currentRegion, 
      userDistrict: currentDistrict,
    );
    final List<String> tags = [];
    if (effectiveFee <= 0.0) {
      tags.add(isRu ? "Бесплатная доставка" : (langProvider.selectedLang == 'TR' ? "Ücretsiz Teslimat" : "Mugt eltip bermek"));
    }
    tags.addAll(campaigns.take(2).map((c) => c.title));
    if (tags.length < 2) {
      tags.add(isRu ? "Специально для вас - скидка 20%!" : "Size ýörite - %20 arzanladyş!");
      tags.add(isRu ? "Звездный ресторан" : "Ýyldyz restoran");
    }

    return GestureDetector(
      onTap: () {
        Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute(
            builder: (context) => RestaurantDetailPage(restaurant: res),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFFF1F5F9),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sol: Resim
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      children: [
                        kIsWeb && res.imageUrl.startsWith('http')
                            ? Image.network(
                                res.imageUrl,
                                width: 80,
                                height: 80,
                                fit: BoxFit.cover,
                                loadingBuilder: (context, child, progress) {
                                  if (progress == null) return child;
                                  return Container(
                                    width: 80,
                                    height: 80,
                                    color: Colors.white,
                                    child: const Center(
                                      child: SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                                      ),
                                    ),
                                  );
                                },
                                errorBuilder: (context, error, stackTrace) => Container(
                                  width: 80,
                                  height: 80,
                                  color: Colors.white,
                                  child: const Icon(Icons.restaurant, color: Color(0xFFE2E8F0)),
                                ),
                              )
                            : res.imageUrl.startsWith('http')
                                ? CachedNetworkImage(
                                    imageUrl: res.imageUrl,
                                    width: 80,
                                    height: 80,
                                    fit: BoxFit.cover,
                                    memCacheWidth: 160,
                                    memCacheHeight: 160,
                                    placeholder: (context, url) => Container(
                                      width: 80,
                                      height: 80,
                                      color: Colors.white,
                                      child: const Center(
                                        child: SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                                        ),
                                      ),
                                    ),
                                    errorWidget: (context, url, error) => Container(
                                      width: 80,
                                      height: 80,
                                      color: Colors.white,
                                      child: const Icon(Icons.restaurant, color: Color(0xFFE2E8F0)),
                                    ),
                                  )
                                : res.imageUrl.trim().startsWith('assets/')
                                    ? Image.asset(
                                        res.imageUrl,
                                        width: 80,
                                        height: 80,
                                        fit: BoxFit.cover,
                                        cacheWidth: kIsWeb ? null : 160,
                                        cacheHeight: kIsWeb ? null : 160,
                                        errorBuilder: (context, error, stackTrace) => Container(
                                          width: 80,
                                          height: 80,
                                          color: const Color(0xFFF8FAFC),
                                          child: const Icon(Icons.storefront_rounded, color: Color(0xFFCBD5E1)),
                                        ),
                                      )
                                    : Container(
                                        width: 80,
                                        height: 80,
                                        color: const Color(0xFFF8FAFC),
                                        child: const Icon(Icons.storefront_rounded, color: Color(0xFFCBD5E1)),
                                      ),
                        if (!res.isOpen)
                          Container(
                            width: 80,
                            height: 80,
                            color: Colors.black54,
                            alignment: Alignment.center,
                            child: Text(
                              isRu ? "ЗАКРЫТО" : "ÝAPYK",
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Sağ: Bilgiler
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Satır 1: İsim ve Yıldız
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                res.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: Colors.black87,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Row(
                              children: [
                                const Icon(Icons.star_rounded, color: Colors.orange, size: 16),
                                const SizedBox(width: 2),
                                RestaurantRatingText(
                                  restaurantId: res.id,
                                  docId: res.docId,
                                  rating: res.rating,
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        // Satır 2: Mesafe & Teslimat Süresi
                        Row(
                          children: [
                            Icon(Icons.location_on, color: Colors.grey.shade600, size: 14),
                            const SizedBox(width: 4),
                            Text(
                              actualDistance < 1.0
                                  ? "${(actualDistance * 1000).toStringAsFixed(0)} m"
                                  : "${actualDistance.toStringAsFixed(1)} km",
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Icon(Icons.access_time_rounded, color: Colors.grey.shade600, size: 14),
                            const SizedBox(width: 4),
                            Text(
                              displayDeliveryTime,
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        // Satır 3: Min Tutar & Eltip bermek (Teslimat Ücreti)
                        Builder(
                          builder: (context) {
                            final double effectiveFee = res.getEffectiveDeliveryFee(
                              defaultAddress?.latitude, 
                              defaultAddress?.longitude, 
                              userRegion: currentRegion, 
                              userDistrict: currentDistrict,
                            );

                            final String feeLabel = effectiveFee <= 0.0
                                ? (isRu ? "Бесплатная доставка" : (langProvider.selectedLang == 'TR' ? "Ücretsiz Teslimat" : "Mugt eltip bermek"))
                                : (isRu ? "Доставка: ${effectiveFee.toStringAsFixed(0)} TMT" : (langProvider.selectedLang == 'TR' ? "Teslimat: ${effectiveFee.toStringAsFixed(0)} TMT" : "Eltip bermek: ${effectiveFee.toStringAsFixed(0)} TMT"));

                            return Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7.5, vertical: 2.5),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE6FAF4),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: const Color(0xFFB9F1E2), width: 0.8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.takeout_dining_rounded, size: 12, color: Color(0xFF0D9488)),
                                      const SizedBox(width: 3.5),
                                      Text(
                                        "${isRu ? 'Мин' : 'Min'} ${displayMinOrder.toStringAsFixed(0)} TMT",
                                        style: GoogleFonts.nunito(
                                          color: const Color(0xFF0D9488),
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7.5, vertical: 2.5),
                                  decoration: BoxDecoration(
                                    gradient: effectiveFee <= 0.0
                                        ? const LinearGradient(
                                            colors: [Color(0xFFFFD400), Color(0xFFFFB300)],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          )
                                        : null,
                                    color: effectiveFee <= 0.0 ? null : const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: effectiveFee <= 0.0 ? Colors.white : const Color(0xFFCBD5E1),
                                      width: 1.0,
                                    ),
                                    boxShadow: effectiveFee <= 0.0
                                        ? [
                                            BoxShadow(
                                              color: const Color(0xFF2C0F66).withValues(alpha: 0.18),
                                              blurRadius: 3,
                                              offset: const Offset(0, 1),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        effectiveFee <= 0.0 ? Icons.delivery_dining_rounded : Icons.two_wheeler_rounded,
                                        size: 12,
                                        color: effectiveFee <= 0.0 ? const Color(0xFF1E0A4E) : const Color(0xFF64748B),
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        feeLabel,
                                        style: GoogleFonts.nunito(
                                          color: effectiveFee <= 0.0 ? const Color(0xFF1E0A4E) : const Color(0xFF334155),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          }
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Kampanya Tag'leri (Yatay Scroll)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: tags.map((tag) {
                    final isMugt = tag.contains("Mugt") || tag.contains("Бесплатная") || tag.contains("Ücretsiz");
                    final isYellow = isMugt || tag.contains("İndirim") || tag.contains("скидка") || tag.contains("arzanladyş") || tag.contains("Arzanladyş");
                    return Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isMugt
                            ? const Color(0xFFE8F5E9)
                            : (isYellow ? const Color(0xFFFFE000) : Colors.grey.shade100),
                        borderRadius: BorderRadius.circular(6),
                        border: isMugt ? Border.all(color: const Color(0xFF81C784), width: 0.8) : null,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isMugt
                                ? Icons.two_wheeler_rounded
                                : (isYellow ? Icons.local_offer : Icons.star),
                            size: 13,
                            color: isMugt
                                ? const Color(0xFF2E7D32)
                                : (isYellow ? const Color(0xFF673AB7) : Colors.amber.shade700),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            tag,
                            style: TextStyle(
                              color: isMugt
                                  ? const Color(0xFF1B5E20)
                                  : (isYellow ? const Color(0xFF673AB7) : Colors.black87),
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
