import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/models/top_category_model.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/pages/home/category_restaurants_page.dart';
import 'package:mugut_gelsin/pages/home/widgets/category_list.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';

class AllCategoriesPage extends StatelessWidget {
  final List<TopCategory> categories;
  final List<Restaurant>? allRestaurants;
  final Function(String)? onCategorySelected;

  const AllCategoriesPage({
    super.key,
    required this.categories,
    this.allRestaurants,
    this.onCategorySelected,
  });

  @override
  Widget build(BuildContext context) {
    final langProvider = context.watch<LanguageProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text(
          langProvider.selectedLang == 'RU' ? "Категории" : "Kategoriýalar",
          style: const TextStyle(
            color: AppColors.textTitle,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textTitle),
      ),
      body: categories.isEmpty
          ? const Center(child: Text("Kategoriya ýok"))
          : GridView.builder(
              padding: const EdgeInsets.all(16.0),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 6,
                mainAxisSpacing: 8,
                childAspectRatio: 0.88, // Daha kare we ykjam
              ),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final cat = categories[index];
                return GestureDetector(
                  onTap: () {
                    if (onCategorySelected != null) {
                      Navigator.pop(context);
                      onCategorySelected!(cat.targetCategory);
                    } else if (allRestaurants != null) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CategoryRestaurantsPage(
                            categoryName: cat.targetCategory,
                            allRestaurants: allRestaurants!,
                          ),
                        ),
                      );
                    } else {
                      Navigator.pop(context, cat.targetCategory);
                    }
                  },
                  child: Container(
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1. Food Image with subtle soft pastel radial halo
                          Expanded(
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      colors: [
                                        CategoryList.pastelHaloForIndex(index),
                                        CategoryList.pastelHaloForIndex(index).withValues(alpha: 0.4),
                                        Colors.white.withValues(alpha: 0.0),
                                      ],
                                      stops: const [0.0, 0.7, 1.0],
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(6, 6, 6, 2),
                                  child: _buildCategoryImage(cat),
                                ),
                              ],
                            ),
                          ),

                          // 2. Category Title: Sol tarafta alttan (Left-aligned at bottom)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 0, 6, 7),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                langProvider.getCategoryName(cat.title),
                                textAlign: TextAlign.left,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.nunito(
                                  fontSize: 12.0,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF0F172A),
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildCategoryImage(TopCategory cat) {
    final String? localCutout = CategoryList.getLocalAssetForCategory(
      cat.targetCategory.isNotEmpty ? cat.targetCategory : cat.title,
    );

    if (localCutout != null) {
      return Image.asset(
        localCutout,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        errorBuilder: (context, error, stackTrace) => _buildNetworkImage(cat.imageUrl),
      );
    }
    return _buildNetworkImage(cat.imageUrl);
  }

  Widget _buildNetworkImage(String url) {
    if (url.trim().isEmpty) {
      return const Center(child: Icon(Icons.fastfood_rounded, size: 28, color: Color(0xFF94A3B8)));
    }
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
            placeholder: (context, url) => const Center(
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 1.5, color: Color(0xFF5D3EBC)),
              ),
            ),
            errorWidget: (context, url, error) => const Center(
              child: Icon(Icons.fastfood_rounded, size: 28, color: Color(0xFF94A3B8)),
            ),
          );
  }
}
