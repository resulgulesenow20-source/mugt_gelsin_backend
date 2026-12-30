import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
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
    MarketPromoItem(
      id: 'market_promo_1',
      badgeTextTm: '',
      badgeTextRu: '',
      badgeBgColor: Color(0xFFFFD500),
      badgeTextColor: Color(0xFF2B0F6B),
      titleTm: '',
      titleRu: '',
      subtitleTm: '',
      subtitleRu: '',
      pillTextTm: '',
      pillTextRu: '',
      pillIcon: Icons.local_grocery_store_rounded,
      gradientColors: [Color(0xFF3A0D96), Color(0xFF531ABF), Color(0xFF6D28D9)],
      imageAsset: 'assets/images/promo_market_01.png',
      categoryId: 'Miwe & Gök önüm',
    ),
    MarketPromoItem(
      id: 'market_promo_2',
      badgeTextTm: '',
      badgeTextRu: '',
      badgeBgColor: Color(0xFFFFD500),
      badgeTextColor: Color(0xFF2B0F6B),
      titleTm: '',
      titleRu: '',
      subtitleTm: '',
      subtitleRu: '',
      pillTextTm: '',
      pillTextRu: '',
      pillIcon: Icons.bakery_dining_rounded,
      gradientColors: [Color(0xFF3A0D96), Color(0xFF531ABF), Color(0xFF6D28D9)],
      imageAsset: 'assets/images/promo_market_02.png',
      categoryId: 'Süýt & Ertirlik',
    ),
    MarketPromoItem(
      id: 'market_promo_3',
      badgeTextTm: '',
      badgeTextRu: '',
      badgeBgColor: Color(0xFFFFD500),
      badgeTextColor: Color(0xFF2B0F6B),
      titleTm: '',
      titleRu: '',
      subtitleTm: '',
      subtitleRu: '',
      pillTextTm: '',
      pillTextRu: '',
      pillIcon: Icons.local_drink_rounded,
      gradientColors: [Color(0xFF3A0D96), Color(0xFF531ABF), Color(0xFF6D28D9)],
      imageAsset: 'assets/images/promo_market_03.png',
      categoryId: 'Içgiler & Suw',
    ),
    MarketPromoItem(
      id: 'market_promo_4',
      badgeTextTm: '',
      badgeTextRu: '',
      badgeBgColor: Color(0xFFFFD500),
      badgeTextColor: Color(0xFF2B0F6B),
      titleTm: '',
      titleRu: '',
      subtitleTm: '',
      subtitleRu: '',
      pillTextTm: '',
      pillTextRu: '',
      pillIcon: Icons.cake_rounded,
      gradientColors: [Color(0xFF3A0D96), Color(0xFF531ABF), Color(0xFF6D28D9)],
      imageAsset: 'assets/images/promo_market_04.png',
      categoryId: 'Süýjülik',
    ),
    MarketPromoItem(
      id: 'market_promo_5',
      badgeTextTm: '',
      badgeTextRu: '',
      badgeBgColor: Color(0xFFFFD500),
      badgeTextColor: Color(0xFF2B0F6B),
      titleTm: '',
      titleRu: '',
      subtitleTm: '',
      subtitleRu: '',
      pillTextTm: '',
      pillTextRu: '',
      pillIcon: Icons.delivery_dining_rounded,
      gradientColors: [Color(0xFF3A0D96), Color(0xFF531ABF), Color(0xFF6D28D9)],
      imageAsset: 'assets/images/promo_market_05.png',
      categoryId: 'all',
    ),
  ];

  late PageController _pageController;
  late int _currentPage;
  Timer? _timer;
  final List<MarketPromoItem> _items = List.from(_defaultItems);

  @override
  void initState() {
    super.initState();
    _initController();
    _startAutoScroll();
  }

  void _initController() {
    final totalCount = _items.length;
    int initialPage = totalCount > 0 ? totalCount * 100 : 0;
    _currentPage = initialPage;
    _pageController = PageController(initialPage: initialPage, viewportFraction: 0.84);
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
      height: 168,
      child: PageView.builder(
        clipBehavior: Clip.none,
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
    // Özel tam ekran tasarlanan Market kartı (veya yüklenmiş görsel afiş)
    final bool isNetworkBanner = item.networkImageUrl != null && item.networkImageUrl!.isNotEmpty;
    final bool isFullBleedAsset = item.imageAsset != null &&
        item.imageAsset!.isNotEmpty &&
        item.titleTm.isEmpty &&
        item.titleRu.isEmpty;

    if (isNetworkBanner || isFullBleedAsset) {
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
            color: const Color(0xFF531ABF),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF531ABF).withValues(alpha: 0.16),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: isNetworkBanner
                ? (kIsWeb
                    ? Image.network(
                        item.networkImageUrl!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      )
                    : CachedNetworkImage(
                        imageUrl: item.networkImageUrl!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        errorWidget: (_, _, _) => const SizedBox.shrink(),
                      ))
                : Image.asset(
                    item.imageAsset!,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                    cacheWidth: kIsWeb ? null : 800,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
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
