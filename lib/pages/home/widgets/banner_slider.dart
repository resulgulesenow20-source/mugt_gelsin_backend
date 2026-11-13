import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/models/campaign_model.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';

class BannerSlider extends StatefulWidget {
  final List<Campaign>? campaigns;
  final List<Restaurant> restaurants;
  final Function(String) onRestaurantSelected;
  final Function(String) onCategorySelected;

  const BannerSlider({
    super.key,
    this.campaigns,
    required this.restaurants,
    required this.onRestaurantSelected,
    required this.onCategorySelected,
  });

  @override
  State<BannerSlider> createState() => _BannerSliderState();
}

class _BannerSliderState extends State<BannerSlider> {
  late final PageController _pageController;
  late int _currentPage;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final campaigns = widget.campaigns ?? [];
    final totalCount = campaigns.length;
    
    int initialPage = totalCount > 0 ? totalCount * 100 : 0;
    _currentPage = initialPage;
    _pageController = PageController(initialPage: initialPage, viewportFraction: 0.84);

    _startAutoScroll();
  }

  void _startAutoScroll() {
    _timer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (!mounted) return;
      try {
        final nav = Provider.of<NavigationProvider>(context, listen: false);
        if (nav.selectedIndex != 2) return; // Only run when on Home tab
      } catch (_) {}

      final campaigns = widget.campaigns ?? [];
      int totalItems = campaigns.length;
      if (totalItems <= 1) return;

      _currentPage++;

      if (_pageController.hasClients) {
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOut,
        );
      }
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
    final campaigns = widget.campaigns ?? [];
    if (campaigns.isEmpty) {
      return const SizedBox.shrink();
    }
    final totalCount = campaigns.length;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 168,
          child: PageView.builder(
            clipBehavior: Clip.none,
            controller: _pageController,
            onPageChanged: (index) {
              _currentPage = index;
            },
            itemBuilder: (context, index) {
              final realIndex = index % totalCount;
              final bannerItem = _buildCampaignItem(campaigns[realIndex], realIndex, totalCount);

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
                  // Ortadaki aktif karta dokunmadan, arkadaki kartları dengeli yaklaştırıp arayı bir tık açıyoruz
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
                child: bannerItem,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCampaignItem(Campaign camp, int itemIndex, int totalCount) {
    final bool hasImage = camp.imageUrl != null && camp.imageUrl!.isNotEmpty;
    
    return Consumer<LanguageProvider>(
        builder: (context, lang, child) => GestureDetector(
          onTap: () {
            if (camp.shopId.isNotEmpty) {
              widget.onRestaurantSelected(camp.shopId);
            }
          },
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: const Color(0xFF2B0F6B),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                children: [
                  if (hasImage) ...[
                    Positioned.fill(
                      child: kIsWeb && camp.imageUrl!.startsWith('http')
                          ? Image.network(
                              camp.imageUrl!,
                              fit: BoxFit.cover,
                              loadingBuilder: (context, child, progress) {
                                if (progress == null) return child;
                                return const Center(
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                );
                              },
                              errorBuilder: (context, error, stackTrace) => const Center(
                                child: Icon(Icons.broken_image, size: 50, color: Colors.grey),
                              ),
                            )
                          : camp.imageUrl!.startsWith('http')
                              ? CachedNetworkImage(
                                  imageUrl: camp.imageUrl!,
                                  fit: BoxFit.cover,
                                  memCacheWidth: 600,
                                  placeholder: (context, url) => const Center(
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  ),
                                  errorWidget: (context, url, error) => const Center(
                                    child: Icon(Icons.broken_image, size: 50, color: Colors.grey),
                                  ),
                                )
                              : Image.asset(
                                  camp.imageUrl!,
                                  fit: BoxFit.cover,
                                  cacheWidth: kIsWeb ? null : 600,
                                  errorBuilder: (context, error, stackTrace) => const Center(
                                    child: Icon(Icons.broken_image, size: 50, color: Colors.grey),
                                  ),
                                ),
                    ),
                  ] else
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 20.0),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 5,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  lang.isRu ? "ВКУСНЫЕ БЛЮДА" : "TAGAMLY NAHARLAR",
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                Text(
                                  lang.isRu ? "У ВАС ДОМА!" : "GAPA ÇENLI!",
                                  style: const TextStyle(
                                    color: Color(0xFFFFD700),
                                    fontSize: 24,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  lang.isRu
                                      ? "Быстрая и надежная доставка\nиз ваших любимых ресторанов."
                                      : "Halaýan restoranlaryňyzdan\nçalt we ygtybarly eltip bermek.",
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                    height: 1.2,
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.28),
                                      width: 0.8,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.delivery_dining, color: Colors.white, size: 16),
                                      const SizedBox(width: 5),
                                      Text(
                                        lang.isRu ? "БЕСПЛАТНАЯ ДОСТАВКА" : "MUGT ELTIP BERMEK",
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 10.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            flex: 4,
                            child: Image.asset(
                              'assets/images/hamburger.png',
                              fit: BoxFit.contain,
                              alignment: Alignment.centerRight,
                              errorBuilder: (context, error, stackTrace) => const Icon(
                                Icons.fastfood,
                                color: Colors.white24,
                                size: 80,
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
    );
  }
}
