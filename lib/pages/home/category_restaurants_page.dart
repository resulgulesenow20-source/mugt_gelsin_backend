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

    if (categoryName.toLowerCase() == "hepsi") {
      filteredRestaurants = List.from(regionFiltered);
    } else {
      filteredRestaurants = regionFiltered.where((res) {
        final catMatch = RegionFilterHelper.normalize(res.category).contains(query);
        final foodMatch = res.menu.any((food) => 
          RegionFilterHelper.normalize(food.name).contains(query) || 
          RegionFilterHelper.normalize(food.description).contains(query)
        );
        return catMatch || foodMatch;
      }).toList();
    }

    final isTurkmen = langProvider.selectedLang == 'TM';
    final isRussian = langProvider.selectedLang == 'RU';

    final emptyMessage = isTurkmen
        ? "Bu kategoriýada restoran tapylmady."
        : (isRussian ? "В этой категории ресторанов не найдено." : "Bu kategoride restoran bulunamadı.");

    final backButtonText = isTurkmen
        ? "Yza dolan"
        : (isRussian ? "Назад" : "Geri Dön");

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
          categoryName.toUpperCase(),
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
