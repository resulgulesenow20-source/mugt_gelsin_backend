import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/models/top_category_model.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:provider/provider.dart';

class CategoryList extends StatelessWidget {
  final Function(String) onCategorySelected;
  final List<TopCategory>? topCategories;

  const CategoryList({super.key, required this.onCategorySelected, this.topCategories});

  static String _norm(String raw) {
    return raw
        .trim()
        .toLowerCase()
        .replaceAll('ö', 'o')
        .replaceAll('ü', 'u')
        .replaceAll('ş', 's')
        .replaceAll('ç', 'c')
        .replaceAll('ğ', 'g')
        .replaceAll('ý', 'y')
        .replaceAll('ä', 'a')
        .replaceAll('ň', 'n')
        .replaceAll('ž', 'z')
        .replaceAll('ı', 'i');
  }

  static String? getLocalAssetForCategory(String targetCategory) {
    final norm = _norm(targetCategory);
    if (norm.contains('burger')) return 'assets/images/categories/cat_burger_cutout.png';
    if (norm.contains('doner') || norm.contains('durum')) return 'assets/images/categories/cat_doner_cutout.png';
    if (norm.contains('pizza')) return 'assets/images/categories/cat_pizza_cutout.png';
    if (norm.contains('suyj') || norm.contains('suji') || norm.contains('syji') || norm.contains('tatli') || norm.contains('desert') || norm.contains('dessert')) {
      return 'assets/images/categories/cat_dessert_cutout.png';
    }
    if (norm.contains('salat') || norm.contains('salad')) return 'assets/images/categories/cat_salad_cutout.png';
    if (norm.contains('icgi') || norm.contains('icecek') || norm.contains('icejek') || norm.contains('drink')) {
      return 'assets/images/categories/cat_drink_cutout.png';
    }
    if (norm.contains('saslyk') || norm.contains('shashlik') || norm.contains('kebap') || norm.contains('kebab')) {
      return 'assets/images/categories/cat_saslyk_cutout.png';
    }
    if (norm.contains('palow') || norm.contains('plov') || norm.contains('pilav')) {
      return 'assets/images/categories/cat_palow_cutout.png';
    }
    if (norm.contains('corba') || norm.contains('soup')) {
      return 'assets/images/categories/cat_corba_cutout.png';
    }
    if (norm.contains('somsa') || norm.contains('samsa')) {
      return 'assets/images/categories/cat_somsa_cutout.png';
    }
    if (norm.contains('manty') || norm.contains('manti')) {
      return 'assets/images/categories/cat_manty_cutout.png';
    }
    if (norm.contains('pide') || norm.contains('lahmacun')) {
      return 'assets/images/categories/cat_pide_cutout.png';
    }
    if (norm.contains('towuk') || norm.contains('tavuk') || norm.contains('chicken')) {
      return 'assets/images/categories/cat_towuk_cutout.png';
    }
    if (norm.contains('fri') || norm.contains('fast')) {
      return 'assets/images/categories/cat_fri_cutout.png';
    }
    if (norm.contains('sushi') || norm.contains('roll')) {
      return 'assets/images/categories/cat_sushi_cutout.png';
    }
    if (norm.contains('tort') || norm.contains('cake')) {
      return 'assets/images/categories/cat_tortlar_cutout.png';
    }
    if (norm.contains('ertirlik') || norm.contains('kahvalti') || norm.contains('breakfast')) {
      return 'assets/images/categories/cat_ertirlik_cutout.png';
    }
    if (norm.contains('balyk') || norm.contains('deniz') || norm.contains('seafood') || norm.contains('fish')) {
      return 'assets/images/categories/cat_balyk_cutout.png';
    }
    return null;
  }

  static IconData getCategoryIcon(String targetCategory, String title) {
    final norm = _norm('$targetCategory $title');
    if (norm.contains('doner') || norm.contains('durum')) return Icons.kebab_dining_rounded;
    if (norm.contains('burger')) return Icons.lunch_dining_rounded;
    if (norm.contains('pizza')) return Icons.local_pizza_rounded;
    if (norm.contains('suyj') || norm.contains('suji') || norm.contains('syji') || norm.contains('tatli') || norm.contains('desert')) {
      return Icons.icecream_rounded;
    }
    if (norm.contains('tort') || norm.contains('cake')) return Icons.cake_rounded;
    if (norm.contains('salat') || norm.contains('salad')) return Icons.eco_rounded;
    if (norm.contains('icgi') || norm.contains('icecek') || norm.contains('drink')) return Icons.local_drink_rounded;
    if (norm.contains('saslyk') || norm.contains('kebap')) return Icons.outdoor_grill_rounded;
    if (norm.contains('palow') || norm.contains('plov')) return Icons.rice_bowl_rounded;
    if (norm.contains('corba') || norm.contains('soup')) return Icons.soup_kitchen_rounded;
    if (norm.contains('somsa') || norm.contains('manty') || norm.contains('pide')) return Icons.bakery_dining_rounded;
    if (norm.contains('towuk') || norm.contains('chicken')) return Icons.set_meal_rounded;
    if (norm.contains('fri') || norm.contains('fast')) return Icons.fastfood_rounded;
    if (norm.contains('sushi') || norm.contains('balyk') || norm.contains('deniz')) return Icons.set_meal_rounded;
    if (norm.contains('ertirlik') || norm.contains('breakfast')) return Icons.breakfast_dining_rounded;
    return Icons.restaurant_menu_rounded;
  }

  static Color pastelHaloForIndex(int index) {
    const palette = [
      Color(0xFFF3EEFF), // Soft lavender mist
      Color(0xFFFFF6DC), // Warm soft butter
      Color(0xFFFFF0EC), // Soft coral blush
      Color(0xFFEDFBF3), // Soft mint cream
      Color(0xFFEFF6FF), // Soft sky ice
      Color(0xFFFDF2FA), // Soft rose mist
    ];
    return palette[index % palette.length];
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    final double screenWidth = MediaQuery.of(context).size.width;

    // ~3.9 - 4.2 tall sleek editorial cards visible cleanly
    final double itemWidth = screenWidth > 600
        ? 104.0
        : ((screenWidth - 32 - 30) / 3.9).clamp(86.0, 98.0);

    final List<Widget> listItems = [];

    if (topCategories != null && topCategories!.isNotEmpty) {
      for (int i = 0; i < topCategories!.length; i++) {
        listItems.add(_buildDynamicCard(context, topCategories![i], i, itemWidth, lang, onCategorySelected));
        if (i < topCategories!.length - 1) {
          listItems.add(const SizedBox(width: 9));
        }
      }
    } else {
      for (int i = 0; i < 5; i++) {
        listItems.add(_buildSkeletonCard(itemWidth));
        if (i < 4) {
          listItems.add(const SizedBox(width: 9));
        }
      }
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: listItems,
      ),
    );
  }

  Widget _buildSkeletonCard(double width) {
    final double cardHeight = width * 1.32;
    return Container(
      width: width,
      height: cardHeight,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEDE9FE), width: 1.0),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4B1BBF).withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: const Center(
        child: Icon(Icons.fastfood_rounded, size: 26, color: Color(0x405D3EBC)),
      ),
    );
  }

  Widget _buildDynamicCard(
    BuildContext context,
    TopCategory cat,
    int index,
    double width,
    LanguageProvider lang,
    Function(String) onCategorySelected,
  ) {
    final String? localCutout = getLocalAssetForCategory(cat.targetCategory);
    final String url = cat.imageUrl.trim();
    final String localizedTitle = lang.getCategoryName(cat.title);

    Widget img;
    if (localCutout != null) {
      img = Image.asset(
        localCutout,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, _, _) => _buildNetworkOrIcon(url),
      );
    } else {
      img = _buildNetworkOrIcon(url);
    }

    return _buildEditorialCard(
      width: width,
      index: index,
      title: localizedTitle,
      badgeIcon: getCategoryIcon(cat.targetCategory, localizedTitle),
      onTap: () => onCategorySelected(cat.targetCategory),
      imageWidget: img,
    );
  }

  Widget _buildNetworkOrIcon(String url) {
    if (url.isNotEmpty) {
      return kIsWeb
          ? Image.network(
              url,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return const Center(
                  child: Icon(Icons.fastfood_rounded, size: 26, color: Color(0x405D3EBC)),
                );
              },
              errorBuilder: (_, _, _) => const Center(
                child: Icon(Icons.fastfood_rounded, size: 28, color: Color(0xFF94A3B8)),
              ),
            )
          : CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.contain,
              memCacheWidth: 260,
              placeholder: (_, _) => const Center(
                child: Icon(Icons.fastfood_rounded, size: 26, color: Color(0x405D3EBC)),
              ),
              errorWidget: (_, _, _) => const Center(
                child: Icon(Icons.fastfood_rounded, size: 28, color: Color(0xFF94A3B8)),
              ),
            );
    }
    return const Center(
      child: Icon(Icons.fastfood_rounded, size: 28, color: Color(0xFF94A3B8)),
    );
  }

  Widget _buildEditorialCard({
    required double width,
    required int index,
    required String title,
    required IconData badgeIcon,
    required VoidCallback onTap,
    required Widget imageWidget,
  }) {
    final double cardHeight = width * 1.32;
    final Color haloColor = pastelHaloForIndex(index);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: width,
        height: cardHeight,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFFECE8F8),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF4B1BBF).withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(17.5),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Upper showcase: soft circular studio halo + crisp food cutout
                  Expanded(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: width * 0.78,
                          height: width * 0.78,
                          margin: const EdgeInsets.only(top: 10),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                haloColor,
                                haloColor.withValues(alpha: 0.45),
                                Colors.white.withValues(alpha: 0.0),
                              ],
                              stops: const [0.0, 0.72, 1.0],
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(7, 14, 7, 2),
                            child: imageWidget,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Bottom Footer: Crisp Dark Title + Subtle Circle Arrow ->
                  Padding(
                    padding: const EdgeInsets.fromLTRB(9, 2, 7, 9),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              title,
                              maxLines: 1,
                              style: GoogleFonts.nunito(
                                fontWeight: FontWeight.w800,
                                fontSize: 12.6,
                                color: const Color(0xFF1A103D),
                                letterSpacing: -0.25,
                                height: 1.1,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          width: 18,
                          height: 18,
                          decoration: const BoxDecoration(
                            color: Color(0xFFF3EEFF),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_forward_rounded,
                            size: 11,
                            color: Color(0xFF531ABF),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // Top-Left Clean Soft Mini Icon Badge
              Positioned(
                top: 7,
                left: 7,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F2FF),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFE7E0FC),
                      width: 0.8,
                    ),
                  ),
                  child: Icon(
                    badgeIcon,
                    size: 12.5,
                    color: const Color(0xFF531ABF),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
