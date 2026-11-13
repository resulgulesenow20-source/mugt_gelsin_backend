import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/models/top_category_model.dart';

class CategoryList extends StatelessWidget {
  final Function(String) onCategorySelected;
  final List<TopCategory>? topCategories;

  const CategoryList({super.key, required this.onCategorySelected, this.topCategories});

  static String? getLocalAssetForCategory(String targetCategory) {
    final lower = targetCategory.toLowerCase();
    if (lower.contains('burger')) return 'assets/images/categories/cat_burger_white.jpg';
    if (lower.contains('doner') || lower.contains('döner')) return 'assets/images/categories/cat_doner_white.jpg';
    if (lower.contains('pizza')) return 'assets/images/categories/cat_pizza_white.jpg';
    if (lower.contains('tatli') || lower.contains('süýji') || lower.contains('suyji')) return 'assets/images/categories/cat_dessert_white.jpg';
    if (lower.contains('salat')) return 'assets/images/categories/cat_salad_white.jpg';
    if (lower.contains('icgi') || lower.contains('içgi') || lower.contains('icecek') || lower.contains('içecek')) return 'assets/images/categories/cat_drink_white.jpg';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    final double screenWidth = MediaQuery.of(context).size.width;
    
    // ~4.5 cards visible per screen width
    final double itemWidth = screenWidth > 600
        ? 88.0
        : ((screenWidth - 32 - (4 * 6)) / 4.4).clamp(74.0, 84.0);

    List<Widget> listItems = [];
    
    if (topCategories != null && topCategories!.isNotEmpty) {
      for (int i = 0; i < topCategories!.length; i++) {
        listItems.add(_buildDynamicCard(context, topCategories![i], i, itemWidth, lang, onCategorySelected));
        if (i < topCategories!.length - 1) {
          listItems.add(const SizedBox(width: 8));
        }
      }
    } else {
      // Clean white skeleton placeholder cards
      for (int i = 0; i < 5; i++) {
        listItems.add(_buildSkeletonCard(itemWidth));
        if (i < 4) {
          listItems.add(const SizedBox(width: 8));
        }
      }
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 2.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: listItems,
      ),
    );
  }

  Widget _buildSkeletonCard(double width) {
    final double cardHeight = width * 1.22;
    return Container(
      width: width,
      height: cardHeight,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFF1F5F9),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: const Center(
        child: SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 1.5, color: Color(0xFF5D3EBC)),
        ),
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
    final String? localFallback = getLocalAssetForCategory(cat.targetCategory);
    final String url = cat.imageUrl.trim();
    
    Widget img;
    if (localFallback != null) {
      // Local ultra-sharp asset loads immediately with zero delay
      img = Image.asset(
        localFallback,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => _buildNetworkOrIcon(url),
      );
    } else {
      img = _buildNetworkOrIcon(url);
    }

    return _buildColumnCard(
      width: width,
      index: index,
      title: lang.getCategoryName(cat.title),
      onTap: () {
        onCategorySelected(cat.targetCategory);
      },
      imageWidget: img,
    );
  }

  Widget _buildNetworkOrIcon(String url) {
    if (url.isNotEmpty) {
      return kIsWeb
          ? Image.network(
              url,
              fit: BoxFit.contain,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return const Center(
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 1.5, color: Color(0xFF5D3EBC)),
                  ),
                );
              },
              errorBuilder: (context, error, stackTrace) => const Center(
                child: Icon(Icons.fastfood_rounded, size: 28, color: Color(0xFF94A3B8)),
              ),
            )
          : CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.contain,
              memCacheWidth: 240,
              placeholder: (context, u) => const Center(
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 1.5, color: Color(0xFF5D3EBC)),
                ),
              ),
              errorWidget: (context, u, error) => const Center(
                child: Icon(Icons.fastfood_rounded, size: 28, color: Color(0xFF94A3B8)),
              ),
            );
    } else {
      return const Center(
        child: Icon(Icons.fastfood_rounded, size: 28, color: Color(0xFF94A3B8)),
      );
    }
  }

  Widget _buildColumnCard({
    required double width,
    required int index,
    required String title,
    required VoidCallback onTap,
    required Widget imageWidget,
  }) {
    // Elegant, modern card ratio
    final double cardHeight = width * 1.22;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: width,
        height: cardHeight,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFFF1F5F9),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(11.5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 1. Food Image (floating cleanly on white background)
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(6, 6, 6, 2),
                    child: imageWidget,
                  ),
                ),
              ),

              // 2. Category Title: Ortalanmış (Görsel 4)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 7),
                child: SizedBox(
                  width: double.infinity,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.center,
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.0,
                        color: const Color(0xFF0F172A),
                        letterSpacing: -0.2,
                      ),
                    ),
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
