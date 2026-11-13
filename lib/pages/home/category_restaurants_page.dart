import 'package:flutter/material.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/pages/home/widgets/restaurant_grid.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/utils/region_filter_helper.dart';
import 'package:provider/provider.dart';

class CategoryRestaurantsPage extends StatelessWidget {
  final String categoryName;
  final List<Restaurant> allRestaurants;

  const CategoryRestaurantsPage({
    super.key,
    required this.categoryName,
    required this.allRestaurants,
  });

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);

    // 1. Önce aktif şehir/bölgeye göre filtrele (listen: true ile konum değişirse sayfa anında güncellenir)
    final regionFiltered = RegionFilterHelper.filterRestaurants(
      restaurants: allRestaurants,
      context: context,
      listen: true,
    );

    // 2. Kategori adına veya menü içeriğine göre filtrele
    final query = RegionFilterHelper.normalize(categoryName);
    final List<Restaurant> filteredRestaurants;

    // Kategori anahtar kelimeleri ve eşanlamlıları
    List<String> keywords = [query];
    if (query.contains('burger') || query.contains('fast')) {
      keywords.addAll(['burger', 'fast', 'sandvic', 'sandwich', 'hotdog', 'tost', 'nugget', 'tavuk']);
    } else if (query.contains('doner') || query.contains('durum')) {
      keywords.addAll(['doner', 'durum', 'shawarma', 'sawarma', 'lawas', 'lavas', 'kebap']);
    } else if (query.contains('pizza')) {
      keywords.addAll(['pizza', 'pide', 'lahmacun']);
    } else if (query.contains('tatli') || query.contains('dessert') || query.contains('syji') || query.contains('suji')) {
      keywords.addAll(['tatli', 'dessert', 'syji', 'suji', 'pasta', 'tort', 'kek', 'dondurma', 'cheesecake', 'waffle']);
    } else if (query.contains('icejek') || query.contains('icecek') || query.contains('icgi') || query.contains('drink')) {
      keywords.addAll(['icejek', 'icecek', 'icgi', 'drink', 'kola', 'cola', 'pepsi', 'fanta', 'sprite', 'cay', 'kofe', 'kahve', 'latte', 'suw', 'ayran', 'sok', 'limonad']);
    } else if (query.contains('salat') || query.contains('salad')) {
      keywords.addAll(['salat', 'salad']);
    } else if (query.contains('corba') || query.contains('soup')) {
      keywords.addAll(['corba', 'soup']);
    }

    if (categoryName.toLowerCase() == "hepsi") {
      filteredRestaurants = List.from(regionFiltered);
    } else {
      filteredRestaurants = regionFiltered.where((res) {
        final resNameNorm = RegionFilterHelper.normalize(res.name);
        final resCatNorm = RegionFilterHelper.normalize(res.category);
        
        bool resMatch = keywords.any((k) => resCatNorm.contains(k) || resNameNorm.contains(k));
        if (resMatch) return true;

        bool foodMatch = res.menu.any((food) {
          final foodNameNorm = RegionFilterHelper.normalize(food.name);
          final foodDescNorm = RegionFilterHelper.normalize(food.description);
          final foodCatNorm = RegionFilterHelper.normalize(food.category);
          return keywords.any((k) => 
            foodNameNorm.contains(k) || 
            foodDescNorm.contains(k) || 
            foodCatNorm.contains(k)
          );
        });

        return foodMatch;
      }).toList();
    }

    filteredRestaurants.sort((a, b) {
      if (a.isOpen && !b.isOpen) return -1;
      if (!a.isOpen && b.isOpen) return 1;
      return 0;
    });

    final isRu = langProvider.selectedLang == 'RU';

    final emptyMessage = isRu
        ? "В этой категории ресторанов не найдено."
        : "Bu kategoriýada restoran tapylmady.";

    final backButtonText = isRu
        ? "Назад"
        : "Yza dolan";

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          langProvider.getCategoryName(categoryName).toUpperCase(),
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 18,
            letterSpacing: -0.5,
          ),
        ),
      ),
      body: filteredRestaurants.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.search_off_rounded, size: 80, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text(
                    emptyMessage,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                    child: Text(backButtonText, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  )
                ],
              ),
            )
          : SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  RestaurantGrid(restaurants: filteredRestaurants),
                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }
}
