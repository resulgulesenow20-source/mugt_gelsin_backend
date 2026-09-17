import 'package:flutter/material.dart';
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
            : (regionProvider.selectedGuestDistrict ?? regionProvider.selectedGuestRegion ?? 'Aşgabat'));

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
    String displayDeliveryTime = activeZone != null && activeZone.deliveryTime.isNotEmpty
        ? activeZone.deliveryTime
        : (res.deliveryTime.isNotEmpty ? res.deliveryTime : "25-35 min");

    if (langProvider.selectedLang == 'RU') {
      displayDeliveryTime = displayDeliveryTime.replaceAll(RegExp(r'\s*(dk|min|минут)\b', caseSensitive: false), ' мин');
    } else if (langProvider.selectedLang == 'TM' || langProvider.selectedLang == 'EN') {
      displayDeliveryTime = displayDeliveryTime.replaceAll(RegExp(r'\s*(dk|мин|минут)\b', caseSensitive: false), ' min');
    } else {
      displayDeliveryTime = displayDeliveryTime.replaceAll(RegExp(r'\s*(min|мин|минут)\b', caseSensitive: false), ' dk');
    }

    // Rastgele sahte yorum sayısı ve tag'ler
    final reviewCount = (100 + res.id.hashCode % 9000).toString() + "+";
    final List<String> tags = campaigns.take(2).map((c) => c.title).toList();
    if (tags.isEmpty) {
      tags.add(isRu ? "Специально для вас - скидка 20%!" : "Size ýörite - %20 arzanladyş!");
      tags.add(isRu ? "Звездный ресторан" : "Ýyldyz restoran");
    }

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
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
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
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
                        res.imageUrl.startsWith('http')
                            ? Image.network(
                                res.imageUrl,
                                width: 80,
                                height: 80,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Container(
                                  width: 80,
                                  height: 80,
                                  color: AppColors.primary.withOpacity(0.2),
                                  child: const Icon(Icons.restaurant, color: AppColors.primary),
                                ),
                              )
                            : Image.asset(
                                res.imageUrl,
                                width: 80,
                                height: 80,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Container(
                                  width: 80,
                                  height: 80,
                                  color: AppColors.primary.withOpacity(0.2),
                                  child: const Icon(Icons.restaurant, color: AppColors.primary),
                                ),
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
                                const Icon(Icons.star, color: Color(0xFF673AB7), size: 14), // Getir tarzı mor yıldız
                                const SizedBox(width: 4),
                                Text(
                                  res.rating,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                    color: Color(0xFF673AB7),
                                  ),
                                ),
                                Text(
                                  " ($reviewCount)",
                                  style: TextStyle(
                                    fontWeight: FontWeight.w500,
                                    fontSize: 12,
                                    color: Colors.grey.shade500,
                                  ),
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
                        // Satır 3: Min Tutar
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF4CAF50), // Getir yeşili
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                "R",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              "${isRu ? 'Мин' : 'Min'} ${displayMinOrder.toStringAsFixed(0)} TMT",
                              style: const TextStyle(
                                color: Colors.black87,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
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
                    final isYellow = tag.contains("İndirim") || tag.contains("скидка") || tag.contains("arzanladyş") || tag.contains("Arzanladyş");
                    return Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isYellow ? const Color(0xFFFFE000) : Colors.grey.shade100, // Getir sarısı veya açık gri
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isYellow ? Icons.local_offer : Icons.star,
                            size: 12,
                            color: isYellow ? const Color(0xFF673AB7) : Colors.amber.shade700,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            tag,
                            style: TextStyle(
                              color: isYellow ? const Color(0xFF673AB7) : Colors.black87,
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
