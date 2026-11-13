import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:mugut_gelsin/providers/notification_provider.dart';
import 'package:mugut_gelsin/providers/address_provider.dart';
import 'package:mugut_gelsin/providers/region_provider.dart';
import 'package:mugut_gelsin/providers/lucky_reward_provider.dart';
import 'package:mugut_gelsin/pages/home/notifications_page.dart';
import 'package:mugut_gelsin/pages/market/market_directory_page.dart';
import 'widgets/lucky_wheel_dialog.dart';
import 'widgets/invite_friends_dialog.dart';
import 'package:mugut_gelsin/pages/home/daily_offers_page.dart';
import 'package:mugut_gelsin/pages/water/gelsin_su_page.dart';
import 'package:mugut_gelsin/pages/taxi/gelsin_taxi_page.dart';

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

  @override
  void initState() {
    super.initState();
    _bannerController = PageController(initialPage: _bannerLoopBase);
    _startBannerTimer();
  }

  void _startBannerTimer() {
    _bannerTimer?.cancel();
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
    _bannerController.dispose();
    _currentBannerIndex.dispose();
    super.dispose();
  }

  Future<void> _openGelsinMarket(BuildContext context) async {
    Navigator.of(context, rootNavigator: true).push(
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

  Widget _buildServiceCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required String imagePath,
    required String buttonText,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFEDE9FE), width: 1.0),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2B0F6B).withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Title
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.nunito(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF1C0D43),
                ),
              ),
              const SizedBox(height: 3),
              // 2. Subtitle
              SizedBox(
                height: 26,
                child: Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.nunito(
                    fontSize: 9.5,
                    height: 1.25,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF6B7280),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              // 3. Illustration
              Center(
                child: SizedBox(
                  height: 72,
                  child: Image.asset(
                    imagePath,
                    fit: BoxFit.contain,
                    cacheHeight: 150,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // 4. Action button (Purple capsule with text and arrow)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF4A2393),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        buttonText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.nunito(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 12),
                  ],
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
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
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
      // 1. Gelsin Ana Hero Banner (Görsel 1 ile %100 birebir)
      if (!isRu)
        GestureDetector(
          onTap: () {
            context.read<NavigationProvider>().switchToHomeNormal();
          },
          child: Container(
            width: double.infinity,
            height: 225,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: purpleGradient,
              ),
            ),
            child: Image.asset(
              'assets/images/slide1_banner_clean.png',
              fit: BoxFit.cover,
              filterQuality: FilterQuality.high,
            ),
          ),
        )
      else
        _buildHeroPromoBanner(
          context: context,
          gradientColors: purpleGradient,
          headlineWhite: "С Gelsin всё\nгораздо\n",
          headlineYellow: "ближе!",
          subtitle: "Лучшие сервисы для вас\nв одном приложении.",
          buttonText: "Смотреть",
          imageWidget: Image.asset(
            'assets/images/slide1_banner_clean.png',
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
          ),
          onTap: () {
            context.read<NavigationProvider>().switchToHomeNormal();
          },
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
          'assets/images/banner_burger_hd_faded.png',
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
          'assets/images/hd_clean_ill_market.png',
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
          'assets/images/hd_clean_ill_su.png',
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
          'assets/images/hd_clean_ill_taxi.png',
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

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    final luckyProvider = context.watch<LuckyRewardProvider>();
    final activeLuckyReward = luckyProvider.reward;
    final isRu = lang.selectedLang == 'RU';

    return Scaffold(
      backgroundColor: const Color(0xFFF9F8FC),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Color(0xFF522AB1),
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.only(bottom: 130),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. UNIFIED HERO SECTION (Görsel 1 ile %100 birebir: Mor degrade, Üst Bar + Banner, Dalgalı Alt Çizgi)
              ClipPath(
                clipper: WavyBottomClipper(),
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF522AB1),
                        Color(0xFF381282),
                        Color(0xFF260A5C),
                      ],
                    ),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Üst Bar: Konum (Sol), Gelsin Logo (Orta), Bildirim Zili (Sağ)
                        Container(
                          height: 56,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // Location selector pill (Left)
                              Consumer2<AddressProvider, RegionProvider>(
                                builder: (context, addrProv, regProv, _) {
                                  final defaultAddr = addrProv.defaultAddress;
                                  final displayLoc = defaultAddr?.district.isNotEmpty == true
                                      ? defaultAddr!.district
                                      : (defaultAddr?.city.isNotEmpty == true
                                          ? defaultAddr!.city
                                          : (regProv.selectedGuestDistrict ?? regProv.selectedGuestRegion ?? 'Balkanabat'));

                                  return Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.place_rounded, color: Color(0xFFFFD500), size: 18),
                                      const SizedBox(width: 4),
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(maxWidth: 100),
                                        child: Text(
                                          displayLoc,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.nunito(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white, size: 16),
                                    ],
                                  );
                                },
                              ),

                              // Centered "gelsin" logo with yellow "gelsin" and white "seniň üçin" subtitle
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    "gelsin",
                                    style: GoogleFonts.nunito(
                                      color: const Color(0xFFFFD500), // gelsin sarı
                                      fontSize: 27,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.5,
                                      height: 1.0,
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2, right: 1),
                                    child: Text(
                                      "seniň üçin",
                                      style: GoogleFonts.plusJakartaSans(
                                        color: Colors.white, // seniň üçin beyaz
                                        fontSize: 12.5, // 2 tık büyük
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.3,
                                        height: 1.0,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              // Notification Bell (Right)
                              Consumer<NotificationProvider>(
                                builder: (context, notifProvider, _) {
                                  final unreadCount = notifProvider.unreadCount;
                                  return GestureDetector(
                                    onTap: () async {
                                      notifProvider.markAllAsRead();
                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (_) => const NotificationsPage()),
                                      );
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(4.0),
                                      child: Stack(
                                        clipBehavior: Clip.none,
                                        alignment: Alignment.center,
                                        children: [
                                          const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 26),
                                          if (unreadCount > 0)
                                            Positioned(
                                              top: 0,
                                              right: 0,
                                              child: Container(
                                                width: 8,
                                                height: 8,
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFFFFD500),
                                                  shape: BoxShape.circle,
                                                  border: Border.all(color: const Color(0xFF522AB1), width: 1.5),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),

                        // Reklam Banner Slider (Görsel 1 ile birebir duruş ve oran)
                        SizedBox(
                          height: 225,
                          width: double.infinity,
                          child: Builder(
                            builder: (context) {
                              final heroBanners = _buildHeroBanners(context, isRu);
                              return PageView.builder(
                                controller: _bannerController,
                                onPageChanged: (index) {
                                  _currentBannerIndex.value = index % heroBanners.length;
                                },
                                itemBuilder: (context, index) {
                                  return heroBanners[index % heroBanners.length];
                                },
                              );
                            },
                          ),
                        ),

                        const SizedBox(height: 24), // Dalga kavisi payı
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              // Nokta Göstergeleri (7 adet, aktifi sarı - Görsel 1 ile birebir)
              ValueListenableBuilder<int>(
                valueListenable: _currentBannerIndex,
                builder: (context, activeIdx, _) {
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(7, (i) {
                      final isActive = activeIdx == i;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 3.5),
                        width: isActive ? 9 : 7,
                        height: isActive ? 9 : 7,
                        decoration: BoxDecoration(
                          color: isActive ? const Color(0xFFFFD500) : const Color(0xFFD6CBE8),
                          shape: BoxShape.circle,
                        ),
                      );
                    }),
                  );
                },
              ),

              const SizedBox(height: 16),

                  // B. "HYZMATLAR" SECTION (3 Modern Cards)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      isRu ? "Услуги" : "Hyzmatlar",
                      style: GoogleFonts.nunito(
                        fontSize: 18.5,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1C0D43),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        // Card 1: Gelsin Taxi
                        _buildServiceCard(
                          context: context,
                          title: "Gelsin Taxi",
                          subtitle: isRu ? "В любую точку выгодно и надежно." : "Islendik ýere amatly we ygtybarly.",
                          imagePath: 'assets/images/hd_clean_ill_taxi.png',
                          buttonText: isRu ? "Заказать такси" : "Taksi çagyr",
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const GelsinTaxiPage()),
                            );
                          },
                        ),
                        const SizedBox(width: 10),

                        // Card 2: Gelsin Market
                        _buildServiceCard(
                          context: context,
                          title: "Gelsin Market",
                          subtitle: isRu ? "Ежедневные товары у вашего порога." : "Gündelik harytlaryňyz töwüagyňyzda.",
                          imagePath: 'assets/images/hd_clean_ill_market.png',
                          buttonText: isRu ? "В маркет" : "Markete git",
                          onTap: () {
                            _openGelsinMarket(context);
                          },
                        ),
                        const SizedBox(width: 10),

                        // Card 3: Gelsin Su
                        _buildServiceCard(
                          context: context,
                          title: "Gelsin Su",
                          subtitle: isRu ? "Чистая вода к вашему дому." : "Arassa suw öýüňize gelsin.",
                          imagePath: 'assets/images/hd_clean_ill_su.png',
                          buttonText: isRu ? "Заказать воду" : "Su sargyt et",
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const GelsinSuPage()),
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // C. "ÇALT AMALLAR" SECTION (3 Horizontal Pills in a Row: Yemek, Market, Taksi)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      isRu ? "Быстрые действия" : "Çalt amallar",
                      style: GoogleFonts.nunito(
                        fontSize: 18.5,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1C0D43),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        _buildQuickActionChip(
                          icon: Icons.restaurant_rounded,
                          label: "Tagam",
                          onTap: () {
                            context.read<NavigationProvider>().switchToHomeNormal();
                          },
                        ),
                        const SizedBox(width: 8),
                        _buildQuickActionChip(
                          icon: Icons.shopping_basket_rounded,
                          label: isRu ? "Маркет" : "Market",
                          onTap: () {
                            _openGelsinMarket(context);
                          },
                        ),
                        const SizedBox(width: 8),
                        _buildQuickActionChip(
                          icon: Icons.directions_car_rounded,
                          label: isRu ? "Такси" : "Taksi",
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const GelsinTaxiPage()),
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // D. "AÝRATYN TEKLIPLER" SECTION (3 3D Cards in a Row)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      isRu ? "Специальные предложения" : "Aýratyn teklipler",
                      style: GoogleFonts.nunito(
                        fontSize: 18.5,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1C0D43),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),


                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        // 1. Bagt Çarhy
                        _buildSpecialOfferCard(
                          context: context,
                          title: isRu ? "Колесо удачи" : "Bagt Çarhy",
                          subtitle: activeLuckyReward != null
                              ? "⏱ ${activeLuckyReward.remainingFormatted}"
                              : (!luckyProvider.canSpin
                                  ? "⏳ ${luckyProvider.remainingSpinFormatted}"
                                  : (isRu ? "Крути, выигрывай!" : "Aýla, sowgat al!")),
                          imagePath: 'assets/images/hd_wheel_3d_icon.png',
                          gradientColors: activeLuckyReward != null
                              ? const [Color(0xFF5B1A8C), Color(0xFF38157B)]
                              : const [Color(0xFF38157B), Color(0xFF1E0649)],
                          onTap: () => LuckyWheelDialog.show(context),
                        ),
                        const SizedBox(width: 8),

                        // 2. Dostuňy çagyr
                        _buildSpecialOfferCard(
                          context: context,
                          title: isRu ? "Пригласи друга" : "Dostuňy çagyr",
                          subtitle: isRu ? "+20 TMT получи" : "+20 TMT gazan",
                          imagePath: 'assets/images/hd_gift_3d_icon.png',
                          gradientColors: const [Color(0xFF4C1D95), Color(0xFF260A5C)],
                          onTap: () => InviteFriendsDialog.show(context),
                        ),
                        const SizedBox(width: 8),

                        // 3. Günüň teklibi
                        _buildSpecialOfferCard(
                          context: context,
                          title: isRu ? "Предложение дня" : "Günüň teklibi",
                          subtitle: isRu ? "Редкие скидки" : "Aýratyn skidka",
                          imagePath: 'assets/images/hd_tag_3d_icon.png',
                          gradientColors: const [Color(0xFF5B1A8C), Color(0xFF2E0652)],
                          onTap: () => _showDailyDealsSheet(context),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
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
