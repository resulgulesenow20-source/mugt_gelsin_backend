import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:mugut_gelsin/models/campaign_model.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import '../../market/market_directory_page.dart';
import '../../taxi/gelsin_taxi_page.dart';
import '../../water/gelsin_su_page.dart';
import '../../dashboard/widgets/lucky_wheel_dialog.dart';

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

  static final List<Campaign> _defaultCampaigns = [
    Campaign(
      id: 'default_1',
      shopId: '',
      title: 'Gelsin Taksi',
      description: 'Ynamly Sürüjiler & Çalt Şäher Taksisi',
      type: 'fixed',
      value: 0,
      minAmount: 0,
      isActive: true,
      imageUrl: 'assets/images/01_gelsin_taksi.png',
    ),
    Campaign(
      id: 'default_2',
      shopId: '',
      title: 'Gelsin Suw',
      description: '19L Arassa Suw / Mugt Eltip Bermek',
      type: 'fixed',
      value: 0,
      minAmount: 0,
      isActive: true,
      imageUrl: 'assets/images/02_gelsin_suw.png',
    ),
    Campaign(
      id: 'default_3',
      shopId: '',
      title: 'Gelsin Market',
      description: 'Täze Ertirlik & Her Günki Önümler',
      type: 'fixed',
      value: 0,
      minAmount: 0,
      isActive: true,
      imageUrl: 'assets/images/03_gelsin_market.png',
    ),
    Campaign(
      id: 'default_4',
      shopId: '',
      title: 'Gelsin Restoran',
      description: 'Gyzgyn Naharlar & Milli Tagamlar',
      type: 'fixed',
      value: 0,
      minAmount: 0,
      isActive: true,
      imageUrl: 'assets/images/04_gelsin_restoran.png',
    ),
    Campaign(
      id: 'default_5',
      shopId: '',
      title: 'İtalyan Pizza',
      description: 'Gyzgyn & Hakyky İtalýan Pizzalary',
      type: 'fixed',
      value: 0,
      minAmount: 0,
      isActive: true,
      imageUrl: 'assets/images/05_italyan_pizza.png',
    ),
    Campaign(
      id: 'default_6',
      shopId: '',
      title: 'Gurme Burger',
      description: 'Çirkin Tagamly Gurme Burgerler',
      type: 'fixed',
      value: 0,
      minAmount: 0,
      isActive: true,
      imageUrl: 'assets/images/06_gurme_burger.png',
    ),
    Campaign(
      id: 'default_7',
      shopId: '',
      title: 'Hatay Döner',
      description: 'Özel Döner Menýulary',
      type: 'fixed',
      value: 0,
      minAmount: 0,
      isActive: true,
      imageUrl: 'assets/images/07_hatay_doner.png',
    ),
    Campaign(
      id: 'default_8',
      shopId: '',
      title: 'Milli Kebap',
      description: 'Közde Bişen Şireli Kebaplar',
      type: 'fixed',
      value: 0,
      minAmount: 0,
      isActive: true,
      imageUrl: 'assets/images/08_milli_kebap.png',
    ),
    Campaign(
      id: 'default_9',
      shopId: '',
      title: 'Bagt Çarhy',
      description: 'Çarhyny Aýla & Sowgatlar Ut',
      type: 'fixed',
      value: 0,
      minAmount: 0,
      isActive: true,
      imageUrl: 'assets/images/09_bagt_carhy.png',
    ),
  ];

  List<Campaign> get _effectiveCampaigns {
    final active = (widget.campaigns ?? []).where((c) => c.isActive).toList();
    if (active.isNotEmpty) {
      return active;
    }
    return _defaultCampaigns;
  }

  @override
  void initState() {
    super.initState();
    final campaigns = _effectiveCampaigns;
    final totalCount = campaigns.length;
    
    int initialPage = totalCount > 0 ? totalCount * 100 : 0;
    _currentPage = initialPage;
    _pageController = PageController(initialPage: initialPage, viewportFraction: 0.84);

    _startAutoScroll();
  }

  void _startAutoScroll() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (!mounted) return;
      try {
        final nav = Provider.of<NavigationProvider>(context, listen: false);
        if (nav.selectedIndex != 2) return; // Only run when on Home tab
      } catch (_) {}

      final campaigns = _effectiveCampaigns;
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
  void didUpdateWidget(covariant BannerSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.campaigns != oldWidget.campaigns) {
      final currentList = _effectiveCampaigns;
      if (currentList.length > 1 && (_timer == null || !_timer!.isActive)) {
        _startAutoScroll();
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final campaigns = _effectiveCampaigns;
    final totalCount = campaigns.length;
    if (totalCount == 0) {
      return const SizedBox.shrink();
    }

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

  void _handleBannerTap(BuildContext context, Campaign camp) {
    if (camp.shopId.isNotEmpty) {
      widget.onRestaurantSelected(camp.shopId);
      return;
    }

    if (camp.id == 'default_1') {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const GelsinTaxiPage()));
    } else if (camp.id == 'default_2') {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const GelsinSuPage()));
    } else if (camp.id == 'default_3') {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const MarketDirectoryPage()));
    } else if (camp.id == 'default_5') {
      widget.onCategorySelected('Pizza');
    } else if (camp.id == 'default_6') {
      widget.onCategorySelected('Burger');
    } else if (camp.id == 'default_7') {
      widget.onCategorySelected('Döner');
    } else if (camp.id == 'default_8') {
      widget.onCategorySelected('Kebap');
    } else if (camp.id == 'default_9') {
      LuckyWheelDialog.show(context);
    }
  }

  Widget _buildCampaignItem(Campaign camp, int itemIndex, int totalCount) {
    final bool hasImage = camp.imageUrl != null && camp.imageUrl!.isNotEmpty;
    
    return Consumer<LanguageProvider>(
        builder: (context, lang, child) => GestureDetector(
          onTap: () => _handleBannerTap(context, camp),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (hasImage) ...[
                    Positioned.fill(
                      child: kIsWeb && camp.imageUrl!.startsWith('http')
                          ? Image.network(
                              camp.imageUrl!,
                              fit: BoxFit.cover,
                              loadingBuilder: (context, child, progress) {
                                if (progress == null) return child;
                                return Container(
                                  color: const Color(0xFFF8FAFC),
                                  child: const Center(
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF6D28D9)),
                                  ),
                                );
                              },
                              errorBuilder: (context, error, stackTrace) => Container(
                                color: const Color(0xFFF8FAFC),
                                child: const Center(
                                  child: Icon(Icons.broken_image_rounded, size: 40, color: Color(0xFF94A3B8)),
                                ),
                              ),
                            )
                          : camp.imageUrl!.startsWith('http')
                              ? CachedNetworkImage(
                                  imageUrl: camp.imageUrl!,
                                  fit: BoxFit.cover,
                                  memCacheWidth: 800,
                                  placeholder: (context, url) => Container(
                                    color: const Color(0xFFF8FAFC),
                                    child: const Center(
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF6D28D9)),
                                    ),
                                  ),
                                  errorWidget: (context, url, error) => Container(
                                    color: const Color(0xFFF8FAFC),
                                    child: const Center(
                                      child: Icon(Icons.broken_image_rounded, size: 40, color: Color(0xFF94A3B8)),
                                    ),
                                  ),
                                )
                              : Image.asset(
                                  camp.imageUrl!,
                                  fit: BoxFit.cover,
                                  cacheWidth: kIsWeb ? null : 800,
                                  errorBuilder: (context, error, stackTrace) => Container(
                                    color: const Color(0xFFF8FAFC),
                                    child: const Center(
                                      child: Icon(Icons.broken_image_rounded, size: 40, color: Color(0xFF94A3B8)),
                                    ),
                                  ),
                                ),
                    ),
                  ] else ...[
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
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
                                  camp.title.isNotEmpty ? camp.title : (lang.isRu ? "ВКУСНЫЕ БЛЮДА" : "TAGAMLY NAHARLAR"),
                                  style: const TextStyle(
                                    color: Color(0xFF1E293B),
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  camp.description.isNotEmpty ? camp.description : (lang.isRu ? "Быстрая доставка" : "Çalt eltip bermek"),
                                  style: const TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 13,
                                    height: 1.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
    );
  }
}
