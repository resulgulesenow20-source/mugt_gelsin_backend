import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/pages/home/widgets/restaurant_grid.dart';
import 'package:mugut_gelsin/pages/restaurant/restaurant_detail_page.dart' show detectFoodCategory;
import 'package:mugut_gelsin/presentation/common/cards/food_card.dart';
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

    // 1. Aktif şehir/bölgeye göre filtrele
    final regionFiltered = RegionFilterHelper.filterRestaurants(
      restaurants: allRestaurants,
      context: context,
      listen: true,
    );

    final query = RegionFilterHelper.normalize(categoryName);
    final isAll = categoryName.toLowerCase() == "hepsi";

    final isDrinkCategory = query.contains('icejek') ||
        query.contains('icecek') ||
        query.contains('icgi') ||
        query.contains('drink') ||
        query.contains('napit');

    final isBurgerCategory = query.contains('burger') || query.contains('fast');
    final isDonerCategory = query.contains('doner') ||
        query.contains('durum') ||
        query.contains('shawarma') ||
        query.contains('sawarma');
    final isPizzaCategory = query.contains('pizza');
    final isDessertCategory = query.contains('tatli') ||
        query.contains('dessert') ||
        query.contains('syji') ||
        query.contains('suji') ||
        query.contains('tort');
    final isSaladCategory = query.contains('salat') || query.contains('salad');
    final isSoupCategory = query.contains('corba') || query.contains('soup');

    // Kategori anahtar kelimeleri
    List<String> keywords = [query];
    if (isBurgerCategory) {
      keywords.addAll(['burger', 'fast', 'sandvic', 'sandwich', 'hotdog', 'tost', 'nugget', 'tavuk']);
    } else if (isDonerCategory) {
      keywords.addAll(['doner', 'durum', 'shawarma', 'sawarma', 'lawas', 'lavas', 'kebap', 'iskender']);
    } else if (isPizzaCategory) {
      keywords.addAll(['pizza', 'pide', 'lahmacun']);
    } else if (isDessertCategory) {
      keywords.addAll(['tatli', 'dessert', 'syji', 'suji', 'pasta', 'tort', 'kek', 'dondurma', 'cheesecake', 'waffle', 'kunefe', 'baklava']);
    } else if (isDrinkCategory) {
      keywords.addAll([
        'icejek', 'icecek', 'icgi', 'drink', 'kola', 'cola', 'pepsi', 'fanta', 'sprite',
        'cay', 'kofe', 'kahve', 'latte', 'suw', 'ayran', 'sok', 'limonad', 'fuse tea',
        'fusetea', 'lipton', 'red bull', 'redbull', 'kompot', 'borjomi', 'cappuccino', 'espresso'
      ]);
    } else if (isSaladCategory) {
      keywords.addAll(['salat', 'salad', 'sezar', 'caesar', 'çoban']);
    } else if (isSoupCategory) {
      keywords.addAll(['corba', 'soup', 'merjimek', 'mercimek', 'lagman', 'dograma']);
    }

    // --- 2. ÜRÜNLERİ (FOODS) FİLTRELE ---
    final List<FoodWithRestaurant> matchingFoods = [];

    bool isFoodMatching(Food food) {
      if (isAll) return true;
      final cat = detectFoodCategory(food);
      final foodNameNorm = RegionFilterHelper.normalize(food.name);
      final foodDescNorm = RegionFilterHelper.normalize(food.description);
      final foodCatNorm = RegionFilterHelper.normalize(food.category);

      if (isDrinkCategory) {
        if (cat == 'drinks') return true;
        if (foodCatNorm.contains('icgi') ||
            foodCatNorm.contains('içgi') ||
            foodCatNorm.contains('icecek') ||
            foodCatNorm.contains('drink') ||
            foodCatNorm.contains('napit')) {
          return true;
        }
        final drinkWords = [
          'kola', 'cola', 'pepsi', 'fanta', 'sprite', 'ayran', 'aýran', 'suw', 'şire',
          'sok', 'limonad', 'çay', 'cay', 'kofe', 'kahve', 'coffee', 'latte', 'cappuccino',
          'espresso', 'red bull', 'redbull', 'kompot', 'fuse tea', 'fusetea', 'lipton',
          'borjomi', 'gazly', 'gazsyz', 'mojito', 'mohito', 'fres', 'fresh', 'milkshake', 'ice tea'
        ];
        bool hasWord = drinkWords.any((w) => foodNameNorm.contains(w) || foodDescNorm.contains(w));
        if (hasWord &&
            cat != 'burger' &&
            cat != 'pizza' &&
            cat != 'doner' &&
            cat != 'soup' &&
            cat != 'salad' &&
            cat != 'dessert') {
          return true;
        }
        return false;
      }

      if (isBurgerCategory) {
        return cat == 'burger' ||
            ['burger', 'hamburger', 'cheeseburger', 'tost', 'hotdog', 'sandvic', 'nugget']
                .any((k) => foodCatNorm.contains(k) || foodNameNorm.contains(k));
      }

      if (isDonerCategory) {
        return cat == 'doner' ||
            ['doner', 'durum', 'shawarma', 'sawarma', 'lawas', 'lavas', 'iskender', 'kebap']
                .any((k) => foodCatNorm.contains(k) || foodNameNorm.contains(k));
      }

      if (isPizzaCategory) {
        return cat == 'pizza' ||
            ['pizza', 'pide', 'lahmacun'].any((k) => foodCatNorm.contains(k) || foodNameNorm.contains(k));
      }

      if (isDessertCategory) {
        return cat == 'dessert' ||
            cat == 'tatli' ||
            ['tatli', 'dessert', 'syji', 'suji', 'pasta', 'tort', 'kek', 'dondurma', 'cheesecake', 'waffle']
                .any((k) => foodCatNorm.contains(k) || foodNameNorm.contains(k));
      }

      if (isSaladCategory) {
        return cat == 'salad' ||
            ['salat', 'salad'].any((k) => foodCatNorm.contains(k) || foodNameNorm.contains(k));
      }

      if (isSoupCategory) {
        return cat == 'soup' ||
            ['corba', 'soup'].any((k) => foodCatNorm.contains(k) || foodNameNorm.contains(k));
      }

      return keywords.any((k) =>
          foodNameNorm.contains(k) ||
          foodDescNorm.contains(k) ||
          foodCatNorm.contains(k));
    }

    for (final res in regionFiltered) {
      for (final food in res.menu) {
        if (isFoodMatching(food)) {
          matchingFoods.add(FoodWithRestaurant(
            food: food,
            restaurantId: res.id,
            restaurantName: res.name,
            minOrderAmount: res.minOrderAmount,
            restaurantIsOpen: res.isOpen,
            deliveryTime: res.deliveryTime,
          ));
        }
      }
    }

    matchingFoods.sort((a, b) {
      if (a.restaurantIsOpen && !b.restaurantIsOpen) return -1;
      if (!a.restaurantIsOpen && b.restaurantIsOpen) return 1;
      return 0;
    });

    // --- 3. RESTORANLARI FİLTRELE (GERÇEKTEN BU KATEGORİDE OLANLAR) ---
    final List<Restaurant> filteredRestaurants;
    if (isAll) {
      filteredRestaurants = List.from(regionFiltered);
    } else {
      filteredRestaurants = regionFiltered.where((res) {
        final resNameNorm = RegionFilterHelper.normalize(res.name);
        final resCatNorm = RegionFilterHelper.normalize(res.category);
        final resTypeNorm = RegionFilterHelper.normalize(res.businessType);

        // İÇGİLER kategorisi için: Sadece Kafe, Coffee, Bar, Çayhana vb. içecek mekanları gösterilir.
        // Dönerci, pizzacı sırf dolabında kola var diye içkiler restoranı olarak gösterilmez!
        if (isDrinkCategory) {
          final drinkPlaces = ['kafe', 'cafe', 'kofe', 'coffee', 'bar', 'icgi', 'içgi', 'icecek', 'drink', 'cayhana', 'tea', 'juice', 'bistro'];
          return drinkPlaces.any((k) =>
              resNameNorm.contains(k) ||
              resCatNorm.contains(k) ||
              resTypeNorm.contains(k));
        }

        // Doğrudan restoran adı/kategorisi eşleşiyor mu?
        bool resDirectMatch = keywords.any((k) =>
            resCatNorm.contains(k) ||
            resNameNorm.contains(k) ||
            resTypeNorm.contains(k));
        if (resDirectMatch) return true;

        // Menüsünde bu kategoriden en az 3 ürün var mı?
        int matchingFoodCount = res.menu.where(isFoodMatching).length;
        return matchingFoodCount >= 3;
      }).toList();
    }

    filteredRestaurants.sort((a, b) {
      if (a.isOpen && !b.isOpen) return -1;
      if (!a.isOpen && b.isOpen) return 1;
      return 0;
    });

    final isRu = langProvider.selectedLang == 'RU';
    final isTr = langProvider.selectedLang == 'TR';

    final productsTabTitle = isRu
        ? "Товары (${matchingFoods.length})"
        : (isTr ? "Ürünler (${matchingFoods.length})" : "Önümler (${matchingFoods.length})");

    final restaurantsTabTitle = isRu
        ? "Заведения (${filteredRestaurants.length})"
        : (isTr ? "Restoranlar (${filteredRestaurants.length})" : "Restoranlar (${filteredRestaurants.length})");

    final emptyFoodsMessage = isRu
        ? "В этой категории товары не найдены."
        : (isTr ? "Bu kategoride ürün bulunamadı." : "Bu kategoriýada önüm tapylmady.");

    final emptyRestaurantsMessage = isRu
        ? "В этой категории заведения не найдены."
        : (isTr ? "Bu kategoride restoran bulunamadı." : "Bu kategoriýada ýöriteleşdirilen restoran tapylmady.");

    final backButtonText = isRu
        ? "Назад"
        : (isTr ? "Geri Dön" : "Yza dolan");

    // Eğer ürün varsa varsayılan olarak ürünler sekmesini aç, yoksa restoranlar sekmesini aç
    final initialIndex = (matchingFoods.isEmpty && filteredRestaurants.isNotEmpty) ? 1 : 0;

    return DefaultTabController(
      length: 2,
      initialIndex: initialIndex,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            langProvider.getCategoryName(categoryName).toUpperCase(),
            style: GoogleFonts.nunito(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 18,
              letterSpacing: -0.5,
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(color: Color(0xFFE2E8F0), width: 1),
                ),
              ),
              child: TabBar(
                labelColor: AppColors.primary,
                unselectedLabelColor: const Color(0xFF64748B),
                indicatorColor: AppColors.primary,
                indicatorWeight: 3,
                indicatorSize: TabBarIndicatorSize.tab,
                labelStyle: GoogleFonts.nunito(fontWeight: FontWeight.w800, fontSize: 14),
                unselectedLabelStyle: GoogleFonts.nunito(fontWeight: FontWeight.w600, fontSize: 14),
                tabs: [
                  Tab(text: productsTabTitle),
                  Tab(text: restaurantsTabTitle),
                ],
              ),
            ),
          ),
        ),
        body: TabBarView(
          children: [
            // SEKME 1: Ürünler / Harytlar
            _buildFoodsTab(context, matchingFoods, emptyFoodsMessage, backButtonText),

            // SEKME 2: Restoranlar / Ýerler
            _buildRestaurantsTab(context, filteredRestaurants, emptyRestaurantsMessage, backButtonText),
          ],
        ),
      ),
    );
  }

  Widget _buildFoodsTab(
    BuildContext context,
    List<FoodWithRestaurant> foods,
    String emptyMessage,
    String backButtonText,
  ) {
    if (foods.isEmpty) {
      return _buildEmptyState(context, emptyMessage, backButtonText);
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      itemCount: foods.length,
      itemBuilder: (context, index) {
        final item = foods[index];
        return FoodCard(
          food: item.food,
          restaurantId: item.restaurantId,
          restaurantName: item.restaurantName,
          minOrderAmount: item.minOrderAmount,
          restaurantIsOpen: item.restaurantIsOpen,
          deliveryTime: item.deliveryTime,
          showRestaurantName: true,
        );
      },
    );
  }

  Widget _buildRestaurantsTab(
    BuildContext context,
    List<Restaurant> restaurants,
    String emptyMessage,
    String backButtonText,
  ) {
    if (restaurants.isEmpty) {
      return _buildEmptyState(context, emptyMessage, backButtonText);
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(top: 14, bottom: 40),
      child: RestaurantGrid(
        restaurants: restaurants,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, String message, String backButtonText) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off_rounded, size: 70, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 15,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              child: Text(
                backButtonText,
                style: GoogleFonts.nunito(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

