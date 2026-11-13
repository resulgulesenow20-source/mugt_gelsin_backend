import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:provider/provider.dart';

class GelsinQuickCategories extends StatelessWidget {
  final Function(String) onCategorySelected;
  final VoidCallback onMoreSelected;

  const GelsinQuickCategories({
    super.key,
    required this.onCategorySelected,
    required this.onMoreSelected,
  });

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    final isRu = lang.selectedLang == 'RU';

    final categories = [
      {
        'title': isRu ? 'Еда' : 'Iýmit',
        'target': 'Iýmit',
        'icon': Icons.restaurant_rounded,
        'image': 'https://images.unsplash.com/photo-1551183053-bf91a1d81141?w=160&q=80',
        'local': 'assets/images/cat_pasta.png',
      },
      {
        'title': isRu ? 'Напитки' : 'Içgiler',
        'target': 'Içgiler',
        'icon': Icons.local_drink_rounded,
        'image': 'https://images.unsplash.com/photo-1551024709-8f23befc6f87?w=160&q=80',
        'local': 'assets/images/cat_drink.png',
      },
      {
        'title': isRu ? 'Десерты' : 'Süýjüler',
        'target': 'Süýjüler',
        'icon': Icons.cake_rounded,
        'image': 'https://images.unsplash.com/photo-1565958011703-44f9829ba187?w=160&q=80',
        'local': 'assets/images/cat_dessert.png',
      },
      {
        'title': isRu ? 'Маркет' : 'Gündelik\nzerurlyklar',
        'target': 'Gündelik zerurlyklar',
        'icon': Icons.shopping_basket_rounded,
        'image': 'https://images.unsplash.com/photo-1542838132-92c53300491e?w=160&q=80',
        'local': 'assets/images/cat_market.png',
      },
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...categories.map((cat) {
            return _buildCategoryItem(
              title: cat['title'] as String,
              imageUrl: cat['image'] as String,
              icon: cat['icon'] as IconData,
              onTap: () => onCategorySelected(cat['target'] as String),
            );
          }),
          _buildMoreItem(
            title: isRu ? 'Новые\nуслуги' : 'Täze\nhyzmatlar',
            onTap: onMoreSelected,
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryItem({
    required String title,
    required String imageUrl,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 64,
        child: Column(
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: const Color(0xFFF6F3FC),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFECE4FA), width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2B0F6B).withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(19),
                child: kIsWeb
                    ? Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return Container(
                            color: Colors.white,
                            child: Center(
                              child: Icon(icon, color: const Color(0xFFE2E8F0), size: 28),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: Colors.white,
                          child: Center(
                            child: Icon(icon, color: const Color(0xFFE2E8F0), size: 28),
                          ),
                        ),
                      )
                    : CachedNetworkImage(
                        imageUrl: imageUrl,
                        fit: BoxFit.cover,
                        memCacheWidth: 150,
                        memCacheHeight: 150,
                        placeholder: (context, url) => Container(
                          color: Colors.white,
                          child: Center(
                            child: Icon(icon, color: const Color(0xFFE2E8F0), size: 28),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: Colors.white,
                          child: Center(
                            child: Icon(icon, color: const Color(0xFFE2E8F0), size: 28),
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: GoogleFonts.nunito(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1C0D43),
                height: 1.15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMoreItem({
    required String title,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 64,
        child: Column(
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFFBCA6F0),
                  width: 1.4,
                  style: BorderStyle.solid,
                ),
              ),
              child: Center(
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: Color(0xFF2B0F6B),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: GoogleFonts.nunito(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1C0D43),
                height: 1.15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
