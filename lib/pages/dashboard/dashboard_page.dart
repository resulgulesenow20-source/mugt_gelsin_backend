import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:mugut_gelsin/models/campaign_model.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/services/api_service.dart';
import 'package:mugut_gelsin/pages/restaurant/restaurant_detail_page.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:mugut_gelsin/providers/notification_provider.dart';
import 'package:mugut_gelsin/providers/address_provider.dart';
import 'package:mugut_gelsin/providers/region_provider.dart';
import 'package:mugut_gelsin/pages/home/notifications_page.dart';
import 'package:mugut_gelsin/pages/market/market_directory_page.dart';
import 'widgets/lucky_wheel_dialog.dart';
import 'package:mugut_gelsin/pages/home/daily_offers_page.dart';
import 'package:mugut_gelsin/pages/water/gelsin_su_page.dart';
import 'package:mugut_gelsin/pages/taxi/gelsin_taxi_page.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart';
import 'package:mugut_gelsin/pages/profile/my_addresses_page.dart';
import 'package:mugut_gelsin/pages/home/widgets/region_selection_dialog.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  static const int _bannerLoopBase = 6000;
  late final PageController _bannerController;
  final ValueNotifier<int> _currentBannerIndex = ValueNotifier<int>(0);
  Timer? _bannerTimer;
  static const int _defaultBannerCount = 5;

  List<Campaign> _liveBanners = [];
  StreamSubscription<QuerySnapshot>? _bannersSubscription;
  List<Restaurant> _allRestaurants = [];

  int get _bannerCount => _liveBanners.isNotEmpty ? _liveBanners.length : _defaultBannerCount;

  @override
  void initState() {
    super.initState();
    _bannerController = PageController(initialPage: _bannerLoopBase);
    _listenLiveBanners();
    _loadRestaurants();
  }

  void _loadRestaurants() {
    ApiService().fetchRestaurants().then((res) {
      if (mounted) setState(() => _allRestaurants = res);
    }).catchError((_) {});
  }

  void _listenLiveBanners() {
    _bannersSubscription = FirebaseFirestore.instance
        .collection('Kampanyalar')
        .snapshots()
        .listen((snapshot) {
      final List<Campaign> loaded = [];
      for (final doc in snapshot.docs) {
        try {
          final data = doc.data();
          final bool isAppBanner = data['is_app_banner'] == true || data['is_app_banner'] == 'true';
          final bool isActive = data['isActive'] == true || data['is_active'] == true || data['isActive'] == 'true' || data['is_active'] == 'aktif';
          final String? img = data['imageUrl'] ?? data['image'] ?? data['image_url'];
          final String placement = (data['placement'] ?? data['target_section'] ?? '').toString().toLowerCase().trim();
          final bool isForDashboard = placement.isEmpty || placement == 'dashboard' || placement == 'all' || placement == 'teklipler';

          if (isActive && isAppBanner && isForDashboard && img != null && img.isNotEmpty) {
            loaded.add(Campaign.fromFirestore(doc));
          }
        } catch (e) {
          debugPrint("Banner parse error: $e");
        }
      }

      if (mounted) {
        setState(() {
          _liveBanners = loaded;
        });
        _startBannerTimer();
      }
    }, onError: (err) {
      debugPrint("Banner stream error: $err");
      ApiService().fetchCampaigns().then((camps) {
        if (mounted && camps.isNotEmpty) {
          setState(() {
            _liveBanners = camps.where((c) {
              final p = c.placement.toLowerCase().trim();
              return p.isEmpty || p == 'dashboard' || p == 'all' || p == 'teklipler';
            }).toList();
          });
          _startBannerTimer();
        }
      }).catchError((_) {});
    });
  }

  void _startBannerTimer() {
    _bannerTimer?.cancel();
    final count = _bannerCount;
    if (count <= 1) return;

    _bannerTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (!mounted) return;
      try {
        final nav = Provider.of<NavigationProvider>(context, listen: false);
        if (nav.selectedIndex != 0) return; // Sleep when not on Dashboard tab
      } catch (_) {}
      if (_bannerController.hasClients) {
        final currentPage = _bannerController.page?.round() ?? _bannerLoopBase;
        _bannerController.animateToPage(
          currentPage + 1,
          duration: const Duration(milliseconds: 550),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _bannersSubscription?.cancel();
    _bannerController.dispose();
    _currentBannerIndex.dispose();
    super.dispose();
  }

  void _openRestaurantForBanner(String shopId) {
    if (shopId.isEmpty) return;
    try {
      final res = _allRestaurants.where((r) => r.id == shopId || r.docId == shopId).firstOrNull;
      if (res != null) {
        Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute(builder: (_) => RestaurantDetailPage(restaurant: res)),
        );
        return;
      }
    } catch (_) {}
    context.read<NavigationProvider>().switchToHomeNormal();
  }

  Widget _buildDynamicBannerItem(Campaign camp, BuildContext context, int itemIndex, {double height = 168}) {
    final hasImg = camp.imageUrl != null && camp.imageUrl!.isNotEmpty;

    return GestureDetector(
      onTap: () {
        if (camp.shopId.isNotEmpty) {
          _openRestaurantForBanner(camp.shopId);
        }
      },
      child: Container(
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: Colors.white,
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1E1B4B).withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (hasImg)
                kIsWeb
                    ? Image.network(
                        camp.imageUrl!,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return Container(
                            color: const Color(0xFFF1F5F9),
                            child: const Center(
                              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF9333EA)),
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
                    : CachedNetworkImage(
                        imageUrl: camp.imageUrl!,
                        fit: BoxFit.cover,
                        memCacheWidth: 1000,
                        placeholder: (context, url) => Container(
                          color: const Color(0xFFF1F5F9),
                          child: const Center(
                            child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF9333EA)),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: const Color(0xFFF8FAFC),
                          child: const Center(
                            child: Icon(Icons.broken_image_rounded, size: 40, color: Color(0xFF94A3B8)),
                          ),
                        ),
                      )
              else
                Container(
                  color: const Color(0xFF6D28D9),
                  padding: const EdgeInsets.all(16),
                  alignment: Alignment.center,
                  child: Text(
                    camp.title,
                    style: GoogleFonts.nunito(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openGelsinMarket(BuildContext context) async {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const MarketDirectoryPage(),
      ),
    );
  }


  void _showDailyDealsSheet(BuildContext context) {
    final lang = context.read<LanguageProvider>();
    final isRu = lang.selectedLang == 'RU';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isDismissible: true,
      enableDrag: true,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFF0EB),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Image.asset(
                    'assets/images/tag_3d_icon.png',
                    height: 52,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                isRu ? "Предложения дня" : "Günüň aýratyn teklipleri",
                style: GoogleFonts.nunito(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFF1C0D43),
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD500).withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isRu ? "🔥 Скидки до -50% на топовые блюда" : "🔥 Saýlama tagamlara -%50 çenli arzanlaşyk",
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFFB45309),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                isRu
                    ? "Заказывайте любимые блюда со специальными скидками и бесплатной доставкой прямо сейчас!"
                    : "Söýgüli tagamlaryňyzy ýörite arzanlaşyklar we mugt eltip bermek hyzmaty bilen häzir sargyt ediň!",
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(
                  fontSize: 13.5,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF6E52BE),
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const DailyOffersPage(),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2B0F6B),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.restaurant_menu_rounded, color: Color(0xFFFFD500), size: 20),
                      const SizedBox(width: 8),
                      Text(
                        isRu ? "Перейти к меню" : "Teklipleri gör",
                        style: GoogleFonts.nunito(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLightHeroBannerItem(int index, BuildContext context, LanguageProvider lang, {double height = 168}) {
    final isRu = lang.selectedLang == 'RU';
    final isTr = lang.selectedLang == 'TR';
    final safeIdx = index % _bannerCount;

    String badgeText;
    Color badgeColor;
    Color themeColor;
    Color accentTint;
    Color glowColor;
    String line1;
    String line2;
    String subtitle;
    String buttonText;
    String imagePath;
    VoidCallback onTap;

    if (safeIdx == 0) {
      // 1. Gelsin Market - Ertirlik & Gündelik
      badgeText = "GELSIN MARKET";
      badgeColor = const Color(0xFF6D28D9); // Mor
      themeColor = const Color(0xFF531ABF);
      accentTint = const Color(0xFFF5F3FF);
      glowColor = const Color(0xFF8B5CF6).withValues(alpha: 0.15);
      line1 = isRu ? "Свежий завтрак &" : (isTr ? "Taze kahvaltılık &" : "Täze Ertirlik &");
      line2 = isRu ? "Продукты на дом!" : (isTr ? "Market ürünleri!" : "Her Günki Önümler!");
      subtitle = isRu ? "Молоко, сыр, фрукты и овощи" : (isTr ? "Süt, peynir ve taze meyveler" : "Süýt, peýnir, ýumurtga we miweler");
      buttonText = isRu ? "В маркет" : (isTr ? "Markete git" : "Markete git");
      imagePath = 'assets/images/clean_hd_market.png';
      onTap = () => _openGelsinMarket(context);
    } else if (safeIdx == 1) {
      // 2. Gelsin Restoran - Naharlar & Milli Tagamlar
      badgeText = "GELSIN RESTORAN";
      badgeColor = const Color(0xFFD97706); // Amber
      themeColor = const Color(0xFFD97706);
      accentTint = const Color(0xFFFFFBEB);
      glowColor = const Color(0xFFF59E0B).withValues(alpha: 0.15);
      line1 = isRu ? "Горячие блюда &" : (isTr ? "Sıcak lezzetler &" : "Gyzgyn Naharlar &");
      line2 = isRu ? "Любимые рестораны!" : (isTr ? "Milli yemekler!" : "Milli Tagamlar!");
      subtitle = isRu ? "Лучшие рестораны города с доставкой" : (isTr ? "Şehrin en iyi restoranları kapında" : "Şäheriň iň gowy restoranlary gapyňyzda");
      buttonText = isRu ? "В меню" : (isTr ? "Menüye git" : "Naharlary gör");
      imagePath = 'assets/images/clean_hd_food.png';
      onTap = () => context.read<NavigationProvider>().switchToHomeNormal();
    } else if (safeIdx == 2) {
      // 3. Gelsin Suw - 19L Tebigy Agyz Suwy
      badgeText = "GELSIN SUW";
      badgeColor = const Color(0xFF0284C7); // Mavi
      themeColor = const Color(0xFF0284C7);
      accentTint = const Color(0xFFF0F9FF);
      glowColor = const Color(0xFF38BDF8).withValues(alpha: 0.15);
      line1 = isRu ? "19L Чистая вода" : (isTr ? "19L Temiz su" : "19L Arassa Suw");
      line2 = isRu ? "С доставкой на дом!" : (isTr ? "Ücretsiz kapında!" : "Mugt Eltip Bermek!");
      subtitle = isRu ? "Кристально чистая питьевая вода" : (isTr ? "Buz gibi berrak ve kaliteli" : "Buz ýaly dury, sagdyn we tebigy suw");
      buttonText = isRu ? "Заказать воду" : (isTr ? "Su siparişi" : "Suw sargyt et");
      imagePath = 'assets/images/clean_hd_su.png';
      onTap = () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GelsinSuPage()));
    } else if (safeIdx == 3) {
      // 4. Gelsin Taksi - Amatly Şäher Taksisi
      badgeText = "GELSIN TAKSI";
      badgeColor = const Color(0xFFCA8A04); // Altın
      themeColor = const Color(0xFFCA8A04);
      accentTint = const Color(0xFFFEFCE8);
      glowColor = const Color(0xFFEAB308).withValues(alpha: 0.18);
      line1 = isRu ? "Быстрое такси &" : (isTr ? "Hızlı taksi &" : "Ynamly Sürüjiler &");
      line2 = isRu ? "Выгодные поездки!" : (isTr ? "Konforlu ulaşım!" : "Çalt Şäher Taksisi!");
      subtitle = isRu ? "Комфортные поездки по гороdu" : (isTr ? "Balkanabat içi en uygun fiyatlar" : "Balkanabat boýunça iň amatly nyrhlar");
      buttonText = isRu ? "Вызвать такси" : (isTr ? "Taksi çağır" : "Taksi çagyr");
      imagePath = 'assets/images/clean_hd_taxi.png';
      onTap = () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GelsinTaxiPage()));
    } else {
      // 5. Bagt Çarhy - Günüň Aýratyn Sowgatlary
      badgeText = "GÜNÜŇ TEKLİBİ";
      badgeColor = const Color(0xFF7C3AED); // Menekşe
      themeColor = const Color(0xFF7C3AED);
      accentTint = const Color(0xFFFAF5FF);
      glowColor = const Color(0xFF8B5CF6).withValues(alpha: 0.18);
      line1 = isRu ? "Крути Колесо &" : (isTr ? "Hediye çarkını çevir &" : "Sowgat Çarhyny Aýla &");
      line2 = isRu ? "Выигрывай призы!" : (isTr ? "Ödülleri topla!" : "Sowgatlar Ut!");
      subtitle = isRu ? "Каждый день купоны и подарки" : (isTr ? "Her gün 100 TMT kupon ve indirim" : "Her gün 100 TMT kupon we mugt tagamlar");
      buttonText = isRu ? "Крутить" : (isTr ? "Çarkı çevir" : "Çarhy aýla");
      imagePath = 'assets/images/lucky_wheel_3d_hd.png';
      onTap = () => LuckyWheelDialog.show(context);
    }

    final double heroImgW = (height * 0.90).clamp(145.0, 185.0);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            colors: [
              Colors.white,
              accentTint.withValues(alpha: 0.65),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1E1B4B).withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            children: [
              // Yumşak reňkli fon yşygy (arka planda)
              Positioned(
                right: -10,
                top: 10,
                width: heroImgW,
                height: heroImgW,
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: glowColor,
                  ),
                ),
              ),

              // Sağ taraftaki Doğal / 3D İllüstrasyon (Tamamen saydam ve kesintisiz)
              Positioned(
                right: 8,
                top: 6,
                bottom: 6,
                width: heroImgW,
                child: Center(
                  child: Image.asset(
                    imagePath,
                    cacheWidth: 480,
                    gaplessPlayback: true,
                    fit: BoxFit.contain,
                    alignment: Alignment.centerRight,
                    filterQuality: FilterQuality.high,
                  ),
                ),
              ),

              // Sol taraftaki Rozet (Badge), Başlık & Buton
              Positioned(
                left: 16,
                top: 14,
                bottom: 14,
                right: heroImgW + 6,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // 1. Üst Rozet / Kategori Etiketi
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: badgeColor.withValues(alpha: 0.25),
                          width: 1.0,
                        ),
                      ),
                      child: Text(
                        badgeText,
                        style: GoogleFonts.nunito(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          color: badgeColor,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),

                    // 2. İki Satırlı Vurucu Başlık & Açıklama
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          line1,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.nunito(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFF0F172A),
                            height: 1.15,
                            letterSpacing: -0.3,
                          ),
                        ),
                        Text(
                          line2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.nunito(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w900,
                            color: themeColor,
                            height: 1.15,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.nunito(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),

                    // 3. Parlak Oval Buton
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 6.5),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFFFFD500),
                            Color(0xFFFFC000),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFFD500).withValues(alpha: 0.35),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            buttonText,
                            style: GoogleFonts.nunito(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF1E1B4B),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            size: 13,
                            color: Color(0xFF1E1B4B),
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
  Widget _buildSuperServiceCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required String imageAsset,
    required List<Color> bgGradients,
    required VoidCallback onTap,
    double height = 160,
  }) {
    final double cardGlowW = (height * 0.78).clamp(120.0, 158.0);
    final double cardGlowH = (height * 0.66).clamp(100.0, 134.0);
    final double cardImgW = (height * 0.76).clamp(118.0, 155.0);
    final double cardImgH = (height * 0.62).clamp(96.0, 128.0);

    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Container(
          height: height,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: const Color(0xFFECEEF2),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2B0F6B).withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // 1. Arka plan yumşak reňkli tolkunlar
                Positioned(
                  right: -15,
                  bottom: -15,
                  width: cardGlowW,
                  height: cardGlowH,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(55),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: bgGradients,
                      ),
                    ),
                  ),
                ),

                // 2. Täze Yüklenen Ýokary Hilli 3D Görsel
                Positioned(
                  right: -2,
                  bottom: 0,
                  width: cardImgW,
                  height: cardImgH,
                  child: Image.asset(
                    imageAsset,
                    cacheWidth: 480,
                    gaplessPlayback: true,
                    fit: BoxFit.contain,
                    alignment: Alignment.bottomRight,
                    filterQuality: FilterQuality.high,
                  ),
                ),

                // 3. Sol Üst: Mor tegelekde sary ikon + Başlyk & Düşündiriş
                Positioned(
                  left: 12,
                  top: 12,
                  right: 6,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: const BoxDecoration(
                              color: Color(0xFF330C82), // Görseldäki mor
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              icon,
                              color: const Color(0xFFFFD500), // Görseldäki sary
                              size: 16,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.nunito(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: const Color(0xFF0F172A),
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.nunito(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF64748B),
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),

                // 4. Sağ Alt: Ak tegelek içindäki mor ok düwmesi
                Positioned(
                  right: 10,
                  bottom: 10,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.14),
                          blurRadius: 5,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 15,
                        color: Color(0xFF330C82),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }




  Widget _buildModernServiceCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required String imagePath,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 104,
          padding: const EdgeInsets.fromLTRB(13, 10, 8, 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFEDE9FE), width: 1.0),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2B0F6B).withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Sol Yazılar
              Positioned(
                left: 0,
                top: 0,
                right: 68,
                bottom: 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.nunito(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF1C0D43),
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.nunito(
                        fontSize: 10.5,
                        height: 1.25,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),

              // Sağ 3D İllüstrasyon
              Positioned(
                right: 20,
                top: 2,
                bottom: 4,
                width: 68,
                child: Center(
                  child: Image.asset(
                    imagePath,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                  ),
                ),
              ),

              // Sağ alt dairesel ok butonu
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 25,
                  height: 25,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF1EEFB),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_forward_rounded,
                    size: 13,
                    color: Color(0xFF4A2393),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionChip({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7.5),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFEDE9FE), width: 1.0),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2B0F6B).withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: Color(0xFF4A2393),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: Colors.white, size: 14),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.nunito(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1C0D43),
                  ),
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFF9CA3AF), size: 15),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroPromoBanner({
    required BuildContext context,
    required List<Color> gradientColors,
    required String headlineWhite,
    required String headlineYellow,
    required String subtitle,
    required String buttonText,
    required Widget imageWidget,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradientColors,
            ),
          ),
          child: Stack(
            clipBehavior: Clip.none,
          children: [
            // Ambient soft glow
            Positioned(
              right: -30,
              top: -30,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
            ),
            Positioned(
              left: -40,
              bottom: -40,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.04),
                ),
              ),
            ),

            // Right-side prominent 3D graphic
            Positioned(
              right: 8,
              top: 10,
              bottom: 15,
              width: 185,
              child: Center(
                child: imageWidget,
              ),
            ),

            // Left-side typography & Yellow CTA Button (matching Image 1)
            Positioned(
              left: 20,
              top: 15,
              bottom: 20,
              right: 180,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  RichText(
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    text: TextSpan(
                      style: GoogleFonts.nunito(
                        fontSize: 22.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        height: 1.15,
                        letterSpacing: -0.4,
                      ),
                      children: [
                        TextSpan(text: headlineWhite),
                        TextSpan(
                          text: headlineYellow,
                          style: const TextStyle(
                            color: Color(0xFFFFD500), // Gelsin sarı
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.nunito(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.9),
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 13),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8.5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFD500),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.18),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          buttonText,
                          style: GoogleFonts.nunito(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFF1F0842),
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 14,
                          color: Color(0xFF1F0842),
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

  Widget _buildSpecialOfferCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required String imagePath,
    required List<Color> gradientColors,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 142,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradientColors,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: gradientColors.last.withValues(alpha: 0.35),
                blurRadius: 9,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(9, 10, 9, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Center(
                        child: Image.asset(
                          imagePath,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.nunito(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.nunito(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFFFFD500),
                            ),
                          ),
                        ),
                        Container(
                          width: 17,
                          height: 17,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_forward_rounded,
                            size: 10,
                            color: Color(0xFF2B0F6B),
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

  List<Widget> _buildHeroBanners(BuildContext context, bool isRu) {
    const purpleGradient = [
      Color(0xFF522AB1),
      Color(0xFF381282),
      Color(0xFF260A5C),
    ];

    return [
      // 1. Gelsin Ana Hero Banner (Görsel 3 ile %100 birebir)
      GestureDetector(
        onTap: () {
          context.read<NavigationProvider>().switchToHomeNormal();
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Image.asset(
            'assets/images/hero_banner_gundelik.png',
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
          ),
        ),
      ),

      // 2. Gelsin Nahar
      _buildHeroPromoBanner(
        context: context,
        gradientColors: purpleGradient,
        headlineWhite: isRu ? "Вкусная еда\nк вашему\n" : "Lezzetli naharlar\nöýüňize\n",
        headlineYellow: isRu ? "столу!" : "gelsin!",
        subtitle: isRu ? "Блюда любимых ресторанов." : "Söýgüli restoranlaryň tagamlary.",
        buttonText: isRu ? "Заказать еду" : "Nahar sargyt et",
        imageWidget: Image.asset(
          'assets/images/clean_hd_food.png',
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
        onTap: () {
          context.read<NavigationProvider>().switchToHomeNormal();
        },
      ),

      // 3. Gelsin Market
      _buildHeroPromoBanner(
        context: context,
        gradientColors: purpleGradient,
        headlineWhite: isRu ? "Gelsin Market\nу вашего\n" : "Gelsin Market\nbilen azyklar\n",
        headlineYellow: isRu ? "пороga!" : "gapyňyzda!",
        subtitle: isRu ? "Тысячи продуктов за минуты." : "Miweler, azyk we ähli harytlar.",
        buttonText: isRu ? "В маркет" : "Markete git",
        imageWidget: Image.asset(
          'assets/images/clean_hd_market.png',
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
        onTap: () {
          _openGelsinMarket(context);
        },
      ),

      // 4. Gelsin Su
      _buildHeroPromoBanner(
        context: context,
        gradientColors: purpleGradient,
        headlineWhite: isRu ? "Чистая вода 20 Л\nс быстрой\n" : "20 LT arassa\ntebigy agyz\n",
        headlineYellow: isRu ? "доставкой!" : "suwy!",
        subtitle: isRu ? "Бесплатная доставка до двери." : "Gapyňyza mugt eltip bermek.",
        buttonText: isRu ? "Заказать воду" : "Su sargyt et",
        imageWidget: Image.asset(
          'assets/images/clean_hd_su.png',
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const GelsinSuPage()),
          );
        },
      ),

      // 5. Gelsin Taxi
      _buildHeroPromoBanner(
        context: context,
        gradientColors: purpleGradient,
        headlineWhite: isRu ? "Gelsin Taxi\nпо лучшим\n" : "Gelsin Taxi\nbilen amatly\n",
        headlineYellow: isRu ? "ценам!" : "syýahat!",
        subtitle: isRu ? "Комфортно и по лучшим ценам." : "Iň amatly nyrhlar we rahatlyk.",
        buttonText: isRu ? "Заказать такси" : "Taksi çagyr",
        imageWidget: Image.asset(
          'assets/images/clean_hd_taxi.png',
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const GelsinTaxiPage()),
          );
        },
      ),

      // 6. Gyzgyn Pizza
      _buildHeroPromoBanner(
        context: context,
        gradientColors: purpleGradient,
        headlineWhite: isRu ? "Итальянская пицца\nс доставкой\n" : "Bol peýnirli\nitalýan pizza\n",
        headlineYellow: isRu ? "на дом!" : "gapyňyza!",
        subtitle: isRu ? "Свежая, хрустящая и сочная." : "Inçejik hamyry, ýanynda salkyn içgi.",
        buttonText: isRu ? "Заказать пиццу" : "Pizza sargyt et",
        imageWidget: Image.asset(
          'assets/images/banner_pizza_hd_faded.png',
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
        onTap: () {
          context.read<NavigationProvider>().switchToHomeNormal();
        },
      ),

      // 7. Sously Döner
      _buildHeroPromoBanner(
        context: context,
        gradientColors: purpleGradient,
        headlineWhite: isRu ? "Сочный донер\nс хрустящим\n" : "Hatay usuly\ngyzgyn döner\n",
        headlineYellow: isRu ? "картофелем!" : "lezzeti!",
        subtitle: isRu ? "Специальный соус и свежее мясо." : "Ýörite sously, gyzgyn we lezzetli.",
        buttonText: isRu ? "Заказать донер" : "Döner sargyt et",
        imageWidget: Image.asset(
          'assets/images/banner_doner_hd_faded.png',
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
        onTap: () {
          context.read<NavigationProvider>().switchToHomeNormal();
        },
      ),
    ];
  }

  Widget _buildDailyOffersLuckyWheelCard({
    required BuildContext context,
    required bool isRu,
    required dynamic lang,
    double height = 132,
  }) {
    final double wheelW = (height * 1.07).clamp(138.0, 175.0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.mediumImpact();
          LuckyWheelDialog.show(context);
        },
        child: Container(
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF280654),
                Color(0xFF4A1084),
                Color(0xFF6B15A1),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF3B0D82).withValues(alpha: 0.3),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(
              color: const Color(0xFFFFD500).withValues(alpha: 0.35),
              width: 1.2,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // 1. Arka plan altın sarısı yumşak ýagtylyk
                Positioned(
                  right: -10,
                  top: -20,
                  width: wheelW + 14,
                  height: wheelW + 14,
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFFFD500).withValues(alpha: 0.12),
                    ),
                  ),
                ),
                Positioned(
                  left: -30,
                  bottom: -30,
                  width: 110,
                  height: 110,
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.05),
                    ),
                  ),
                ),

                // 2. Täze 3D Bagt Çarhy Görseli (Sag tarapda)
                Positioned(
                  right: 2,
                  top: 2,
                  bottom: 2,
                  width: wheelW,
                  child: Center(
                    child: Image.asset(
                      'assets/images/lucky_wheel_3d_hd.png',
                      cacheWidth: 420,
                      gaplessPlayback: true,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                    ),
                  ),
                ),

                // 3. Sol tarapky tekstler & düwme
                Positioned(
                  left: 16,
                  top: 12,
                  bottom: 12,
                  right: wheelW + 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Badge: GÜNÜŇ TEKLİBİ
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFE033), Color(0xFFFFB800)],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFFFB800).withValues(alpha: 0.35),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.stars_rounded, color: Color(0xFF1E1B4B), size: 12),
                            const SizedBox(width: 3),
                            Text(
                              isRu
                                  ? "ПРЕДЛОЖЕНИЕ ДНЯ"
                                  : (lang.selectedLang == 'TR' ? "GÜNÜN TEKLİFİ" : "GÜNÜŇ TEKLİBİ"),
                              style: GoogleFonts.nunito(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                color: const Color(0xFF1E1B4B),
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Başlyk
                      Text(
                        isRu
                            ? "Крути Колесо Подарков!"
                            : (lang.selectedLang == 'TR' ? "Hediye Çarkını Çevir!" : "Sowgat Çarhyny Aýla!"),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.nunito(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: -0.3,
                        ),
                      ),

                      // Düşündiriş
                      Text(
                        isRu
                            ? "Выигрывай скидки, купоны и подарки каждый день!"
                            : (lang.selectedLang == 'TR'
                                ? "Kupon, indirim ve hediyeler seni bekliyor!"
                                : "Her gün uly arzanladyşlar we sowgatlar gazan!"),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.nunito(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFFF1E6FD),
                          height: 1.2,
                        ),
                      ),

                      // Döwrebap Düwme
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.15),
                              blurRadius: 5,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              isRu ? "Крутить" : (lang.selectedLang == 'TR' ? "Çarkı Çevir" : "Çarhy Aýla"),
                              style: GoogleFonts.nunito(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: const Color(0xFF330C82),
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 13,
                              color: Color(0xFF330C82),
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    final isRu = lang.selectedLang == 'RU';

    return Scaffold(
      backgroundColor: const Color(0xFFF9F8FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF531ABF),
        elevation: 0,
        scrolledUnderElevation: 0,
        shadowColor: Colors.transparent,
        automaticallyImplyLeading: false,
        titleSpacing: 0,
        toolbarHeight: 52,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness: Brightness.dark,
          systemNavigationBarDividerColor: Colors.transparent,
        ),
        title: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox(
            height: 52,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // 1. TAM ORTALANMIŞ LOGO (gelsin + seniň üçin)
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        "gelsin",
                        style: GoogleFonts.nunito(
                          color: const Color(0xFFFFD500), // gelsin sarı
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                          height: 1.0,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        "seniň üçin",
                        style: GoogleFonts.plusJakartaSans(
                          color: Colors.white, // seniň üçin beyaz
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.3,
                          height: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),

                // 2. SOL KÖŞE: Konum Seçici (Sarı pin + Beyaz metin + Beyaz ok)
                Positioned(
                  left: 0,
                  child: Consumer3<AddressProvider, RegionProvider, AuthProvider>(
                    builder: (context, addrProv, regProv, authProv, _) {
                      final defaultAddr = addrProv.defaultAddress;
                      final displayLoc = defaultAddr?.district.isNotEmpty == true
                          ? defaultAddr!.district
                          : (defaultAddr?.city.isNotEmpty == true
                              ? defaultAddr!.city
                              : (regProv.selectedGuestDistrict ?? regProv.selectedGuestRegion ?? 'Balkanabat'));

                      return InkWell(
                        onTap: () {
                          if (authProv.isLoggedIn) {
                            Navigator.of(context, rootNavigator: true).push(
                              MaterialPageRoute(builder: (context) => const MyAddressesPage()),
                            );
                          } else {
                            RegionSelectionDialog.show(context);
                          }
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.place_rounded, color: Color(0xFFFFD500), size: 20),
                              const SizedBox(width: 4),
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: (MediaQuery.of(context).size.width * 0.26).clamp(80.0, 120.0),
                                ),
                                child: Text(
                                  displayLoc,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.nunito(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 2),
                              const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white, size: 18),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // 3. SAĞ KÖŞE: Bildirim Zili (Beyaz zil + Sarı bildirim noktası)
                Positioned(
                  right: 0,
                  child: Consumer<NotificationProvider>(
                    builder: (context, notifProvider, _) {
                      final unreadCount = notifProvider.unreadCount;
                      return InkWell(
                        onTap: () async {
                          notifProvider.markAllAsRead();
                          await Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const NotificationsPage()),
                          );
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(6.0),
                          child: Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.center,
                            children: [
                              const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 25),
                              if (unreadCount > 0)
                                Positioned(
                                  top: 1,
                                  right: 1,
                                  child: Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFD500),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: const Color(0xFF531ABF), width: 1.5),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final double availH = constraints.maxHeight;
          final bool isShortScreen = availH < 630;
          final double scaleH = availH > 665 ? (availH / 665.0).clamp(1.0, 1.32) : 1.0;

          final double topPad = (8.0 * scaleH).clamp(8.0, 14.0);
          final double gapAfterBanner = (6.0 * scaleH).clamp(6.0, 10.0);
          final double gapAfterDots = (10.0 * scaleH).clamp(8.0, 16.0);
          final double gridRowGap = (10.0 * scaleH).clamp(10.0, 16.0);
          final double gapBeforeWheel = (12.0 * scaleH).clamp(10.0, 18.0);
          final double bottomPad = (8.0 * scaleH).clamp(8.0, 14.0);
          const double dotsH = 5.0;
          final double fixedVerticalChrome =
              topPad + gapAfterBanner + dotsH + gapAfterDots + gridRowGap + gapBeforeWheel + bottomPad;

          final double heroHeight = isShortScreen
              ? 162.0
              : (availH * 0.252).clamp(158.0, 215.0);
          final double wheelHeight = isShortScreen
              ? 128.0
              : (availH * 0.198).clamp(124.0, 170.0);
          final double serviceCardHeight = isShortScreen
              ? 154.0
              : ((availH - fixedVerticalChrome - heroHeight - wheelHeight) / 2)
                  .clamp(152.0, 230.0);

          return SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.only(bottom: bottomPad),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: availH - bottomPad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 2. HERO PROMO BANNER SLIDER (Açık renkli, modern ve hatasız nativ bannerlar)
                  Padding(
                    padding: EdgeInsets.fromLTRB(16, topPad, 16, 0),
                    child: SizedBox(
                      height: heroHeight,
                      width: double.infinity,
                      child: PageView.builder(
                        controller: _bannerController,
                        onPageChanged: (index) {
                          _currentBannerIndex.value = index % _bannerCount;
                        },
                        itemBuilder: (context, index) {
                          if (_liveBanners.isNotEmpty) {
                            final realIdx = index % _liveBanners.length;
                            return _buildDynamicBannerItem(_liveBanners[realIdx], context, realIdx, height: heroHeight);
                          }
                          return _buildLightHeroBannerItem(index, context, lang, height: heroHeight);
                        },
                      ),
                    ),
                  ),

                  SizedBox(height: gapAfterBanner),

                  // Nokta Göstergeleri (Canlı bannerlar veya varsayılan bannerlar ile tam senkronize)
                  ValueListenableBuilder<int>(
                    valueListenable: _currentBannerIndex,
                    builder: (context, activeIdx, _) {
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_bannerCount, (i) {
                          final isActive = (activeIdx % _bannerCount) == i;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsets.symmetric(horizontal: 2.5),
                            width: isActive ? 16 : 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: isActive ? const Color(0xFFFFCC00) : const Color(0xFFDDD6ED),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          );
                        }),
                      );
                    },
                  ),

                  SizedBox(height: gapAfterDots),

                  // 3. 2x2 HİZMETLER ALANI (Kullanıcının Yüklediği HD Görseller ve Birebir Tasarım)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        // Satır 1: Restoranlar & Market
                        Row(
                          children: [
                            _buildSuperServiceCard(
                              context: context,
                              height: serviceCardHeight,
                              title: isRu ? "Рестораны" : (lang.selectedLang == 'TR' ? "Restoranlar" : "Restoranlar"),
                              subtitle: isRu
                                  ? "Любимые блюда"
                                  : (lang.selectedLang == 'TR' ? "Sevdiğin lezzetler" : "Siziň halaýan naharlaryňyz"),
                              icon: Icons.restaurant_rounded,
                              imageAsset: 'assets/images/clean_hd_food.png',
                              bgGradients: [
                                const Color(0xFFFEF3C7).withValues(alpha: 0.7),
                                const Color(0xFFEDE9FE).withValues(alpha: 0.8),
                              ],
                              onTap: () {
                                context.read<NavigationProvider>().switchToHomeNormal();
                              },
                            ),
                            const SizedBox(width: 12),
                            _buildSuperServiceCard(
                              context: context,
                              height: serviceCardHeight,
                              title: isRu ? "Маркет" : (lang.selectedLang == 'TR' ? "Market" : "Market"),
                              subtitle: isRu
                                  ? "Товары с доставкой на дом"
                                  : (lang.selectedLang == 'TR' ? "Evinize gelsin" : "Gündelik harytlar öýüňize gelsin"),
                              icon: Icons.shopping_cart_rounded,
                              imageAsset: 'assets/images/clean_hd_market.png',
                              bgGradients: [
                                const Color(0xFFF3E8FF).withValues(alpha: 0.7),
                                const Color(0xFFDDD6FE).withValues(alpha: 0.8),
                              ],
                              onTap: () {
                                _openGelsinMarket(context);
                              },
                            ),
                          ],
                        ),
                        SizedBox(height: gridRowGap),

                        // Satır 2: Su & Taksi
                        Row(
                          children: [
                            _buildSuperServiceCard(
                              context: context,
                              height: serviceCardHeight,
                              title: isRu ? "Вода" : (lang.selectedLang == 'TR' ? "Su" : "Su"),
                              subtitle: isRu
                                  ? "Чистая вода"
                                  : (lang.selectedLang == 'TR' ? "Temiz içme suyu" : "Arassa we dury"),
                              icon: Icons.water_drop_rounded,
                              imageAsset: 'assets/images/clean_hd_su.png',
                              bgGradients: [
                                const Color(0xFFE0F2FE).withValues(alpha: 0.7),
                                const Color(0xFFBAE6FD).withValues(alpha: 0.8),
                              ],
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const GelsinSuPage()),
                                );
                              },
                            ),
                            const SizedBox(width: 12),
                            _buildSuperServiceCard(
                              context: context,
                              height: serviceCardHeight,
                              title: isRu ? "Такси" : (lang.selectedLang == 'TR' ? "Taksi" : "Taksi"),
                              subtitle: isRu
                                  ? "Быстро и удобно"
                                  : (lang.selectedLang == 'TR' ? "Hızlı ve konforlu" : "Çalt we amatly"),
                              icon: Icons.local_taxi_rounded,
                              imageAsset: 'assets/images/clean_hd_taxi.png',
                              bgGradients: [
                                const Color(0xFFFEF9C3).withValues(alpha: 0.7),
                                const Color(0xFFFDE047).withValues(alpha: 0.6),
                              ],
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const GelsinTaxiPage()),
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: gapBeforeWheel),

                  // 4. "GÜNÜŇ TEKLİBİ" & BAGT ÇARHY (Yeni 3D Görselli Premium Kart)
                  _buildDailyOffersLuckyWheelCard(
                    context: context,
                    isRu: isRu,
                    lang: lang,
                    height: wheelHeight,
                  ),
                ],
              ),
            ),
          );
        },
      ),
      );
  }
}

class WavyBottomClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    Path path = Path();
    path.lineTo(0, size.height);
    // Sol tarafta taban boyunca düz gider, sağ tarafta yukarı doğru yumuşak kavisle kıvrılır (Görsel 1 ile birebir)
    path.lineTo(size.width * 0.45, size.height);
    path.quadraticBezierTo(
      size.width * 0.72, size.height,
      size.width, size.height - 38,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
