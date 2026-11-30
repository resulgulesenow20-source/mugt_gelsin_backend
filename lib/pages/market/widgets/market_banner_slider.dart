import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';

class MarketPromoItem {
  final String id;
  final String badgeTextTm;
  final String badgeTextRu;
  final Color badgeBgColor;
  final Color badgeTextColor;
  final String titleTm;
  final String titleRu;
  final String subtitleTm;
  final String subtitleRu;
  final String pillTextTm;
  final String pillTextRu;
  final IconData pillIcon;
  final List<Color> gradientColors;
  final String? imageAsset;
  final String? networkImageUrl;
  final String categoryId;

  const MarketPromoItem({
    required this.id,
    required this.badgeTextTm,
    required this.badgeTextRu,
    required this.badgeBgColor,
    required this.badgeTextColor,
    required this.titleTm,
    required this.titleRu,
    required this.subtitleTm,
    required this.subtitleRu,
    required this.pillTextTm,
    required this.pillTextRu,
    required this.pillIcon,
    required this.gradientColors,
    this.imageAsset,
    this.networkImageUrl,
    required this.categoryId,
  });
}

class MarketBannerSlider extends StatefulWidget {
  final Function(String categoryId)? onCategorySelected;

  const MarketBannerSlider({
    super.key,
    this.onCategorySelected,
  });

  @override
  State<MarketBannerSlider> createState() => _MarketBannerSliderState();
}

class _MarketBannerSliderState extends State<MarketBannerSlider> {
  static const List<MarketPromoItem> _defaultItems = [
    // 1. Täze Miwe & Gök Önüm
    MarketPromoItem(
      id: 'fruits',
      badgeTextTm: '🍎 TÄZE & TEBIGY',
      badgeTextRu: '🍎 СВЕЖИЕ ОВОЩИ И ФРУКТЫ',
      badgeBgColor: Color(0xFFFFD500),
      badgeTextColor: Color(0xFF064E3B),
      titleTm: 'Täze Mip-Miwe we\nGök Önümler!',
      titleRu: 'Свежие фрукты\nи овощи каждый день!',
      subtitleTm: 'Witaminli, ter we şireli önümler gapyňyzda',
      subtitleRu: 'Сочные, витаминные продукты прямо к столу',
      pillTextTm: '15-20 MINUTDA',
      pillTextRu: 'ЗА 15-20 МИНУТ',
      pillIcon: Icons.bolt_rounded,
      gradientColors: [Color(0xFF064E3B), Color(0xFF047857), Color(0xFF0D9488)],
      imageAsset: 'assets/images/clean_ill_market.png',
      categoryId: 'Miwe & Gök önüm',
    ),
    // 2. Süýt & Ertirlik
    MarketPromoItem(
      id: 'dairy',
      badgeTextTm: '🥛 ERTIRLIK WE SÜÝT',
      badgeTextRu: '🥛 МОЛОЧКА И ЗАВТРАК',
      badgeBgColor: Color(0xFFFFD500),
      badgeTextColor: Color(0xFF1E3A8A),
      titleTm: 'Süýt, Peýnir we\nLezzetli Ertirlik!',
      titleRu: 'Молоко, сыры и\nвкусный завтрак!',
      subtitleTm: 'Saryýag, gaýmak, ýumurtga we ter çörekler',
      subtitleRu: 'Творог, свежее масло, сыр и свежая выпечка',
      pillTextTm: 'HER GÜN TER',
      pillTextRu: 'ВСЕГДА СВЕЖЕЕ',
      pillIcon: Icons.eco_rounded,
      gradientColors: [Color(0xFF1E3A8A), Color(0xFF2563EB), Color(0xFF0284C7)],
      imageAsset: 'assets/images/banners/banner_7_market_ertirlik.jpg',
      categoryId: 'Süýt & Ertirlik',
    ),
    // 3. Gelsin Express Market
    MarketPromoItem(
      id: 'express',
      badgeTextTm: '⚡ GELSIN EXPRESS',
      badgeTextRu: '⚡ GELSIN ЭКСПРЕСС',
      badgeBgColor: Color(0xFFFFD500),
      badgeTextColor: Color(0xFF2B0F6B),
      titleTm: 'Market Harytlary\n15-20 Minutda!',
      titleRu: 'Любые продукты\nза 15-20 минут!',
      subtitleTm: 'Azyk harytlary çalt we gapyňyza çenli eltilýär',
      subtitleRu: 'Быстрая доставка покупок прямо до вашей двери',
      pillTextTm: '7/24 HYZMATDA',
      pillTextRu: 'РАБОТАЕМ 7/24',
      pillIcon: Icons.delivery_dining_rounded,
      gradientColors: [Color(0xFF2B0F6B), Color(0xFF4C1D95), Color(0xFF6D28D9)],
      imageAsset: 'assets/images/banners/banner_1_gelsin_market.jpg',
      categoryId: 'all',
    ),
    // 4. Sowuk Içgiler & Süýjülikler
    MarketPromoItem(
      id: 'snacks',
      badgeTextTm: '🥤 SOWUK IÇGI WE SÜÝJÜLIK',
      badgeTextRu: '🥤 НАПИТКИ И СНЕКИ',
      badgeBgColor: Color(0xFFFFD500),
      badgeTextColor: Color(0xFF831843),
      titleTm: 'Salkyn Içgiler we\nLezzetli Süýjülikler!',
      titleRu: 'Освежающие напитки\nи сладости к фильму!',
      subtitleTm: 'Kola, şireler, şokoladlar, çipsi we doňdurma',
      subtitleRu: 'Пепси, соки, шоколад, снеки и мороженое',
      pillTextTm: 'ARZAN BAHALAR',
      pillTextRu: 'ВЫГОДНЫЕ ЦЕНЫ',
      pillIcon: Icons.local_fire_department_rounded,
      gradientColors: [Color(0xFF831843), Color(0xFF9D174D), Color(0xFFBE185D)],
      imageAsset: 'assets/images/banners/banner_4_buzly_icgiler.jpg',
      categoryId: 'Içgiler & Suw',
    ),
    // 5. Arassalaýyş & Öý Serişdeleri
    MarketPromoItem(
      id: 'cleaning',
      badgeTextTm: '🧼 ÖÝ WE ARASSALAÝYŞ',
      badgeTextRu: '🧼 ЧИСТОТА И УЮТ',
      badgeBgColor: Color(0xFFFFD500),
      badgeTextColor: Color(0xFF0F766E),
      titleTm: 'Öý üçin Ähli\nArassalyk Harytlary!',
      titleRu: 'Все средства для\nчистоты и уюта дома!',
      subtitleTm: 'Kir poroşoklary, sabynlar we arassalaýyş serişdeleri',
      subtitleRu: 'Порошки, шампуни, мыло и средства гигиены',
      pillTextTm: 'GAPYŇYZA ÇENLI',
      pillTextRu: 'ДОСТАВКА В РУКИ',
      pillIcon: Icons.home_rounded,
      gradientColors: [Color(0xFF0F766E), Color(0xFF0E7490), Color(0xFF0369A1)],
      imageAsset: 'assets/images/clean_ill_market.png',
      categoryId: 'Arassalaýyş',
    ),
  ];

  late PageController _pageController;
  late int _currentPage;
  Timer? _timer;
  StreamSubscription? _bannersSub;
  List<MarketPromoItem> _items = List.from(_defaultItems);

  @override
  void initState() {
    super.initState();
    _initController();
    _listenMarketBanners();
    _startAutoScroll();
  }

  void _initController() {
    final totalCount = _items.length;
    int initialPage = totalCount > 0 ? totalCount * 100 : 0;
    _currentPage = initialPage;
    _pageController = PageController(initialPage: initialPage, viewportFraction: 0.86);
  }

  void _listenMarketBanners() {
    _bannersSub = FirebaseFirestore.instance
        .collection('Kampanyalar')
        .snapshots()
        .listen((snapshot) {
      final List<MarketPromoItem> liveItems = [];
      for (final doc in snapshot.docs) {
        try {
          final data = doc.data();
          final bool isAppBanner = data['is_app_banner'] == true || data['is_app_banner'] == 'true';
          final bool isActive = data['isActive'] == true || data['is_active'] == true || data['isActive'] == 'true' || data['is_active'] == 'aktif';
          final String? img = data['imageUrl'] ?? data['image'] ?? data['image_url'];
          final String placement = (data['placement'] ?? data['target_section'] ?? '').toString().toLowerCase().trim();
          final String bType = (data['businessType'] ?? data['business_type'] ?? '').toString().toLowerCase().trim();
          final String shopName = (data['shopName'] ?? data['shop_name'] ?? data['restaurantName'] ?? '').toString().toLowerCase().trim();
          final bool isMarketPlacement = placement == 'market' || 
              placement == 'all' || 
              placement == 'marketler' || 
              bType == 'market' || 
              shopName.contains('market');
          final bool isBannerEligible = isAppBanner || placement == 'market' || bType == 'market';

          // Sadece market veya tüm uygulama (all) olan afişleri market vitrinine al
          if (isActive && isBannerEligible && img != null && img.isNotEmpty && isMarketPlacement) {
            liveItems.add(MarketPromoItem(
              id: doc.id,
              badgeTextTm: '🛒 GELSIN MARKET',
              badgeTextRu: '🛒 GELSIN МАРКЕТ',
              badgeBgColor: const Color(0xFFFFD500),
              badgeTextColor: const Color(0xFF2B0F6B),
              titleTm: data['title'] ?? 'Gelsin Market Ýörite Teklip',
              titleRu: data['title'] ?? 'Специальное предложение маркета',
              subtitleTm: data['description'] ?? '',
              subtitleRu: data['description'] ?? '',
              pillTextTm: 'GELSIN MARKET',
              pillTextRu: 'GELSIN МАРКЕТ',
              pillIcon: Icons.shopping_basket_rounded,
              gradientColors: const [Color(0xFF064E3B), Color(0xFF047857), Color(0xFF0D9488)],
              networkImageUrl: img,
              categoryId: data['target_category'] ?? data['category'] ?? 'all',
            ));
          }
        } catch (_) {}
      }

      if (mounted) {
        setState(() {
          if (liveItems.isNotEmpty) {
            _items = [...liveItems, ..._defaultItems];
          } else {
            _items = List.from(_defaultItems);
          }
          final totalCount = _items.length;
          _currentPage = totalCount * 100;
          if (_pageController.hasClients) {
            _pageController.jumpToPage(_currentPage);
          }
        });
      }
    }, onError: (_) {});
  }

  void _startAutoScroll() {
    _timer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (!mounted) return;
      if (!_pageController.hasClients) return;
      if (_items.length <= 1) return;

      _currentPage++;
      _pageController.animateToPage(
        _currentPage,
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _bannersSub?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalCount = _items.length;
    if (totalCount == 0) return const SizedBox.shrink();

    final lang = context.watch<LanguageProvider>();
    final isRu = lang.selectedLang == 'RU';

    return Container(
      margin: const EdgeInsets.fromLTRB(0, 10, 0, 8),
      height: 164,
      child: PageView.builder(
        clipBehavior: Clip.hardEdge,
        controller: _pageController,
        onPageChanged: (index) {
          _currentPage = index;
        },
        itemBuilder: (context, index) {
          final realIndex = index % totalCount;
          final item = _items[realIndex];

          return AnimatedBuilder(
            animation: _pageController,
            builder: (context, child) {
              double value = 0.0;
              if (_pageController.position.haveDimensions) {
                value = (_pageController.page ?? _currentPage.toDouble()) - index;
              } else {
                value = (_currentPage - index).toDouble();
              }
              final double distance = value.abs().clamp(0.0, 1.0);
              final double scale = (1.0 - (distance * 0.08)).clamp(0.92, 1.0);
              final double opacity = (1.0 - (distance * 0.22)).clamp(0.78, 1.0);
              final double clampedValue = value.clamp(-1.0, 1.0);
              final double dx = clampedValue * 8.0;

              return Transform.translate(
                offset: Offset(dx, 0),
                child: Transform.scale(
                  scale: scale,
                  child: Opacity(
                    opacity: opacity,
                    child: child,
                  ),
                ),
              );
            },
            child: _buildBannerCard(item, isRu),
          );
        },
      ),
    );
  }

  Widget _buildBannerCard(MarketPromoItem item, bool isRu) {
    // Özel yüklenmiş görsel afiş ise tam ekran kart olarak göster
    if (item.networkImageUrl != null && item.networkImageUrl!.isNotEmpty) {
      return GestureDetector(
        onTap: () {
          if (widget.onCategorySelected != null) {
            widget.onCategorySelected!(item.categoryId);
          }
        },
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: const Color(0xFF064E3B),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: kIsWeb
                ? Image.network(
                    item.networkImageUrl!,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  )
                : CachedNetworkImage(
                    imageUrl: item.networkImageUrl!,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                    errorWidget: (_, __, ___) => const SizedBox.shrink(),
                  ),
          ),
        ),
      );
    }

    final bool hasImage = (item.imageAsset != null && item.imageAsset!.isNotEmpty) ||
        (item.networkImageUrl != null && item.networkImageUrl!.isNotEmpty);

    return GestureDetector(
      onTap: () {
        if (widget.onCategorySelected != null) {
          widget.onCategorySelected!(item.categoryId);
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: item.gradientColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: item.gradientColors.first.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              // 1. Background Artwork / Image
              if (hasImage) ...[
                Positioned(
                  right: -12,
                  bottom: -10,
                  top: -10,
                  width: 175,
                  child: ShaderMask(
                    shaderCallback: (rect) {
                      return const LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [Colors.transparent, Colors.black, Colors.black],
                        stops: [0.0, 0.35, 1.0],
                      ).createShader(rect);
                    },
                    blendMode: BlendMode.dstIn,
                    child: item.networkImageUrl != null && item.networkImageUrl!.isNotEmpty
                        ? (kIsWeb
                            ? Image.network(
                                item.networkImageUrl!,
                                fit: BoxFit.cover,
                              )
                            : CachedNetworkImage(
                                imageUrl: item.networkImageUrl!,
                                fit: BoxFit.cover,
                              ))
                        : Image.asset(
                            item.imageAsset!,
                            fit: BoxFit.cover,
                            filterQuality: FilterQuality.medium,
                            errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                          ),
                  ),
                ),
              ],

              // 2. Subtle decorative glow
              Positioned(
                left: -20,
                top: -20,
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              ),

              // 3. Content overlay
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Badge pill
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: item.badgeBgColor,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Text(
                        isRu ? item.badgeTextRu : item.badgeTextTm,
                        style: GoogleFonts.nunito(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: item.badgeTextColor,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),

                    // Headline & Subtitle
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          isRu ? item.titleRu : item.titleTm,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.nunito(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            height: 1.15,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 3),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 210),
                          child: Text(
                            isRu ? item.subtitleRu : item.subtitleTm,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.nunito(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Bottom info tag (Pill)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.28),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(item.pillIcon, color: const Color(0xFFFFD500), size: 13),
                          const SizedBox(width: 4),
                          Text(
                            isRu ? item.pillTextRu : item.pillTextTm,
                            style: GoogleFonts.nunito(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 10,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ],
                      ),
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
