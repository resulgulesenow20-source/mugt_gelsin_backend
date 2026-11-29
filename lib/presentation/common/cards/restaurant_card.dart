import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/pages/restaurant/restaurant_detail_page.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/address_provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/presentation/common/widgets/hover_wrapper.dart';
import 'package:mugut_gelsin/presentation/common/widgets/restaurant_rating_text.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:mugut_gelsin/models/campaign_model.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart';
import 'package:mugut_gelsin/providers/region_provider.dart';
import 'package:mugut_gelsin/utils/distance_helper.dart';

class RestaurantCard extends StatelessWidget {
  final Restaurant res;
  final double? imageHeight;
  final bool isCompact;
  final List<Campaign> campaigns;
  final String? customBadgeText;
  final EdgeInsetsGeometry? detailsPadding;
  final double? detailsSpacing;

  const RestaurantCard({
    super.key,
    required this.res,
    this.imageHeight,
    this.isCompact = false,
    this.campaigns = const [],
    this.customBadgeText,
    this.detailsPadding,
    this.detailsSpacing,
  });

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);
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

    double distance = DistanceHelper.calculateShopDistance(
      userCoords.$1, 
      userCoords.$2, 
      resCoords.$1, 
      resCoords.$2,
      shopId: res.docId ?? res.id,
    );

    final isRu = langProvider.selectedLang == 'RU';
    double maxDiscount = 0;
    for (var food in res.menu) {
      if (food.isCampaign && food.oldPrice != null && food.oldPrice! > food.price) {
        double discount = ((food.oldPrice! - food.price) / food.oldPrice!) * 100;
        if (discount > maxDiscount) {
          maxDiscount = discount;
        }
      }
    }

    // Prepare campaign text
    String campaignText = customBadgeText ?? '';
    if (campaignText.isEmpty) {
      final resCampaigns = campaigns.where((c) => c.shopId == res.id || c.shopId == res.docId).toList();
      if (resCampaigns.isNotEmpty) {
        campaignText = resCampaigns.first.title;
      } else if (res.specialOfferActive && (res.specialOfferText?.isNotEmpty ?? false)) {
        campaignText = res.specialOfferText!;
      } else if (maxDiscount > 0) {
        final percent = maxDiscount.toStringAsFixed(0);
        campaignText = isRu 
            ? "%$percent Акция" 
            : (langProvider.selectedLang == 'TR' ? "%$percent Aksiya" : "%$percent Aksiýa");
      } else if (res.menu.any((f) => f.isCampaign)) {
        campaignText = isRu 
            ? "Акция!" 
            : (langProvider.selectedLang == 'TR' ? "Aksiya!" : "Aksiýa!");
      }
    }

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => RestaurantDetailPage(restaurant: res),
          ),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: HoverWrapper(
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFF1F5F9),
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- Image Section ---
              Padding(
                padding: const EdgeInsets.only(top: 4, left: 4, right: 4),
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Builder(
                        builder: (context) {
                          final rawUrl = res.imageUrl.trim();
                          final isHttp = rawUrl.startsWith('http://') || rawUrl.startsWith('https://');
                          final isAsset = rawUrl.startsWith('assets/');

                          Widget imgWidget;
                          if (isHttp) {
                            imgWidget = kIsWeb
                                ? Image.network(
                                    rawUrl,
                                    height: imageHeight ?? 94,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    loadingBuilder: (context, child, progress) {
                                      if (progress == null) return child;
                                      return Container(
                                        height: imageHeight ?? 94,
                                        color: Colors.white,
                                        child: const Center(
                                          child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary)),
                                        ),
                                      );
                                    },
                                    errorBuilder: (context, error, stackTrace) => Container(
                                      height: imageHeight ?? 94,
                                      color: Colors.white,
                                      child: const Icon(Icons.fastfood_rounded, color: Color(0xFFE2E8F0), size: 32),
                                    ),
                                  )
                                : CachedNetworkImage(
                                    imageUrl: rawUrl,
                                    height: imageHeight ?? 94,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    memCacheWidth: 400,
                                    placeholder: (context, url) => Container(
                                      height: imageHeight ?? 94,
                                      color: Colors.white,
                                      child: const Center(
                                        child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary)),
                                      ),
                                    ),
                                    errorWidget: (context, url, error) => Container(
                                      height: imageHeight ?? 94,
                                      color: Colors.white,
                                      child: const Icon(Icons.fastfood_rounded, color: Color(0xFFE2E8F0), size: 32),
                                    ),
                                  );
                          } else if (isAsset) {
                            imgWidget = Image.asset(
                              rawUrl,
                              height: imageHeight ?? 94,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              cacheWidth: kIsWeb ? null : 400,
                              errorBuilder: (context, error, stackTrace) => Container(
                                height: imageHeight ?? 94,
                                color: Colors.white,
                                child: const Icon(Icons.fastfood_rounded, color: Color(0xFFE2E8F0), size: 32),
                              ),
                            );
                          } else {
                            imgWidget = Image.asset(
                              'assets/images/mugt_restoran_logo.png',
                              height: imageHeight ?? 94,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            );
                          }

                          if (res.isOpen) {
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

                  // Distance Badge (Bottom Left)
                  Positioned(
                    bottom: 6,
                    left: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2B0E68).withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.18),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.location_on_rounded, color: Colors.white, size: 11),
                          const SizedBox(width: 2.5),
                          Text(
                            distance < 1.0 
                                ? "${(distance * 1000).toStringAsFixed(0)} m"
                                : "${distance.toStringAsFixed(1)} km",
                            style: GoogleFonts.nunito(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Campaign / Discount Sticker Badge (Top Right - Görsel 2)
                  if (campaignText.isNotEmpty && res.isOpen)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: DiscountStickerBadge(
                        text: campaignText,
                        maxDiscount: maxDiscount,
                        isRu: isRu,
                        isTr: langProvider.selectedLang == 'TR',
                      ),
                    ),

                  // Closed Badge (Kartın yüzünde belirgin ÝAPYK)
                  if (!res.isOpen)
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.48),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDC2626), // Canlı kırmızı bildirim
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.35),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.lock_clock_rounded, color: Colors.white, size: 13),
                                const SizedBox(width: 4),
                                Text(
                                  isRu ? "ЗАКРЫТО" : (langProvider.selectedLang == 'TR' ? "KAPALI" : "ÝAPYK"),
                                  style: GoogleFonts.nunito(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 12,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              ),

              // --- Details Section ---
              Padding(
                padding: detailsPadding ?? const EdgeInsets.fromLTRB(6, 2.5, 6, 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Row 1: Name and Rating (Görsel 2)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            res.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.nunito(
                              fontSize: 12.0,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF1B1B1B),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star_rounded, color: Color(0xFFFFB800), size: 13.5),
                            const SizedBox(width: 1.5),
                            RestaurantRatingText(
                              restaurantId: res.id,
                              docId: res.docId,
                              rating: res.rating,
                              style: GoogleFonts.nunito(fontSize: 10.5, fontWeight: FontWeight.bold, color: const Color(0xFF334155)),
                            ),
                            const SizedBox(width: 1),
                            const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8), size: 13.5),
                          ],
                        ),
                      ],
                    ),
                    
                    SizedBox(height: detailsSpacing ?? 1.5),

                    // Row 2: Delivery & Min Order with Icons (Görsel 2)
                    Builder(
                      builder: (context) {
                        final addressProvider = Provider.of<AddressProvider>(context, listen: false);
                        final defaultAddress = addressProvider.defaultAddress;
                        double? userLat = defaultAddress?.latitude;
                        double? userLng = defaultAddress?.longitude;
                        
                        final authProvider = Provider.of<AuthProvider>(context, listen: false);
                        final regionProvider = Provider.of<RegionProvider>(context, listen: false);
                        String? currentRegion;
                        String? currentDistrict;
                        if (authProvider.isLoggedIn && defaultAddress != null) {
                          currentRegion = defaultAddress.city;
                          currentDistrict = defaultAddress.district;
                        } else {
                          currentRegion = regionProvider.selectedGuestRegion;
                        }

                        final activeZone = res.getActiveZone(userLat, userLng, userRegion: currentRegion, userDistrict: currentDistrict);
                        double displayMinOrder = activeZone != null ? activeZone.minOrder : res.minOrderAmount;
                        String displayDeliveryTime = activeZone != null && activeZone.deliveryTime.isNotEmpty
                            ? activeZone.deliveryTime 
                            : res.deliveryTime;
                        final lang = Provider.of<LanguageProvider>(context, listen: false).selectedLang;
                        final String formattedDeliveryTime = Restaurant.formatDeliveryTime(displayDeliveryTime, lang);
                        final String minLabel = lang == 'RU' ? 'Мин' : 'Min';
                        final double effectiveFee = res.getEffectiveDeliveryFee(userLat, userLng, userRegion: currentRegion, userDistrict: currentDistrict);
                        final String feeText = effectiveFee <= 0.0
                            ? (lang == 'RU' ? '0 TMT' : (lang == 'TR' ? 'Ücretsiz' : 'Mugt'))
                            : '${effectiveFee.toStringAsFixed(0)} TMT';

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 1. Time & Min Order
                            Row(
                              children: [
                                Icon(
                                  res.isOpen ? Icons.access_time_rounded : Icons.lock_clock_rounded,
                                  size: 11,
                                  color: res.isOpen ? const Color(0xFF64748B) : const Color(0xFFDC2626),
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  res.isOpen
                                      ? formattedDeliveryTime
                                      : (isRu ? 'Закрыто' : (langProvider.selectedLang == 'TR' ? 'Kapalı' : 'Ýapyk')),
                                  style: GoogleFonts.nunito(
                                    fontSize: 9.0,
                                    fontWeight: FontWeight.w700,
                                    color: res.isOpen ? const Color(0xFF334155) : const Color(0xFFDC2626),
                                  ),
                                ),
                                const SizedBox(width: 3.5),
                                const Text("•", style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 8.5, height: 1.0)),
                                const SizedBox(width: 3.5),
                                const Icon(Icons.shopping_bag_outlined, size: 11, color: Color(0xFF64748B)),
                                const SizedBox(width: 2),
                                Text(
                                  "$minLabel ${displayMinOrder.toStringAsFixed(0)} TMT",
                                  style: GoogleFonts.nunito(
                                    fontSize: 9.0,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF334155),
                                  ),
                                ),
                              ],
                            ),

                            SizedBox(height: detailsSpacing != null ? (detailsSpacing! + 0.5) : 2.0),

                            // 2. Delivery Fee (40 Aksiya renkleri: Canlı sarı degrade, yuvarlak hap rozet, 1E0A4E yazı)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 1.8),
                              decoration: BoxDecoration(
                                gradient: effectiveFee <= 0
                                    ? const LinearGradient(
                                        colors: [Color(0xFFFFD400), Color(0xFFFFB300)],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      )
                                    : null,
                                color: effectiveFee <= 0 ? null : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(20), // Yuvarlak kapsül / pill
                                border: Border.all(
                                  color: effectiveFee <= 0 
                                      ? Colors.white 
                                      : const Color(0xFFCBD5E1),
                                  width: 1.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: effectiveFee <= 0 
                                        ? const Color(0xFF2C0F66).withValues(alpha: 0.22)
                                        : Colors.black.withValues(alpha: 0.04),
                                    blurRadius: 3,
                                    offset: const Offset(0, 1.5),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.delivery_dining_rounded, 
                                    size: 11.5, 
                                    color: effectiveFee <= 0 ? const Color(0xFF1E0A4E) : const Color(0xFF64748B),
                                  ),
                                  const SizedBox(width: 3.0),
                                  Text(
                                    effectiveFee <= 0 
                                        ? (lang == 'TR' ? "Ücretsiz Teslimat" : "Mugt eltip bermek")
                                        : feeText,
                                    style: GoogleFonts.nunito(
                                      fontSize: 9.0,
                                      fontWeight: FontWeight.w900,
                                      color: effectiveFee <= 0 ? const Color(0xFF1E0A4E) : const Color(0xFF334155),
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
        ),
      ),
    );
  }
}

// -------------------------------------------------------------
// GÖRSEL 2: 3D STICKER DISCOUNT BADGE WITH RIBBON AND SPARKLES
// -------------------------------------------------------------
class DiscountStickerBadge extends StatelessWidget {
  final String text;
  final double maxDiscount;
  final bool isRu;
  final bool isTr;

  const DiscountStickerBadge({
    super.key,
    required this.text,
    this.maxDiscount = 0,
    this.isRu = false,
    this.isTr = false,
  });

  @override
  Widget build(BuildContext context) {
    int percent = maxDiscount > 0 ? maxDiscount.round() : 0;
    if (percent == 0) {
      final reg = RegExp(r'(\d{1,2})');
      final match = reg.firstMatch(text);
      if (match != null) {
        percent = int.tryParse(match.group(1)!) ?? 40;
      } else {
        percent = 40;
      }
    }

    final String line1 = isRu ? "До $percent%" : "%$percent";
    final String line2 = isRu ? "Акция" : (isTr ? "Aksiya" : "Aksiýa");

    return Transform.rotate(
      angle: -0.07, // ~ -4 degrees tilt matching Görsel 2
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // 1. Ray sparkles around the badge
          CustomPaint(
            size: const Size(78, 32),
            painter: _SparkleRaysPainter(),
          ),

          // 2. Purple ribbon tail backing extending at bottom right
          Positioned(
            bottom: -5,
            right: -3,
            child: CustomPaint(
              size: const Size(22, 14),
              painter: _RibbonTailPainter(),
            ),
          ),

          // 3. Purple drop shadow base
          Container(
            margin: const EdgeInsets.only(top: 2, left: 1.5),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFF38157A),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(line1, style: const TextStyle(fontSize: 10.5, color: Colors.transparent, height: 1.05)),
                Text(line2, style: const TextStyle(fontSize: 10.0, color: Colors.transparent, height: 1.05)),
              ],
            ),
          ),

          // 4. Main vibrant yellow sticker
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8.5, vertical: 3.5),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFD400), Color(0xFFFFB300)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: Colors.white, width: 1.3),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF2C0F66).withValues(alpha: 0.28),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  line1,
                  style: GoogleFonts.nunito(
                    color: const Color(0xFF1E0A4E),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    height: 1.05,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  line2,
                  style: GoogleFonts.nunito(
                    color: const Color(0xFF1E0A4E),
                    fontSize: 10.0,
                    fontWeight: FontWeight.w900,
                    height: 1.05,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ),

          // 5. Floating purple circle with "%" at top right
          Positioned(
            top: -4,
            right: -4,
            child: Container(
              width: 17,
              height: 17,
              decoration: BoxDecoration(
                color: const Color(0xFF38157A),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: const Center(
                child: Text(
                  "%",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 9.0,
                    fontWeight: FontWeight.w900,
                    height: 1.0,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SparkleRaysPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFFFD400)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    // Top-left rays
    canvas.drawLine(const Offset(-2, 5), const Offset(-6, 2), paint);
    canvas.drawLine(const Offset(-2, 12), const Offset(-7, 13), paint);

    // Bottom-left rays
    canvas.drawLine(Offset(2, size.height + 1), Offset(0, size.height + 4), paint);
    canvas.drawLine(Offset(8, size.height + 2), Offset(7, size.height + 5), paint);

    // Right rays
    canvas.drawLine(Offset(size.width + 3, 11), Offset(size.width + 6, 8), paint);
    canvas.drawLine(Offset(size.width + 3, 19), Offset(size.width + 7, 20), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RibbonTailPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF38157A)
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(0, 0);
    path.lineTo(size.width, 2);
    path.lineTo(size.width - 1, size.height);
    path.lineTo(size.width * 0.5, size.height - 3.5); // V-notch
    path.lineTo(2, size.height - 2);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
