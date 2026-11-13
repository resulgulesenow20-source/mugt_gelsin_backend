import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';

class PromoSceneData {
  final String tag;
  final String title;
  final String subtitle;
  final String imagePath;
  final String ctaText;
  final List<Color> gradientColors;
  final List<String> floatingEmojis;

  const PromoSceneData({
    required this.tag,
    required this.title,
    required this.subtitle,
    required this.imagePath,
    this.ctaText = "",
    required this.gradientColors,
    this.floatingEmojis = const [],
  });
}

const List<PromoSceneData> kDefaultPromoScenes = [
  // 1. BURGER
  PromoSceneData(
    tag: "✨ GURMAN BURGERLER",
    title: "Aşgabadyň Iň Şireli\nGurman Burgerleri",
    subtitle: "100% arassa sygyr eti, erän peýnir bilen",
    imagePath: "assets/images/banner_burger_hd_faded.png",
    gradientColors: [Color(0xFF1E0A45), Color(0xFF38157A), Color(0xFF561F99)],
    floatingEmojis: ["🍔", "✨"],
  ),

  // 2. PIZZA
  PromoSceneData(
    tag: "🍕 İTALÝAN USULY",
    title: "Gyzgyn Çykan\nBol Mozarella Pizza",
    subtitle: "Inçejik hamyry, peçden täzeje lezzet",
    imagePath: "assets/images/banner_pizza_hd_faded.png",
    gradientColors: [Color(0xFF3B0D18), Color(0xFF6B152B), Color(0xFF8B1E38)],
    floatingEmojis: ["🍕", "🔥"],
  ),

  // 3. KEBAP & MANGAL
  PromoSceneData(
    tag: "🔥 MANGAL & KEBAP",
    title: "Kömürde Çişlenen\nYssy Kebap & Şaşlyk",
    subtitle: "Lüle kebap, basdyrma we etli tamdyr çörek",
    imagePath: "assets/images/banner_kebap_hd_faded.png",
    gradientColors: [Color(0xFF2C130B), Color(0xFF4E2012), Color(0xFF702F1A)],
    floatingEmojis: ["🍢", "🔥"],
  ),

  // 4. DÖNER
  PromoSceneData(
    tag: "🌯 HATAY DÖNER",
    title: "Ýörite Sously\nMeşhur Hatay Döner",
    subtitle: "Fransuz bagetinde lüle we gyzgyn sous",
    imagePath: "assets/images/banner_doner_hd_faded.png",
    gradientColors: [Color(0xFF360C38), Color(0xFF5A145C), Color(0xFF7E1C82)],
    floatingEmojis: ["🌯", "✨"],
  ),

  // 5. MILLI TAGAMLAR / PLOV
  PromoSceneData(
    tag: "👑 MILLI TAGAMLAR",
    title: "Toý Aşy & Milli\nÝakymly Naharlar",
    subtitle: "Tamdyr çörek, dograma we milli lezzetler",
    imagePath: "assets/images/banner_plov_hd_faded.png",
    gradientColors: [Color(0xFF0A2B1D), Color(0xFF134E38), Color(0xFF1B6B4D)],
    floatingEmojis: ["🥘", "👑"],
  ),

  // 6. GELSIN SU
  PromoSceneData(
    tag: "💧 ARASSA SUW (20 LT)",
    title: "Tebigy Çeşme Suwy\nGapyňyza Çenli Mugt",
    subtitle: "Laboratoriýa barlagyndan geçen arassa suw",
    imagePath: "assets/images/clean_ill_su.png",
    gradientColors: [Color(0xFF072740), Color(0xFF0C426E), Color(0xFF115E9B)],
    floatingEmojis: ["💧", "✨"],
  ),
];

const List<PromoSceneData> kDefaultPromoScenesRu = [
  // 1. BURGER
  PromoSceneData(
    tag: "✨ GOURMET BURGERS",
    title: "Самые сочные\nбургеры Ашхабада",
    subtitle: "100% отборное мясо, тающий сыр",
    imagePath: "assets/images/banner_burger_hd_faded.png",
    gradientColors: [Color(0xFF1E0A45), Color(0xFF38157A), Color(0xFF561F99)],
    floatingEmojis: ["🍔", "✨"],
  ),

  // 2. PIZZA
  PromoSceneData(
    tag: "🍕 ИТАЛЬЯНСКАЯ ПИЦЦА",
    title: "Горячая пицца\nс сочной моцареллой",
    subtitle: "Тонкое хрустящее тесто прямо из печи",
    imagePath: "assets/images/banner_pizza_hd_faded.png",
    gradientColors: [Color(0xFF3B0D18), Color(0xFF6B152B), Color(0xFF8B1E38)],
    floatingEmojis: ["🍕", "🔥"],
  ),

  // 3. KEBAP
  PromoSceneData(
    tag: "🔥 ШАШЛЫК НА УГЛЯХ",
    title: "Ароматный шашлык\nи сочный люля-кебаб",
    subtitle: "Свежее мясо, маринованный лук и лепешки",
    imagePath: "assets/images/banner_kebap_hd_faded.png",
    gradientColors: [Color(0xFF2C130B), Color(0xFF4E2012), Color(0xFF702F1A)],
    floatingEmojis: ["🍢", "🔥"],
  ),

  // 4. DONER
  PromoSceneData(
    tag: "🌯 ДОНЕР ПО-ХАТАЙСКИ",
    title: "Специальный донер\nс фирменным соусом",
    subtitle: "Хрустящий багет, сочное мясо и овощи",
    imagePath: "assets/images/banner_doner_hd_faded.png",
    gradientColors: [Color(0xFF360C38), Color(0xFF5A145C), Color(0xFF7E1C82)],
    floatingEmojis: ["🌯", "✨"],
  ),

  // 5. PLOV
  PromoSceneData(
    tag: "👑 НАЦИОНАЛЬНАЯ КУХНЯ",
    title: "Праздничный плов\nи восточные блюда",
    subtitle: "Традиционные рецепты с быстрой доставкой",
    imagePath: "assets/images/banner_plov_hd_faded.png",
    gradientColors: [Color(0xFF0A2B1D), Color(0xFF134E38), Color(0xFF1B6B4D)],
    floatingEmojis: ["🥘", "👑"],
  ),

  // 6. SU
  PromoSceneData(
    tag: "💧 ВОДА (20 Л)",
    title: "Чистая природная\nвода прямо к двери",
    subtitle: "Быстрая и бесплатная доставка баллонов",
    imagePath: "assets/images/clean_ill_su.png",
    gradientColors: [Color(0xFF072740), Color(0xFF0C426E), Color(0xFF115E9B)],
    floatingEmojis: ["💧", "✨"],
  ),
];

class PromoSingleBannerCard extends StatelessWidget {
  final PromoSceneData scene;
  final double height;
  final EdgeInsetsGeometry? margin;
  final BorderRadius? borderRadius;
  final BoxBorder? border;
  final VoidCallback? onOrderTap;

  const PromoSingleBannerCard({
    super.key,
    required this.scene,
    this.height = 165,
    this.margin,
    this.borderRadius,
    this.border,
    this.onOrderTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(20);
    final effectiveMargin = margin ?? const EdgeInsets.symmetric(horizontal: 5, vertical: 2);
    final isRu = context.watch<LanguageProvider>().isRu;
    final isFadedImage = scene.imagePath.contains('faded');

    return Container(
      width: double.infinity,
      height: height,
      margin: effectiveMargin,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: border ??
            Border.all(
              color: Colors.white.withValues(alpha: 0.16),
              width: 1.0,
            ),
        gradient: LinearGradient(
          colors: scene.gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: scene.gradientColors.first.withValues(alpha: 0.38),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: radius,
            onTap: () {
              if (onOrderTap != null) {
                onOrderTap!();
              } else {
                context.read<NavigationProvider>().switchToHomeWithAllProducts();
              }
            },
            child: Stack(
              children: [
                // 1. Subtle Ambient Glow
                Positioned(
                  top: -24,
                  left: -20,
                  child: Container(
                    width: 110,
                    height: 110,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                ),

                // 2. Right-side Food Image (HD faded for gourmet visual)
                if (isFadedImage)
                  Positioned(
                    right: 0,
                    top: 0,
                    bottom: 0,
                    width: 175,
                    child: Image.asset(
                      scene.imagePath,
                      fit: BoxFit.cover,
                      alignment: Alignment.centerRight,
                      filterQuality: FilterQuality.high,
                    ),
                  )
                else
                  Positioned(
                    right: 12,
                    top: 12,
                    bottom: 12,
                    width: 115,
                    child: Image.asset(
                      scene.imagePath,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                    ),
                  ),

                // 3. Floating subtle Emojis
                ...List.generate(scene.floatingEmojis.length, (index) {
                  final emoji = scene.floatingEmojis[index];
                  final double top = 12.0 + (index * 36);
                  final double right = (isFadedImage ? 165.0 : 120.0) + (index * 20);
                  return Positioned(
                    top: top,
                    right: right,
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: 0.45,
                        child: Text(
                          emoji,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ),
                  );
                }),

                // 4. Left Content: Frosted Badge, Title, Subtitle, Sleek glass action pill
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Frosted Glass Badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.28),
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            scene.tag,
                            style: GoogleFonts.nunito(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),

                        const Spacer(),

                        // Headline
                        SizedBox(
                          width: 185,
                          child: Text(
                            scene.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.nunito(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              height: 1.15,
                              shadows: [
                                Shadow(
                                  color: Colors.black.withValues(alpha: 0.45),
                                  blurRadius: 6,
                                  offset: const Offset(0, 1.5),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 4),

                        // Subtitle
                        SizedBox(
                          width: 180,
                          child: Text(
                            scene.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.nunito(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ),

                        const Spacer(),

                        // Sleek frosted action chip (replaces clunky yellow button)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isRu ? "Смотреть меню" : "Menýuny gör",
                                style: GoogleFonts.nunito(
                                  fontSize: 10.0,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                size: 11,
                                color: Colors.white,
                              ),
                            ],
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
      ),
    );
  }
}

class PromoCommercialBanner extends StatelessWidget {
  final double height;
  final EdgeInsetsGeometry? margin;
  final BorderRadius? borderRadius;
  final BoxBorder? border;
  final VoidCallback? onOrderTap;

  const PromoCommercialBanner({
    super.key,
    this.height = 165,
    this.margin,
    this.borderRadius,
    this.border,
    this.onOrderTap,
  });

  @override
  Widget build(BuildContext context) {
    final isRu = context.watch<LanguageProvider>().isRu;
    return PromoSingleBannerCard(
      scene: (isRu ? kDefaultPromoScenesRu : kDefaultPromoScenes).first,
      height: height,
      margin: margin,
      borderRadius: borderRadius,
      border: border,
      onOrderTap: onOrderTap,
    );
  }
}
