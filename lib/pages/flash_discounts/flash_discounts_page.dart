import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../models/flash_discount_model.dart';
import '../../models/restaurant_model.dart';
import '../../pages/restaurant/restaurant_detail_page.dart';
import '../../providers/language_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/region_provider.dart';
import '../../providers/address_provider.dart';
import '../../utils/distance_helper.dart';
import '../../utils/region_filter_helper.dart';
import '../home/widgets/region_selection_dialog.dart';
import '../home/widgets/guest_welcome_overlay.dart';
import '../../providers/auth_provider.dart';

class FlashDiscountsPage extends StatefulWidget {
  final FlashDiscountCampaign campaign;
  final List<Restaurant> allRestaurants;

  const FlashDiscountsPage({
    super.key,
    required this.campaign,
    required this.allRestaurants,
  });

  @override
  State<FlashDiscountsPage> createState() => _FlashDiscountsPageState();
}

class _FlashDiscountsPageState extends State<FlashDiscountsPage> {
  late int _remainingSeconds;
  Timer? _timer;
  double? _selectedMaxPrice; // Price tier filter
  final ScrollController _scrollController = ScrollController();
  final Set<String> _favoriteShopIds = {};

  @override
  void initState() {
    super.initState();
    final nav = Provider.of<NavigationProvider>(context, listen: false);
    _remainingSeconds = nav.getFlashRemainingSeconds(widget.campaign.durationMinutes);
    if (_remainingSeconds > 0) {
      _startTimer();
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      final nav = Provider.of<NavigationProvider>(context, listen: false);
      final remaining = nav.getFlashRemainingSeconds(widget.campaign.durationMinutes);
      if (remaining <= 0) {
        _timer?.cancel();
        nav.expireFlashDiscount();
        if (mounted) {
          setState(() {
            _remainingSeconds = 0;
          });
        }
      } else {
        setState(() {
          _remainingSeconds = remaining;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  List<Restaurant> _getEligibleRestaurants(BuildContext context) {
    List<Restaurant> sourceList;
    if (widget.campaign.allRestaurants) {
      sourceList = widget.allRestaurants;
    } else {
      sourceList = widget.allRestaurants
          .where((r) => widget.campaign.restaurantIds.contains(r.id))
          .toList();
    }

    var filtered = RegionFilterHelper.filterRestaurants(
      restaurants: sourceList,
      context: context,
    );

    if (_selectedMaxPrice != null) {
      filtered = filtered.where((r) => r.minOrderAmount <= _selectedMaxPrice!).toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = context.watch<LanguageProvider>();
    final regionProvider = context.watch<RegionProvider>();
    final addressProvider = context.watch<AddressProvider>();
    final authProvider = context.watch<AuthProvider>();
    final lang = langProvider.selectedLang; // 'TM', 'RU', 'TR'
    final isTr = lang == 'TR';
    final isRu = lang == 'RU';

    final eligibleRestaurants = _getEligibleRestaurants(context);

    final mins = _remainingSeconds ~/ 60;
    final secs = _remainingSeconds % 60;
    final minsStr = mins.toString().padLeft(2, '0');
    final secsStr = secs.toString().padLeft(2, '0');
    final countdownText = '$minsStr:$secsStr ${isRu ? "осталось" : (isTr ? "kaldı" : "galdy")}';

    // Current City / Region Name
    final defaultAddress = addressProvider.defaultAddress;
    final String currentCityName = defaultAddress?.district.isNotEmpty == true
        ? defaultAddress!.district
        : (defaultAddress?.city.isNotEmpty == true
            ? defaultAddress!.city
            : (regionProvider.selectedGuestDistrict ?? regionProvider.selectedGuestRegion ?? 'Balkanabat'));

    // Coordinates for Distance
    final (double, double) userCoords;
    if (defaultAddress != null && defaultAddress.latitude != null && defaultAddress.longitude != null) {
      userCoords = (defaultAddress.latitude!, defaultAddress.longitude!);
    } else {
      userCoords = DistanceHelper.getCityCoordinates(currentCityName);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            // 1. Top Bar: gelsin Logo + Location Pill + Profile Circle
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  // Back button
                  if (Navigator.canPop(context))
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        padding: const EdgeInsets.all(7),
                        margin: const EdgeInsets.only(right: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.02),
                              blurRadius: 4,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: Color(0xFF1E293B)),
                      ),
                    ),
                  // gelsin Logo (Canlı gelsin market sarısı)
                  Text(
                    "gelsin",
                    style: GoogleFonts.nunito(
                      color: const Color(0xFFFFD500),
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                      fontSize: 25,
                      letterSpacing: -0.5,
                      shadows: [
                        Shadow(
                          color: const Color(0xFF381476).withValues(alpha: 0.18),
                          offset: const Offset(0, 1.5),
                          blurRadius: 2.5,
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  // Location Pill with Chevron Dropdown
                  GestureDetector(
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (context) => const RegionSelectionDialog(),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.02),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.location_on, color: Color(0xFF381476), size: 16),
                          const SizedBox(width: 4),
                          Text(
                            currentCityName,
                            style: GoogleFonts.nunito(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF1E293B),
                            ),
                          ),
                          const SizedBox(width: 3),
                          const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF64748B), size: 18),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Profile Icon Circle
                  GestureDetector(
                    onTap: () {
                      if (!authProvider.isLoggedIn) {
                        GuestWelcomeOverlay.show(context);
                      }
                    },
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDE9FE),
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFDDD6FE), width: 1),
                      ),
                      child: const Icon(Icons.person_rounded, color: Color(0xFF381476), size: 21),
                    ),
                  ),
                ],
              ),
            ),

            // Main Scrollable Area
            Expanded(
              child: CustomScrollView(
                controller: _scrollController,
                physics: const BouncingScrollPhysics(),
                slivers: [
                  // 2. Hero Cosmic Banner (Matching Reference Image)
                  SliverToBoxAdapter(
                    child: Container(
                      margin: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                      height: 195,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF19063B), // Deep Navy
                            Color(0xFF2C0A63), // Vibrant Purple
                            Color(0xFF451187), // Rich Indigo
                            Color(0xFF240656), // Dark Violet
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF2C0A63).withValues(alpha: 0.35),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: Stack(
                          children: [
                            // Decorative cosmic background spheres
                            Positioned(
                              right: 20,
                              top: -20,
                              child: Container(
                                width: 140,
                                height: 140,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFF6D28D9).withValues(alpha: 0.35),
                                ),
                              ),
                            ),
                            Positioned(
                              right: -30,
                              bottom: -30,
                              child: Container(
                                width: 120,
                                height: 120,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFF4C1D95).withValues(alpha: 0.45),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 100,
                              bottom: -40,
                              child: Container(
                                width: 90,
                                height: 90,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFF3B0764).withValues(alpha: 0.35),
                                ),
                              ),
                            ),

                            // Right: 3D Glowing Lightning Bolt + "Lezzet has amatly!" pill
                            Positioned(
                              right: 12,
                              top: 15,
                              bottom: 15,
                              width: 145,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  // Radial Yellow Glow
                                  Container(
                                    width: 110,
                                    height: 110,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        colors: [
                                          const Color(0xFFFFD500).withValues(alpha: 0.4),
                                          const Color(0xFFFFD500).withValues(alpha: 0.1),
                                          Colors.transparent,
                                        ],
                                      ),
                                    ),
                                  ),
                                  // 3D Lightning Bolt
                                  Positioned(
                                    top: 8,
                                    child: Transform.rotate(
                                      angle: -0.06,
                                      child: ShaderMask(
                                        shaderCallback: (bounds) => const LinearGradient(
                                          colors: [Color(0xFFFFFBEB), Color(0xFFFFE500), Color(0xFFF59E0B)],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ).createShader(bounds),
                                        child: const Icon(
                                          Icons.flash_on_rounded,
                                          size: 115,
                                          color: Colors.white,
                                          shadows: [
                                            Shadow(
                                              color: Color(0xFFFFD500),
                                              blurRadius: 28,
                                              offset: Offset(0, 4),
                                            ),
                                            Shadow(
                                              color: Color(0xFFD97706),
                                              blurRadius: 10,
                                              offset: Offset(2, 4),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  // Floating "Lezzet has amatly!" glass capsule badge
                                  Positioned(
                                    right: 4,
                                    bottom: 12,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(alpha: 0.38),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: Colors.white.withValues(alpha: 0.2), width: 0.8),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.25),
                                            blurRadius: 6,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Text(
                                        isRu ? "Вкуснее\nи выгоднее!" : (isTr ? "Lezzet\ndaha hesaplı!" : "Lezzet\nhas amatly!"),
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.nunito(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                          height: 1.15,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Left Content
                            Padding(
                              padding: const EdgeInsets.fromLTRB(18, 16, 145, 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  // ⚡ TIZ Capsule
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.32),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: Colors.white.withValues(alpha: 0.12), width: 0.8),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.flash_on_rounded, size: 14, color: Color(0xFFFFD500)),
                                        const SizedBox(width: 3),
                                        Text(
                                          "TIZ",
                                          style: GoogleFonts.poppins(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w900,
                                            fontSize: 12,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Big Yellow Title
                                  Text(
                                    isRu ? "СКИДКИ" : (isTr ? "İNDİRİM" : "ARZANLADYŞ"),
                                    style: GoogleFonts.poppins(
                                      fontSize: 27,
                                      fontWeight: FontWeight.w900,
                                      fontStyle: FontStyle.italic,
                                      color: const Color(0xFFFFD500),
                                      letterSpacing: 0.8,
                                      height: 1.05,
                                    ),
                                  ),

                                  // Subtitle
                                  Text(
                                    isRu
                                        ? "Заказывайте еду еще выгоднее с сегодняшними скидками!"
                                        : (isTr
                                            ? "Bugünkü tekliflerle daha hesaplı yemek sipariş edin!"
                                            : "Bugünki teklipler bilen has amatly nahar sargyt ediň!"),
                                    style: GoogleFonts.nunito(
                                      fontSize: 11.5,
                                      color: Colors.white.withValues(alpha: 0.92),
                                      fontWeight: FontWeight.w500,
                                      height: 1.25,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),

                                  // Yellow Action Button
                                  GestureDetector(
                                    onTap: () {
                                      if (_scrollController.hasClients) {
                                        _scrollController.animateTo(
                                          230,
                                          duration: const Duration(milliseconds: 400),
                                          curve: Curves.easeOutCubic,
                                        );
                                      }
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFD500),
                                        borderRadius: BorderRadius.circular(20),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFFFFD500).withValues(alpha: 0.45),
                                            blurRadius: 10,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            isRu ? "Смотреть >" : (isTr ? "Teklifleri gör >" : "Teklipleri gör >"),
                                            style: GoogleFonts.nunito(
                                              color: const Color(0xFF1E0A4E),
                                              fontWeight: FontWeight.w900,
                                              fontSize: 12.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // 3. Separate Price Filter Cards (15 TMT, 30 TMT, 50 TMT)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      child: Row(
                        children: [
                          _buildPriceCard(15.0, "15 TMT"),
                          const SizedBox(width: 10),
                          _buildPriceCard(30.0, "30 TMT"),
                          const SizedBox(width: 10),
                          _buildPriceCard(50.0, "50 TMT"),
                        ],
                      ),
                    ),
                  ),

                  // 4. Section Header: Golaýyňyzdaky teklipler + Tune & Map/List Toggle
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              isRu ? "Скидки рядом с вами" : (isTr ? "Yakınınızdaki teklifler" : "Golaýyňyzdaky teklipler"),
                              style: GoogleFonts.nunito(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          // Tune Icon Button
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.02),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                            child: const Icon(Icons.tune_rounded, size: 18, color: Color(0xFF334155)),
                          ),
                          const SizedBox(width: 8),
                          // Harita | Liste Segmented Control
                          Container(
                            height: 36,
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.02),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  child: Text(
                                    isRu ? "Карта" : (isTr ? "Harita" : "Karta"),
                                    style: GoogleFonts.nunito(
                                      color: const Color(0xFF64748B),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF381476), // Deep purple active capsule
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    isRu ? "Список" : (isTr ? "Liste" : "Sanaw"),
                                    style: GoogleFonts.nunito(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 5. Flash Discount Restaurant Cards List
                  if (eligibleRestaurants.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(40.0),
                        child: Center(
                          child: Text(
                            isRu
                                ? "В вашем регионе пока нет доступных ресторанов."
                                : (isTr
                                    ? "Bölgenizde şu an aktif restoran bulunmamaktadır."
                                    : "Sebitiňizde häzirlikçe elýeterli restoran tapylmady."),
                            textAlign: TextAlign.center,
                            style: GoogleFonts.nunito(color: const Color(0xFF64748B), fontSize: 14),
                          ),
                        ),
                      ),
                    )
                  else
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final res = eligibleRestaurants[index];

                          // Distance calculation
                          final resCoords = res.latitude != null && res.longitude != null
                              ? (res.latitude!, res.longitude!)
                              : DistanceHelper.getCityCoordinates(res.city.isNotEmpty ? res.city : res.address);

                          final double distance = DistanceHelper.calculateShopDistance(
                            userCoords.$1,
                            userCoords.$2,
                            resCoords.$1,
                            resCoords.$2,
                            shopId: res.docId ?? res.id,
                          );

                          return _buildFlashRestaurantCard(context, res, distance, countdownText, isTr, isRu);
                        },
                        childCount: eligibleRestaurants.length,
                      ),
                    ),

                  const SliverToBoxAdapter(
                    child: SizedBox(height: 60),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceCard(double price, String label) {
    final isSelected = _selectedMaxPrice == price;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            if (_selectedMaxPrice == price) {
              _selectedMaxPrice = null;
            } else {
              _selectedMaxPrice = price;
            }
          });
        },
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFFFFBEB) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? const Color(0xFFFDE68A) : const Color(0xFFEDE9FE),
              width: isSelected ? 1.5 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: isSelected
                    ? const Color(0xFFF59E0B).withValues(alpha: 0.12)
                    : Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.local_offer_rounded,
                size: 15,
                color: isSelected ? const Color(0xFFB45309) : const Color(0xFF5D3EBC),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.nunito(
                  color: isSelected ? const Color(0xFFB45309) : const Color(0xFF381476),
                  fontWeight: isSelected ? FontWeight.w900 : FontWeight.w800,
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFlashRestaurantCard(
    BuildContext context,
    Restaurant res,
    double distance,
    String countdownText,
    bool isTr,
    bool isRu,
  ) {
    final distanceStr = distance < 1.0
        ? "${(distance * 1000).toInt()} m"
        : "${distance.toStringAsFixed(1)} km";

    final deliveryTime = Restaurant.formatDeliveryTime(
        res.deliveryTime, isRu ? 'RU' : (isTr ? 'TR' : 'TM'));

    final isFavorite = _favoriteShopIds.contains(res.id);

    return GestureDetector(
      onTap: () {
        Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute(
            builder: (context) => RestaurantDetailPage(restaurant: res),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 14, left: 16, right: 16),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left: Dish Image (110x110) with bottom countdown badge
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 110,
                height: 110,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    kIsWeb && res.imageUrl.startsWith('http')
                        ? Image.network(
                            res.imageUrl,
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, progress) {
                              if (progress == null) return child;
                              return Container(
                                color: const Color(0xFFF8FAFC),
                                child: const Center(
                                  child: SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D3EBC)),
                                  ),
                                ),
                              );
                            },
                            errorBuilder: (context, error, stackTrace) => Container(
                              color: const Color(0xFFF8FAFC),
                              child: const Center(
                                child: Icon(Icons.fastfood_rounded, color: Color(0xFFCBD5E1), size: 36),
                              ),
                            ),
                          )
                        : res.imageUrl.startsWith('http')
                            ? CachedNetworkImage(
                                imageUrl: res.imageUrl,
                                fit: BoxFit.cover,
                                memCacheWidth: 220,
                                memCacheHeight: 220,
                                placeholder: (context, url) => Container(
                                  color: const Color(0xFFF8FAFC),
                                  child: const Center(
                                    child: SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D3EBC)),
                                    ),
                                  ),
                                ),
                                errorWidget: (context, url, error) => Container(
                                  color: const Color(0xFFF8FAFC),
                                  child: const Center(
                                    child: Icon(Icons.fastfood_rounded, color: Color(0xFFCBD5E1), size: 36),
                                  ),
                                ),
                              )
                            : res.imageUrl.trim().startsWith('assets/')
                                ? Image.asset(
                                    res.imageUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) => Container(
                                      color: const Color(0xFFF8FAFC),
                                      child: const Center(
                                        child: Icon(Icons.storefront_rounded, color: Color(0xFFCBD5E1), size: 36),
                                      ),
                                    ),
                                  )
                                : Container(
                                    color: const Color(0xFFF8FAFC),
                                    child: const Center(
                                      child: Icon(Icons.storefront_rounded, color: Color(0xFFCBD5E1), size: 36),
                                    ),
                                  ),
                    // Countdown pill badge at bottom (Görseldeki gibi yuvarlak beyaz hap)
                    Positioned(
                      bottom: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.96),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFF1F5F9), width: 0.8),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF1E0A4E).withValues(alpha: 0.12),
                              blurRadius: 5,
                              offset: const Offset(0, 1.5),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.access_time_rounded, size: 12, color: Color(0xFF381476)),
                            const SizedBox(width: 4),
                            Text(
                              countdownText,
                              style: GoogleFonts.nunito(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF381476),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Content Column
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Line 1: Restaurant Name + TIZ ARZANLADYŞ badge
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          res.name,
                          style: GoogleFonts.nunito(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFF0F172A),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF381476),
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF381476).withValues(alpha: 0.25),
                              blurRadius: 4,
                              offset: const Offset(0, 1.5),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.flash_on_rounded, size: 12, color: Color(0xFFFFD500)),
                            const SizedBox(width: 3),
                            Text(
                              isRu ? "TIZ\nАКЦИЯ" : (isTr ? "TIZ\nAKSİYA" : "TIZ\nARZANLADYŞ"),
                              style: GoogleFonts.nunito(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                height: 0.95,
                                letterSpacing: 0.2,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),

                  // Line 2: Distance & Delivery Time
                  Row(
                    children: [
                      const Icon(Icons.location_on, size: 13.5, color: Color(0xFF94A3B8)),
                      const SizedBox(width: 3),
                      Text(
                        distanceStr,
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          color: const Color(0xFF64748B),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Text("  •  ", style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 11)),
                      const Icon(Icons.access_time_rounded, size: 13, color: Color(0xFF94A3B8)),
                      const SizedBox(width: 3),
                      Text(
                        deliveryTime,
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          color: const Color(0xFF64748B),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),

                  // Line 3: Min Order Pill (Mint Green - Görseldeki gibi yuvarlak şık hap)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9.5, vertical: 3.5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE6FAF4),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFFB9F1E2),
                        width: 0.9,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0D9488).withValues(alpha: 0.08),
                          blurRadius: 3,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.takeout_dining_rounded, size: 13.5, color: Color(0xFF0D9488)),
                        const SizedBox(width: 4.5),
                        Text(
                          "Min ${res.minOrderAmount.toInt()} TMT",
                          style: GoogleFonts.nunito(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFF0D9488),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Line 4: 40 Aksiýa Gold Pill (Basit tasarım kaldırıldı, zengin 40 Aksiya degrade uygulandı) & Heart Icon
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9.5, vertical: 3.5),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFD400), Color(0xFFFFB300)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20), // Canlı yuvarlak hap
                          border: Border.all(
                            color: Colors.white,
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF2C0F66).withValues(alpha: 0.22),
                              blurRadius: 4,
                              offset: const Offset(0, 1.5),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.local_offer_rounded, size: 12.5, color: Color(0xFF1E0A4E)),
                            const SizedBox(width: 4.5),
                            Text(
                              isRu ? "Сейчас %40 акция" : (isTr ? "Şimdi %40 aksiya" : "Häzir %40 aksiýa"),
                              style: GoogleFonts.nunito(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w900,
                                color: const Color(0xFF1E0A4E),
                                letterSpacing: 0.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            if (isFavorite) {
                              _favoriteShopIds.remove(res.id);
                            } else {
                              _favoriteShopIds.add(res.id);
                            }
                          });
                        },
                        child: Icon(
                          isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          size: 20,
                          color: isFavorite ? const Color(0xFFEF4444) : const Color(0xFF94A3B8),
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
    );
  }
}
