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
    required this.ctaText,
    required this.gradientColors,
    required this.floatingEmojis,
  });
}

const List<PromoSceneData> kDefaultPromoScenes = [
  // 1. BURGER RESTORAN
  PromoSceneData(
    tag: "🍔 BURGER HOUSE",
    title: "Mugt Gelsin-de\nmugt gelen burger\nsargyt et!",
    subtitle: "100% arassa et, erän peýnir bilen",
    imagePath: "assets/images/hamburger.png",
    ctaText: "Burger Sargyt Et",
    gradientColors: [Color(0xFF2B0F6B), Color(0xFF4A1E8C), Color(0xFF1E0B4B)],
    floatingEmojis: ["🍔", "✨", "🧀"],
  ),

  // 2. PIZZA RESTORAN
  PromoSceneData(
    tag: "🍕 DOMINO'S PIZZA",
    title: "Mugt Gelsin-de\nbol peýnirli pizza\nsargyt et!",
    subtitle: "Inçejik hamyry, bol mozarella",
    imagePath: "assets/images/pizzaze.png",
    ctaText: "Pizza Sargyt Et",
    gradientColors: [Color(0xFF5A1212), Color(0xFF8B1E1E), Color(0xFF2B0F6B)],
    floatingEmojis: ["🍕", "🔥", "✨"],
  ),

  // 3. DÖNER RESTORAN
  PromoSceneData(
    tag: "🌯 HATAY DÖNER",
    title: "Mugt Gelsin-de\nyörite sously döner\nsargyt et!",
    subtitle: "Fransuz hamyrynda lüle lezzeti",
    imagePath: "assets/images/frans_doneri.png",
    ctaText: "Döner Sargyt Et",
    gradientColors: [Color(0xFF4A102F), Color(0xFF7A1B48), Color(0xFF2B0F6B)],
    floatingEmojis: ["🌯", "🔥", "✨"],
  ),

  // 4. KEBAP & MANGAL
  PromoSceneData(
    tag: "🍢 MANGAL & KEBAP",
    title: "Mugt Gelsin-de\nkömürde bişen kebap\nsargyt et!",
    subtitle: "Yssy lüle, şaşlyk we etli çörek",
    imagePath: "assets/images/kepapze.png",
    ctaText: "Kebap Sargyt Et",
    gradientColors: [Color(0xFF381B11), Color(0xFF5D2A18), Color(0xFF2B0F6B)],
    floatingEmojis: ["🍢", "🥩", "🔥"],
  ),

  // 5. FAST FOOD & GAMBURGER
  PromoSceneData(
    tag: "👑 MEGA KOMBO",
    title: "Mugt Gelsin-de\ndoly porsion gamburger\nsargyt et!",
    subtitle: "Çıtır kartoşka we salkyn içgi bilen",
    imagePath: "assets/images/balkan_gamburger.png",
    ctaText: "Kombo Sargyt Et",
    gradientColors: [Color(0xFF1B2A4A), Color(0xFF2B0F6B), Color(0xFF0F1E36)],
    floatingEmojis: ["🍟", "🍔", "💛"],
  ),
];

const List<PromoSceneData> kDefaultPromoScenesRu = [
  // 1. BURGER RESTORAN
  PromoSceneData(
    tag: "🍔 BURGER HOUSE",
    title: "В Mugt Gelsin\nзакажи сочный\nбургер с доставкой!",
    subtitle: "100% свежее мясо с нежным сыром",
    imagePath: "assets/images/hamburger.png",
    ctaText: "Заказать бургер",
    gradientColors: [Color(0xFF2B0F6B), Color(0xFF4A1E8C), Color(0xFF1E0B4B)],
    floatingEmojis: ["🍔", "✨", "🧀"],
  ),

  // 2. PIZZA RESTORAN
  PromoSceneData(
    tag: "🍕 DOMINO'S PIZZA",
    title: "В Mugt Gelsin\nзакажи горячую\nпиццу с сыром!",
    subtitle: "Тонкое тесто, много моцареллы",
    imagePath: "assets/images/pizzaze.png",
    ctaText: "Заказать пиццу",
    gradientColors: [Color(0xFF5A1212), Color(0xFF8B1E1E), Color(0xFF2B0F6B)],
    floatingEmojis: ["🍕", "🔥", "✨"],
  ),

  // 3. DÖNER RESTORAN
  PromoSceneData(
    tag: "🌯 HATAY DÖNER",
    title: "В Mugt Gelsin\nзакажи донер\nс соусом и мясом!",
    subtitle: "Во французском багете с люля-кебабом",
    imagePath: "assets/images/frans_doneri.png",
    ctaText: "Заказать донер",
    gradientColors: [Color(0xFF4A102F), Color(0xFF7A1B48), Color(0xFF2B0F6B)],
    floatingEmojis: ["🌯", "🔥", "✨"],
  ),

  // 4. KEBAP & MANGAL
  PromoSceneData(
    tag: "🍢 МАНГАЛ И КЕБАБ",
    title: "В Mugt Gelsin\nзакажи кебаб\nна углях!",
    subtitle: "Горячий люля, шашлык и свежий хлеб",
    imagePath: "assets/images/kepapze.png",
    ctaText: "Заказать кебаб",
    gradientColors: [Color(0xFF381B11), Color(0xFF5D2A18), Color(0xFF2B0F6B)],
    floatingEmojis: ["🍢", "🥩", "🔥"],
  ),

  // 5. FAST FOOD & GAMBURGER
  PromoSceneData(
    tag: "👑 МЕГА КОМБО",
    title: "В Mugt Gelsin\nзакажи комбо\nс бургером!",
    subtitle: "С хрустящей картошкой и напитком",
    imagePath: "assets/images/balkan_gamburger.png",
    ctaText: "Заказать комбо",
    gradientColors: [Color(0xFF1B2A4A), Color(0xFF2B0F6B), Color(0xFF0F1E36)],
    floatingEmojis: ["🍟", "🍔", "💛"],
  ),
];

class PromoSingleBannerCard extends StatefulWidget {
  final PromoSceneData scene;
  final double height;
  final EdgeInsetsGeometry? margin;
  final BorderRadius? borderRadius;
  final BoxBorder? border;
  final VoidCallback? onOrderTap;

  const PromoSingleBannerCard({
    super.key,
    required this.scene,
    this.height = 180,
    this.margin,
    this.borderRadius,
    this.border,
    this.onOrderTap,
  });

  @override
  State<PromoSingleBannerCard> createState() => _PromoSingleBannerCardState();
}

class _PromoSingleBannerCardState extends State<PromoSingleBannerCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _floatingController;
  late Animation<double> _hoverAnimation;

  @override
  void initState() {
    super.initState();
    _floatingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _hoverAnimation = Tween<double>(begin: -5.0, end: 5.0).animate(
      CurvedAnimation(parent: _floatingController, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _floatingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scene = widget.scene;
    final radius = widget.borderRadius ?? BorderRadius.circular(16);
    final border = widget.border ?? Border.all(color: Colors.white, width: 2);
    final margin = widget.margin ?? const EdgeInsets.only(left: 4, right: 4, top: 10, bottom: 0);

    return Container(
      width: double.infinity,
      height: widget.height,
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: border,
        gradient: LinearGradient(
          colors: scene.gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: scene.gradientColors.first.withValues(alpha: 0.35),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            // 1. Ambient Glow
            Positioned(
              right: -25,
              bottom: -25,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFFD500).withValues(alpha: 0.12),
                ),
              ),
            ),

            // 2. Floating Emojis
            ...List.generate(scene.floatingEmojis.length, (index) {
              final emoji = scene.floatingEmojis[index];
              return AnimatedBuilder(
                animation: _floatingController,
                builder: (context, child) {
                  double top = 20.0 + (index * 40) + (_hoverAnimation.value * (index % 2 == 0 ? 1 : -1));
                  double right = 15.0 + (index * 32) + (_hoverAnimation.value * 0.5);
                  return Positioned(
                    top: top,
                    right: right,
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: 0.7,
                        child: Text(
                          emoji,
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
                  );
                },
              );
            }),

            // 3. Card Content
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Tag Pill
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFD500),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      scene.tag,
                      style: GoogleFonts.inter(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF2B0F6B),
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),

                  const SizedBox(height: 6),

                  // Headline & Image
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Left: Headline & Button
                        Expanded(
                          flex: 12,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                scene.title,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  height: 1.18,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black.withValues(alpha: 0.45),
                                      blurRadius: 6,
                                      offset: const Offset(0, 1.5),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              // CTA Button
                              InkWell(
                                onTap: () {
                                  if (widget.onOrderTap != null) {
                                    widget.onOrderTap!();
                                  } else {
                                    context.read<NavigationProvider>().switchToHomeWithAllProducts();
                                  }
                                },
                                borderRadius: BorderRadius.circular(16),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFD500),
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.2),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.delivery_dining_rounded,
                                        size: 15,
                                        color: Color(0xFF2B0F6B),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        scene.ctaText,
                                        style: GoogleFonts.inter(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w900,
                                          color: const Color(0xFF2B0F6B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Right: Floating Food Image
                        Expanded(
                          flex: 11,
                          child: AnimatedBuilder(
                            animation: _floatingController,
                            builder: (context, child) {
                              return Transform.translate(
                                offset: Offset(0, _hoverAnimation.value),
                                child: Container(
                                  alignment: Alignment.center,
                                  child: Image.asset(
                                    scene.imagePath,
                                    fit: BoxFit.contain,
                                    height: 120,
                                  ),
                                ),
                              );
                            },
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
    this.height = 180,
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
