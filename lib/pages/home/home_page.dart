import 'dart:async';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/material.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/pages/home/widgets/home_address_bar.dart';
import 'package:mugut_gelsin/pages/home/widgets/home_search_bar.dart';
import 'package:mugut_gelsin/pages/profile/live_support_page.dart';
import 'package:mugut_gelsin/pages/home/widgets/active_order_widget.dart';
import 'package:mugut_gelsin/pages/home/widgets/home_empty_state.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/pages/home/widgets/banner_slider.dart';
import 'package:mugut_gelsin/pages/home/widgets/category_list.dart';
import 'package:mugut_gelsin/pages/home/all_categories_page.dart';
import 'package:mugut_gelsin/pages/home/widgets/daily_offer_widget.dart';
import 'package:mugut_gelsin/pages/home/daily_offers_page.dart';
import 'package:mugut_gelsin/pages/home/widgets/wallet_progress_widget.dart';
import 'package:mugut_gelsin/pages/home/notifications_page.dart';
import 'package:mugut_gelsin/providers/notification_provider.dart';
import 'package:mugut_gelsin/pages/home/widgets/filter_chips.dart';
import 'package:mugut_gelsin/pages/home/widgets/horizontal_restaurant_list.dart';
import 'package:mugut_gelsin/pages/home/widgets/restaurant_grid.dart';
import 'package:mugut_gelsin/services/api_service.dart';
import 'package:mugut_gelsin/utils/dummy_data.dart';
import 'package:mugut_gelsin/pages/home/widgets/horizontal_food_list.dart';
import 'package:mugut_gelsin/pages/restaurant/all_restaurants_page.dart';
import 'package:mugut_gelsin/pages/restaurant/all_foods_page.dart';
import 'package:mugut_gelsin/presentation/common/cards/food_card.dart';
import 'package:mugut_gelsin/pages/restaurant/restaurant_detail_page.dart';
import 'package:mugut_gelsin/providers/address_provider.dart';
import 'package:mugut_gelsin/models/campaign_model.dart';
import 'package:mugut_gelsin/models/top_category_model.dart';
import 'package:mugut_gelsin/pages/home/category_restaurants_page.dart';
import 'package:mugut_gelsin/providers/region_provider.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart';
import 'package:mugut_gelsin/pages/home/widgets/region_selection_dialog.dart';
import 'package:mugut_gelsin/pages/home/widgets/guest_welcome_overlay.dart';
import 'package:mugut_gelsin/utils/distance_helper.dart';
import 'package:mugut_gelsin/utils/region_filter_helper.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Restaurant> displayedRestaurants = [];
  List<Restaurant> allRestaurants = []; //
  List<Campaign> _campaigns = []; // âœ… Orijinal listeyi tutmak için
  List<TopCategory> _topCategories = []; // Dynamic Top Categories
  List<FoodWithRestaurant> cheapestFoods = []; // âœ… En ucuz yemekler listesi
  List<FoodWithRestaurant> matchedFoods = []; // âœ… Arama ile eşleşen yemekler
  String _searchQuery = ""; // âœ… Mevcut arama sorgusu
  bool isLoading = true;
  Timer? _searchDebounce; // âœ… Arama geciktirici (performans için)
  int _lastResetCounter = 0; // âœ… Sıfırlama takibi için
  final ScrollController _scrollController = ScrollController(); // âœ… Yukarı kaydırmak için
  Set<String> _selectedFilters = {}; // Missing filter state

  void _toggleFilter(String filter) {
    setState(() {
      if (_selectedFilters.contains(filter)) {
        _selectedFilters.remove(filter);
      } else {
        _selectedFilters.add(filter);
      }
    });
  }
  
  String _normalizeString(String text) {
    return RegionFilterHelper.normalize(text);
  }

  void _showAllFoods() {
    setState(() {
      _searchQuery = "Tüm Ürünler";
      matchedFoods = [];
      for (var res in allRestaurants) {
        for (var food in res.menu) {
          matchedFoods.add(FoodWithRestaurant(
            food: food,
            restaurantId: res.id,
            restaurantName: res.name,
          ));
        }
      }
      displayedRestaurants = List.from(allRestaurants);
    });
  }

  @override
  void initState() {
    super.initState();
    _loadData(); // ✅ Veriyi servisten çek
    
    // Adresleri de yükle ki ana sayfada hemen görüksün
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final authProvider = context.read<AuthProvider>();
      final addressProvider = context.read<AddressProvider>();
      final regionProvider = context.read<RegionProvider>();
      
      // Ensure guest region is completely loaded from local storage before checking
      if (!regionProvider.isInitialized) {
        await regionProvider.loadGuestRegion();
      }

      if (authProvider.isLoggedIn) {
        await addressProvider.fetchAddresses();
      }
    });
  }

  List<Restaurant> _getRegionFilteredRestaurants(List<Restaurant> sourceList) {
    return RegionFilterHelper.filterRestaurants(
      restaurants: sourceList,
      context: context,
    );
  }

  @override
  void dispose() {
    _searchDebounce?.cancel(); // ✅ Timer'ı temizle
    _scrollController.dispose(); // ✅ Controller'ı temizle
    super.dispose();
  }

  Future<void> _loadData() async {
    final apiService = ApiService();
    final restaurants = await apiService.fetchRestaurants();
    List<Campaign> campaignsData = [];
    try {
      campaignsData = await apiService.fetchCampaigns();
    } catch (e) {
      debugPrint("Campaigns load error: $e");
    }
    final topCategoriesData = await apiService.fetchTopCategories();
    setState(() {
      _campaigns = campaignsData;
      _topCategories = topCategoriesData;
      if (restaurants.isEmpty) {
        allRestaurants = dummyRestaurants;
      } else {
        allRestaurants = restaurants;
      }

      // âœ… EN UCUZ YEMEKLERİ HESAPLA
      cheapestFoods = [];
      for (var res in allRestaurants) {
        for (var food in res.menu) {
          cheapestFoods.add(FoodWithRestaurant(
            food: food,
            restaurantId: res.id,
            restaurantName: res.name,
          ));
        }
      }
      // Fiyata göre sırala ve ilk 10'u al
      cheapestFoods.sort((a, b) => a.food.price.compareTo(b.food.price));
      if (cheapestFoods.length > 10) {
        cheapestFoods = cheapestFoods.sublist(0, 10);
      }

      displayedRestaurants = List.from(allRestaurants);
      isLoading = false;
    });
  }

  void _filterRestaurants(String query) {
    // âœ… Performans için debounce ekle
    if (_searchDebounce?.isActive ?? false) _searchDebounce!.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      
      setState(() {
        _searchQuery = query;
        if (query.isEmpty) {
          displayedRestaurants = List.from(allRestaurants);
          matchedFoods = [];
        } else {
          final lowercaseQuery = query.toLowerCase();
          
          // 1. Restoran Filtreleme
          displayedRestaurants = allRestaurants.where((res) {
            final nameMatch = _normalizeString(res.name).contains(lowercaseQuery);
            final catMatch = _normalizeString(res.category).contains(lowercaseQuery);
            final foodMatch = res.menu.any((food) => 
              _normalizeString(food.name).contains(lowercaseQuery) || 
              _normalizeString(food.description).contains(lowercaseQuery)
            );
            return nameMatch || catMatch || foodMatch;
          }).toList();

          // 2. Özel Ürün Eşleşmeleri
          matchedFoods = [];
          for (var res in allRestaurants) {
            for (var food in res.menu) {
              if (_normalizeString(food.name).contains(lowercaseQuery) || 
                  _normalizeString(food.description).contains(lowercaseQuery)) {
                matchedFoods.add(FoodWithRestaurant(
                  food: food,
                  restaurantId: res.id,
                  restaurantName: res.name,
                ));
              }
            }
          }
        }
      });
    });
  }

  void _filterByCategory(String categoryName) {
    if (categoryName.toLowerCase() == "hepsi") {
      // "Hepsi" seçilirse arama sorgusunu temizle ve tüm restoranları göster
      setState(() {
        _searchQuery = "";
        displayedRestaurants = List<Restaurant>.from(allRestaurants);
      });
    } else {
      // Diğer kategorilerde yeni sayfaya git (aktif şehre göre filtrelenmiş restoranları gönder)
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CategoryRestaurantsPage(
            categoryName: categoryName,
            allRestaurants: _getRegionFilteredRestaurants(allRestaurants),
          ),
        ),
      );
    }
  }

  void _navigateToRestaurant(String restaurantId) {
    final restaurant = allRestaurants.firstWhere(
      (res) => res.id == restaurantId,
      orElse: () => allRestaurants.first,
    );
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RestaurantDetailPage(restaurant: restaurant),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // ✅ NAVIGASYON VE DİL TAKİBİ
    final navProvider = context.watch<NavigationProvider>();
    final langProvider = context.watch<LanguageProvider>();
    
    // Region, Auth ve Address provider'larını izleyerek bölge değiştiğinde sayfanın yenilenmesini sağla
    context.watch<RegionProvider>();
    context.watch<AuthProvider>();
    context.watch<AddressProvider>();

    // 🚀 PERFORMANS: Filtrelemeyi build başına yalnızca bir kez hesapla
    final filteredDisplayedRestaurants = _getRegionFilteredRestaurants(displayedRestaurants);
    final filteredAllRestaurants = _getRegionFilteredRestaurants(allRestaurants);
    final validResIds = filteredDisplayedRestaurants.map((e) => e.id).toSet();
    final currentMatchedFoods = matchedFoods.where((f) => validResIds.contains(f.restaurantId)).toList();
    final filteredCheapestFoods = cheapestFoods.where((f) => validResIds.contains(f.restaurantId)).toList();
    final effectiveCheapestFoods = currentMatchedFoods.isNotEmpty ? currentMatchedFoods : filteredCheapestFoods;
    
    // âœ… SIFIRLAMA SİNYALİ KONTROLÜ
    if (navProvider.resetHomeCounter > _lastResetCounter) {
      _lastResetCounter = navProvider.resetHomeCounter;
      _searchQuery = "";
      matchedFoods = [];
      displayedRestaurants = List.from(allRestaurants);

      // Sayfayı en yukarı kaydır
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    }

    if (navProvider.homeMode == HomeMode.allProducts && _searchQuery != "Tüm Ürünler" && !isLoading) {
      // Bir sonraki frame'de çalışması için WidgetsBinding kullan
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showAllFoods();
      });
    }

    return Scaffold(
      backgroundColor: AppColors.background, // Beyaz/gri arka plan
      body: isLoading 
          ? const Center(child: CircularProgressIndicator()) 
          : Stack(
              children: [
                // Pull-to-refresh sırasında tepede "bölünme" (boşluk) görünmemesi için arkaya beyaz zemin atıyoruz.
                Positioned(
                  top: -500, // Extend way up for pull to refresh
                  left: 0,
                  right: 0,
                  height: 550, // 500 up + 50 down
                  child: const IgnorePointer(
                    child: SizedBox(
                      width: double.infinity,
                      height: 550,
                      child: ColoredBox(
                        color: Color(0xFF2B0F6B), // Same as header for seamless stretch
                      ),
                    ),
                  ),
                ),
                RefreshIndicator(
                  onRefresh: _loadData,
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: EdgeInsets.zero,
                    physics: const AlwaysScrollableScrollPhysics(), // Important for stretch feel
                    child: Column(
                      children: [

                        // --- SLIM, ELEGANT PURPLE TOP APP BAR ---
                        Container(
                          padding: EdgeInsets.only(
                            top: MediaQuery.of(context).padding.top > 0 ? (MediaQuery.of(context).padding.top + 2) : 10,
                            bottom: 8, // Slim, compact bottom padding
                            left: 16,
                            right: 16,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2B0F6B), // Dark Purple
                            borderRadius: BorderRadius.vertical(
                              bottom: Radius.elliptical(MediaQuery.of(context).size.width, 14),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // Sol: Menü İkonu
                              IconButton(
                                icon: const Icon(Icons.menu_rounded, color: Colors.white, size: 26),
                                onPressed: () {
                                  Scaffold.of(context).openDrawer();
                                },
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                              ),
                              // Orta: Logo
                              Padding(
                                padding: const EdgeInsets.only(left: 6.0),
                                child: RichText(
                                  text: TextSpan(
                                    style: GoogleFonts.nunito(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 24,
                                      height: 1.0,
                                      letterSpacing: -0.5,
                                    ),
                                    children: const [
                                      TextSpan(text: "mugt", style: TextStyle(color: Colors.white)),
                                      TextSpan(text: "gelsin", style: TextStyle(color: Color(0xFFFFD500))),
                                    ],
                                  ),
                                ),
                              ),
                              // Sağ: Bildirim
                              Consumer<NotificationProvider>(
                                builder: (context, notifProvider, _) {
                                  final unreadCount = notifProvider.unreadCount;
                                  return InkWell(
                                    onTap: () async {
                                      notifProvider.markAllAsRead();
                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => const NotificationsPage(),
                                        ),
                                      );
                                    },
                                    borderRadius: BorderRadius.circular(20),
                                    child: Container(
                                      width: 40,
                                      height: 40,
                                      alignment: Alignment.center,
                                      child: Stack(
                                        alignment: Alignment.center,
                                        clipBehavior: Clip.none,
                                        children: [
                                          const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 26),
                                          if (unreadCount > 0)
                                            Positioned(
                                              top: -3,
                                              right: -4,
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                                                alignment: Alignment.center,
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFFFFD500),
                                                  shape: BoxShape.circle,
                                                  border: Border.all(color: const Color(0xFF2B0F6B), width: 1.5),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: Colors.black.withValues(alpha: 0.25),
                                                      blurRadius: 4,
                                                      offset: const Offset(0, 1),
                                                    ),
                                                  ],
                                                ),
                                                child: Text(
                                                  unreadCount > 9 ? "9+" : "$unreadCount",
                                                  style: const TextStyle(
                                                    color: Color(0xFF1C0A46),
                                                    fontSize: 9.5,
                                                    fontWeight: FontWeight.w900,
                                                    height: 1.0,
                                                  ),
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
                        
                        const SizedBox(height: 6),
                        
                        // Orta: Adres Çubuğu
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.06),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const HomeAddressBar(),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          color: AppColors.background,
                          constraints: BoxConstraints(minHeight: MediaQuery.of(context).size.height),
                          child: Column(
                            children: [
                              // 🔍 ARAMA MODU: Sadece ürünler ve dükkanlar
                              if (_searchQuery.isNotEmpty) ...[
                                if (filteredDisplayedRestaurants.isEmpty && currentMatchedFoods.isEmpty)
                                  HomeEmptyState(onRetry: _loadData)
                                else ...[
                                  if (currentMatchedFoods.isNotEmpty) ...[
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          langProvider.translate('matched_products'),
                                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20, letterSpacing: -0.5),
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 12),
                                      child: ListView.builder(
                                        shrinkWrap: true,
                                        physics: const NeverScrollableScrollPhysics(),
                                        itemCount: currentMatchedFoods.length,
                                        itemBuilder: (context, index) {
                                          final item = currentMatchedFoods[index];
                                          return FoodCard(
                                            food: item.food,
                                            restaurantId: item.restaurantId,
                                            restaurantName: item.restaurantName,
                                            onTap: () => _navigateToRestaurant(item.restaurantId),
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                  if (filteredDisplayedRestaurants.isNotEmpty) ...[
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          langProvider.translate('matched_restaurants'),
                                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20, letterSpacing: -0.5),
                                        ),
                                      ),
                                    ),
                                    RestaurantGrid(restaurants: filteredDisplayedRestaurants),
                                  ],
                                ],
                              ],

                              // 🏠 ANA SAYFA MODU: Banner, Kategori, Fırsatlar
                              if (_searchQuery.isEmpty) ...[
                                BannerSlider(
                                  campaigns: _campaigns,
                                  restaurants: filteredAllRestaurants,
                                  onRestaurantSelected: _navigateToRestaurant,
                                  onCategorySelected: _filterByCategory,
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      GestureDetector(
                                        onTap: () async {
                                          final selectedCat = await Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) => AllCategoriesPage(
                                                categories: _topCategories,
                                                allRestaurants: filteredAllRestaurants,
                                                onCategorySelected: _filterByCategory,
                                              ),
                                            ),
                                          );
                                          if (selectedCat != null && selectedCat is String) {
                                            _filterByCategory(selectedCat);
                                          }
                                        },
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              langProvider.translate('all'),
                                              style: GoogleFonts.inter(
                                                color: const Color(0xFF5D3EBC),
                                                fontWeight: FontWeight.w800,
                                                fontSize: 14,
                                              ),
                                            ),
                                            const SizedBox(width: 2),
                                            const Icon(Icons.chevron_right_rounded, color: Color(0xFF5D3EBC), size: 18),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                CategoryList(
                                  topCategories: _topCategories,
                                  onCategorySelected: (cat) => _filterByCategory(cat),
                                ),

                                const SizedBox(height: 12),

                                if (filteredDisplayedRestaurants.isEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 40),
                                    child: HomeEmptyState(onRetry: _loadData),
                                  )
                                else ...[
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      crossAxisAlignment: CrossAxisAlignment.center,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              langProvider.translate('highlights'),
                                              style: GoogleFonts.inter(
                                                fontWeight: FontWeight.w900,
                                                fontSize: 18,
                                                color: const Color(0xFF130A2A),
                                                letterSpacing: -0.4,
                                              ),
                                            ),
                                            const SizedBox(width: 5),
                                            const Text("⭐", style: TextStyle(fontSize: 17)),
                                          ],
                                        ),
                                        GestureDetector(
                                          onTap: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (context) => AllRestaurantsPage(restaurants: filteredDisplayedRestaurants),
                                              ),
                                            );
                                          },
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                "${langProvider.translate('all')} (${filteredDisplayedRestaurants.length})",
                                                style: GoogleFonts.inter(
                                                  color: const Color(0xFF5D3EBC),
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 14,
                                                ),
                                              ),
                                              const SizedBox(width: 2),
                                              const Icon(Icons.chevron_right_rounded, color: Color(0xFF5D3EBC), size: 18),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  HorizontalRestaurantList(restaurants: filteredDisplayedRestaurants),
                                  
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      crossAxisAlignment: CrossAxisAlignment.center,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              langProvider.translate('best_deals'),
                                              style: GoogleFonts.inter(
                                                fontWeight: FontWeight.w900,
                                                fontSize: 18,
                                                color: const Color(0xFF130A2A),
                                                letterSpacing: -0.4,
                                              ),
                                            ),
                                            const SizedBox(width: 5),
                                            const Text("🔥", style: TextStyle(fontSize: 17)),
                                          ],
                                        ),
                                        GestureDetector(
                                          onTap: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (context) => AllFoodsPage(foods: effectiveCheapestFoods),
                                              ),
                                            );
                                          },
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                "${langProvider.translate('all')} (${effectiveCheapestFoods.length})",
                                                style: GoogleFonts.inter(
                                                  color: const Color(0xFF5D3EBC),
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 14,
                                                ),
                                              ),
                                              const SizedBox(width: 2),
                                              const Icon(Icons.chevron_right_rounded, color: Color(0xFF5D3EBC), size: 18),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  HorizontalFoodList(
                                    items: effectiveCheapestFoods,
                                    onItemTap: (item) => _navigateToRestaurant(item.restaurantId),
                                  ),
                                  
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      crossAxisAlignment: CrossAxisAlignment.center,
                                      children: [
                                        Text(
                                          langProvider.translate('restaurants'),
                                          style: GoogleFonts.inter(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 18,
                                            color: const Color(0xFF130A2A),
                                            letterSpacing: -0.4,
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (context) => AllRestaurantsPage(restaurants: filteredDisplayedRestaurants),
                                              ),
                                            );
                                          },
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                langProvider.translate('view_all'),
                                                style: GoogleFonts.inter(
                                                  color: const Color(0xFF5D3EBC),
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 14,
                                                ),
                                              ),
                                              const SizedBox(width: 2),
                                              const Icon(Icons.chevron_right_rounded, color: Color(0xFF5D3EBC), size: 18),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  RestaurantGrid(restaurants: filteredDisplayedRestaurants),
                                ],
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 120),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
