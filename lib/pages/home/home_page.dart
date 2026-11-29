import 'dart:async';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'package:mugut_gelsin/pages/home/widgets/ticker_announcement_bar.dart';
import 'package:mugut_gelsin/models/ticker_announcement_model.dart';
import 'package:mugut_gelsin/pages/home/widgets/slim_promo_banner_slider.dart';
import 'package:mugut_gelsin/models/slim_banner_model.dart';
import 'package:mugut_gelsin/models/flash_discount_model.dart';
import 'package:mugut_gelsin/pages/home/widgets/flash_discount_banner.dart';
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
import 'package:mugut_gelsin/pages/home/widgets/home_reviews_feed.dart';
import 'package:mugut_gelsin/pages/home/widgets/guest_welcome_overlay.dart';
import 'package:mugut_gelsin/utils/distance_helper.dart';
import 'package:mugut_gelsin/utils/region_filter_helper.dart';
import 'package:mugut_gelsin/pages/home/widgets/home_shimmer_skeleton.dart';
import 'package:mugut_gelsin/pages/search/search_page.dart';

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
  List<TickerAnnouncement> _tickerAnnouncements = []; // Dynamic Ticker Announcements
  List<SlimBannerItem> _slimBanners = []; // GetirYemek-style Slim Banners
  FlashDiscountCampaign? _flashCampaign; // ⚡ Yemekte Flaş İndirimler Kampanyası
  List<FoodWithRestaurant> cheapestFoods = []; // ✅ En ucuz yemekler listesi
  List<FoodWithRestaurant> campaignFoods = []; // 🍕 Kampanyalı yemekler listesi (içeceksiz)
  List<FoodWithRestaurant> matchedFoods = []; // ✅ Arama ile eşleşen yemekler
  String _searchQuery = ""; // ✅ Mevcut arama sorgusu
  bool isLoading = true;
  Timer? _searchDebounce; // ✅ Arama geciktirici (performans için)
  StreamSubscription<List<Restaurant>>? _restaurantSub; // ✅ Canlı restoran durumu dinleyici
  int _lastResetCounter = 0; // ✅ Sıfırlama takibi için
  int _lastAllProductsCounter = 0; // ✅ Tüm yemekler geçiş takibi için
  final ScrollController _scrollController = ScrollController(); // ✅ Yukarı kaydırmak için
  Set<String> _selectedFilters = {}; // Missing filter state

  bool _isDrink(Food food) {
    final name = food.name.toLowerCase();
    final cat = food.category.toLowerCase();
    if (cat.contains('içgiler') ||
        cat.contains('içecek') ||
        cat.contains('drink') ||
        cat.contains('napitk') ||
        cat.contains('напитк') ||
        cat.contains('beverage') ||
        cat.contains('suwlar') ||
        cat.contains('şireler')) {
      return true;
    }
    final drinkKeywords = [
      'pepsi', 'coca', 'cola', 'fanta', 'sprite', 'lipton', 'fuse tea',
      'fuse', 'ice tea', 'suw', 'su ', ' su', 'ayran', 'kompot', 'sok',
      'şire', 'çay', 'kofe', 'coffee', 'red bull', 'energy', 'energetik',
      'gazly', 'gazsyz', 'meyve suyu', 'limonad', 'lemonade', 'nescafe',
      'latte', 'cappuccino', 'espresso', 'mineral', 'napitok', 'boba',
      'milkshake', 'kokteyl', 'smoothie'
    ];
    return drinkKeywords.any((k) => name.contains(k));
  }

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
    if (allRestaurants.isEmpty && ApiService.cachedRestaurants != null && ApiService.cachedRestaurants!.isNotEmpty) {
      allRestaurants = ApiService.cachedRestaurants!.where((r) => !r.isMarket && !r.isWater && !r.isTaxi).toList();
    }
    setState(() {
      _searchQuery = "Tüm Ürünler";
      matchedFoods = [];
      for (var res in allRestaurants) {
        if (!res.isOpen) continue; // Kapalı restoranların ürünlerini vitrine çıkarma
        for (var food in res.menu) {
          if (!food.isAvailable || !food.inStock) continue; // Stokta olmayanları vitrine çıkarma
          if (_isDrink(food)) continue; // ❌ İçecekleri (pepsi, lipton vb.) tamamen ele, sadece yemekler kalsın!
          matchedFoods.add(FoodWithRestaurant(
            food: food,
            restaurantId: res.id,
            restaurantName: res.name,
            minOrderAmount: res.minOrderAmount,
            restaurantIsOpen: res.isOpen,
            deliveryTime: res.deliveryTime,
          ));
        }
      }
      displayedRestaurants = List.from(allRestaurants);
    });
  }

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Color(0xFF531ABF),
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarDividerColor: Colors.white,
      ),
    );
    // ⚡ Instant Cache Hydration: Eger restoranlar öň ýüklenen bolsa, garaşdyrman derrew görkez!
    if (ApiService.cachedRestaurants != null && ApiService.cachedRestaurants!.isNotEmpty) {
      allRestaurants = ApiService.cachedRestaurants!.where((r) => !r.isMarket && !r.isWater && !r.isTaxi).toList();
      _campaigns = ApiService.cachedCampaigns ?? [];
      _topCategories = ApiService.cachedTopCategories ?? [];
      _tickerAnnouncements = ApiService.cachedTickerAnnouncements ?? [];
      _slimBanners = ApiService.cachedSlimBanners ?? [];
      _flashCampaign = ApiService.cachedFlashDiscount;
      _recalculateFoods();
      displayedRestaurants = List.from(allRestaurants);
      isLoading = false;
    }

    _loadData(); // ✅ Arka planda barlap täzele
    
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

  void _recalculateFoods() {
    cheapestFoods = [];
    campaignFoods = [];
    for (var res in allRestaurants) {
      if (!res.isOpen) continue; // Kapalı dükkanların ürünleri vitrine çıkmaz
      for (var food in res.menu) {
        if (!food.isAvailable || !food.inStock) continue; // Stokta biten ürünler vitrine çıkmaz
        if (_isDrink(food)) continue;
        final item = FoodWithRestaurant(
          food: food,
          restaurantId: res.id,
          restaurantName: res.name,
          minOrderAmount: res.minOrderAmount,
          restaurantIsOpen: res.isOpen,
          deliveryTime: res.deliveryTime,
        );
        cheapestFoods.add(item);
        if (food.isCampaign || (food.oldPrice != null && food.oldPrice! > food.price) || food.isDailyOffer) {
          campaignFoods.add(item);
        }
      }
    }
    cheapestFoods.sort((a, b) => a.food.price.compareTo(b.food.price));
    if (cheapestFoods.length > 15) {
      cheapestFoods = cheapestFoods.sublist(0, 15);
    }
    if (campaignFoods.length < 5) {
      for (var item in cheapestFoods) {
        if (!campaignFoods.any((cf) => cf.food.id == item.food.id && cf.restaurantId == item.restaurantId)) {
          campaignFoods.add(item);
        }
        if (campaignFoods.length >= 10) break;
      }
    }
  }

  List<Restaurant> _getRegionFilteredRestaurants(List<Restaurant> sourceList) {
    return RegionFilterHelper.filterRestaurants(
      restaurants: sourceList,
      context: context,
    );
  }

  @override
  void dispose() {
    _restaurantSub?.cancel(); // ✅ Canlı stream dinleyicisini temizle
    _searchDebounce?.cancel(); // ✅ Timer'ı temizle
    _scrollController.dispose(); // ✅ Controller'ı temizle
    super.dispose();
  }

  Future<void> _loadData() async {
    final apiService = ApiService();
    try {
      // ⚡ Parallel Loading: Bütin maglumatlary yzly-yzyna däl-de, bir wagtda parallel çekýäris!
      final results = await Future.wait([
        apiService.fetchRestaurants(),
        apiService.fetchCampaigns().catchError((e) {
          debugPrint("Campaigns load error: $e");
          return <Campaign>[];
        }),
        apiService.fetchTopCategories().catchError((_) => <TopCategory>[]),
        apiService.fetchTickerAnnouncements().catchError((_) => <TickerAnnouncement>[]),
        apiService.fetchSlimBanners().catchError((_) => <SlimBannerItem>[]),
        apiService.fetchFlashDiscount().catchError((_) => FlashDiscountCampaign(
          isActive: false,
          title: '',
          titleTm: '',
          titleRu: '',
          titleTr: '',
          subtitle: '',
          subtitleTm: '',
          subtitleRu: '',
          subtitleTr: '',
          durationMinutes: 15,
          allRestaurants: true,
          restaurantIds: const [],
          tiers: const [],
        )),
      ]);

      if (!mounted) return;

      final restaurants = results[0] as List<Restaurant>;
      final campaignsData = results[1] as List<Campaign>;
      final topCategoriesData = results[2] as List<TopCategory>;
      final tickerData = results[3] as List<TickerAnnouncement>;
      final slimBannerData = results[4] as List<SlimBannerItem>;
      final flashData = results[5] as FlashDiscountCampaign;

      final filteredCampaigns = campaignsData.where((c) {
        final p = c.placement.toLowerCase().trim();
        return p.isEmpty || p == 'restaurants' || p == 'all' || p == 'restoranlar';
      }).toList();

      setState(() {
        _campaigns = filteredCampaigns;
        _topCategories = topCategoriesData;
        _tickerAnnouncements = tickerData;
        _slimBanners = slimBannerData;
        _flashCampaign = flashData;
        if (restaurants.isEmpty) {
          allRestaurants = dummyRestaurants.where((r) => !r.isMarket && !r.isWater && !r.isTaxi).toList();
        } else {
          allRestaurants = restaurants.where((r) => !r.isMarket && !r.isWater && !r.isTaxi).toList();
        }
        _recalculateFoods();
        displayedRestaurants = List.from(allRestaurants);
        isLoading = false;
        if (context.read<NavigationProvider>().homeMode == HomeMode.allProducts) {
          _showAllFoods();
        }
      });

      // 📡 Canlı Restoran Durumu Dinleyici (Açık/Kapalı anlık güncellenir)
      _restaurantSub?.cancel();
      _restaurantSub = apiService.getRestaurantsStream().listen((streamRestaurants) {
        if (!mounted) return;
        final validStream = streamRestaurants.where((r) => !r.isMarket && !r.isWater && !r.isTaxi).toList();
        if (validStream.isNotEmpty) {
          setState(() {
            allRestaurants = validStream;
            _recalculateFoods();
            if (_searchQuery.isNotEmpty && _searchQuery != "Tüm Ürünler") {
              _filterRestaurants(_searchQuery);
            } else if (context.read<NavigationProvider>().homeMode == HomeMode.allProducts) {
              _showAllFoods();
            } else {
              displayedRestaurants = List.from(allRestaurants);
            }
          });
        }
      }, onError: (e) {
        debugPrint("Restaurants live stream error: $e");
      });
    } catch (e) {
      debugPrint("HomePage _loadData error: $e");
      if (mounted && isLoading) {
        setState(() {
          if (allRestaurants.isEmpty) allRestaurants = dummyRestaurants.where((r) => !r.isMarket && !r.isWater && !r.isTaxi).toList();
          _recalculateFoods();
          displayedRestaurants = List.from(allRestaurants);
          isLoading = false;
        });
      }
    }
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
                  minOrderAmount: res.minOrderAmount,
                  restaurantIsOpen: res.isOpen,
                  deliveryTime: res.deliveryTime,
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

    // 🚀 PERFORMANS: Filtrelemeyi build başına yalnızca bir kez hesapla (Açık olanlar başta, kapalı olanlar en sonda)
    final rawFiltered = _getRegionFilteredRestaurants(displayedRestaurants);
    final filteredDisplayedRestaurants = List<Restaurant>.from(rawFiltered)
      ..sort((a, b) {
        if (a.isOpen && !b.isOpen) return -1;
        if (!a.isOpen && b.isOpen) return 1;
        return 0;
      });
    final filteredAllRestaurants = _getRegionFilteredRestaurants(allRestaurants);
    final validResIds = filteredDisplayedRestaurants.map((e) => e.id).toSet();
    final currentMatchedFoods = matchedFoods.where((f) {
      if (!validResIds.contains(f.restaurantId)) return false;
      if (_searchQuery == "Tüm Ürünler" && _isDrink(f.food)) return false;
      return true;
    }).toList();
    final filteredCheapestFoods = cheapestFoods.where((f) => validResIds.contains(f.restaurantId)).toList();
    final effectiveCheapestFoods = currentMatchedFoods.isNotEmpty ? currentMatchedFoods : filteredCheapestFoods;

    // 🛵 Teslimat Ücretine Göre Restoran Ayrımı (Ücretsiz vs Ücretli)
    final addressProvider = context.watch<AddressProvider>();
    final defaultAddress = addressProvider.defaultAddress;
    final userLat = defaultAddress?.latitude;
    final userLng = defaultAddress?.longitude;
    final authProvider = context.watch<AuthProvider>();
    final regionProvider = context.watch<RegionProvider>();
    final String? currentRegion = authProvider.isLoggedIn && defaultAddress != null ? defaultAddress.city : regionProvider.selectedGuestRegion;
    final String? currentDistrict = authProvider.isLoggedIn && defaultAddress != null ? defaultAddress.district : null;

    final freeDeliveryRestaurants = filteredDisplayedRestaurants.where((r) {
      final fee = r.getEffectiveDeliveryFee(userLat, userLng, userRegion: currentRegion, userDistrict: currentDistrict);
      return fee <= 0.0;
    }).toList()
      ..sort((a, b) {
        if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;
        return 0;
      });

    final paidDeliveryRestaurants = filteredDisplayedRestaurants.where((r) {
      final fee = r.getEffectiveDeliveryFee(userLat, userLng, userRegion: currentRegion, userDistrict: currentDistrict);
      return fee > 0.0;
    }).toList()
      ..sort((a, b) {
        if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;
        return 0;
      });

    // 🔥 TREND RESTORANLAR (Önce Açık olanlar, sonra isTrending, sonra puan ve değerlendirme sayısına göre sıralı)
    final trendRestaurants = List<Restaurant>.from(filteredDisplayedRestaurants)
      ..sort((a, b) {
        if (a.isOpen != b.isOpen) {
          return a.isOpen ? -1 : 1;
        }
        if (a.isTrending != b.isTrending) {
          return a.isTrending ? -1 : 1;
        }
        final double rA = double.tryParse(a.rating) ?? 0.0;
        final double rB = double.tryParse(b.rating) ?? 0.0;
        if (rB != rA) return rB.compareTo(rA);
        return b.reviewCount.compareTo(a.reviewCount);
      });

    // 🍕 Sadece Kampanyalı Yemek Menüleri (İçecekler Hariç!)
    final filteredCampaignFoods = campaignFoods.where((f) => validResIds.contains(f.restaurantId)).toList();
    final effectiveCampaignFoods = currentMatchedFoods.isNotEmpty
        ? currentMatchedFoods.where((f) => !_isDrink(f.food)).toList()
        : filteredCampaignFoods;
    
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

    // ✅ TÜM YEMEKLER SİNYALİ KONTROLÜ
    if (navProvider.allProductsCounter > _lastAllProductsCounter) {
      _lastAllProductsCounter = navProvider.allProductsCounter;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showAllFoods();
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    } else if (navProvider.homeMode == HomeMode.allProducts && _searchQuery != "Tüm Ürünler" && !isLoading) {
      // Bir sonraki frame'de çalışması için WidgetsBinding kullan
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showAllFoods();
      });
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Color(0xFF531ABF),
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarDividerColor: Colors.white,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFF531ABF), // Gelsin Orijinal Moru
        body: Column(
          children: [
                  // 1. ÜST BİRLEŞİK MOR BAŞLIK ALANI (Orijinal Gelsin Moru - Düz Tek Renk)
                  Container(
                    color: const Color(0xFF531ABF),
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 1. En üstte: gelsin Logo (Ortada) ve Bildirim Zili (Sağda)
                            SizedBox(
                              height: 44,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  // Ortalanmış Sarı gelsin Logosu
                                  Center(
                                    child: Text(
                                      "gelsin",
                                      style: GoogleFonts.nunito(
                                        color: const Color(0xFFFFD500),
                                        fontSize: 26,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -0.5,
                                        height: 1.0,
                                      ),
                                    ),
                                  ),
                                  // Sağ köşe Bildirim Zili
                                  Positioned(
                                    right: 0,
                                    child: Consumer<NotificationProvider>(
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
                                            width: 38,
                                            height: 38,
                                            alignment: Alignment.center,
                                            child: Stack(
                                              alignment: Alignment.center,
                                              clipBehavior: Clip.none,
                                              children: [
                                                const Icon(Icons.notifications_outlined, color: Colors.white, size: 25),
                                                if (unreadCount > 0)
                                                  Positioned(
                                                    top: 3,
                                                    right: 3,
                                                    child: Container(
                                                      width: 8,
                                                      height: 8,
                                                      decoration: const BoxDecoration(
                                                        color: Color(0xFFFFD500),
                                                        shape: BoxShape.circle,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 2),
                            // 2. Bir tık altında: Adres Çubuğu
                            const HomeAddressBar(),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // 2. DÜZ BEYAZ GÖVDE (Afiş, Tagamlar ve Restoranlar - Kenarları Düz)
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      color: const Color(0xFFF9F8FC), // Açık yumuşak arka plan (düz kenarlar)
                      child: isLoading
                          ? const HomeShimmerSkeleton()
                          : RefreshIndicator(
                          onRefresh: _loadData,
                          child: SingleChildScrollView(
                            controller: _scrollController,
                            padding: EdgeInsets.zero,
                            physics: const AlwaysScrollableScrollPhysics(),
                            child: Column(
                              children: [
                                const SizedBox(height: 16),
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
                                            minOrderAmount: item.minOrderAmount,
                                            restaurantIsOpen: item.restaurantIsOpen,
                                            deliveryTime: item.deliveryTime,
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
                                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text(
                                        langProvider.selectedLang == 'RU'
                                            ? "Категории"
                                            : (langProvider.selectedLang == 'TR' ? "Mutfaklar" : "Tagamlar"),
                                        style: GoogleFonts.nunito(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 16.5,
                                          height: 1.35,
                                          color: const Color(0xFF130A2A),
                                          letterSpacing: -0.2,
                                        ),
                                      ),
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
                                              langProvider.selectedLang == 'RU'
                                                  ? "Все"
                                                  : (langProvider.selectedLang == 'TR' ? "Tümünü Gör" : "Ählisi"),
                                              style: GoogleFonts.nunito(
                                                color: const Color(0xFF5D3EBC),
                                                fontWeight: FontWeight.w500,
                                                fontSize: 13,
                                              height: 1.35,
                                              ),
                                            ),
                                            const SizedBox(width: 2),
                                            const Icon(Icons.chevron_right_rounded, color: Color(0xFF5D3EBC), size: 16),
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

                                const SizedBox(height: 2),

                                if (filteredDisplayedRestaurants.isEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 24),
                                    child: HomeEmptyState(onRetry: _loadData),
                                  )
                                else ...[
                                  // 1. 🛵 MUGT GETIRÝÄN DÜKKANLAR (Sadece Ücretsiz Teslimat - Motor ikonu kaldırıldı, yazı inceltildi)
                                  if (freeDeliveryRestaurants.isNotEmpty) ...[
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        crossAxisAlignment: CrossAxisAlignment.center,
                                        children: [
                                          Text(
                                            langProvider.translate('free_delivery_shops'),
                                            style: GoogleFonts.nunito(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 16.5,
                                              height: 1.35,
                                              color: const Color(0xFF130A2A),
                                              letterSpacing: -0.2,
                                            ),
                                          ),
                                          GestureDetector(
                                            onTap: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (context) => AllRestaurantsPage(restaurants: freeDeliveryRestaurants),
                                                ),
                                              );
                                            },
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  "${langProvider.translate('all')} (${freeDeliveryRestaurants.length})",
                                                  style: GoogleFonts.nunito(
                                                    color: const Color(0xFF5D3EBC),
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 13.5,
                                                  height: 1.35,
                                              ),
                                                ),
                                                const SizedBox(width: 2),
                                                const Icon(Icons.chevron_right_rounded, color: Color(0xFF5D3EBC), size: 17),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    HorizontalRestaurantList(restaurants: freeDeliveryRestaurants),
                                  ],
                                  
                                  // 2. 🔥 TREND RESTORANLAR (Mugt getirenin hemen altında)
                                  if (trendRestaurants.isNotEmpty) ...[
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        crossAxisAlignment: CrossAxisAlignment.center,
                                        children: [
                                          Text(
                                            langProvider.translate('trend_restaurants'),
                                            style: GoogleFonts.nunito(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 16.5,
                                              height: 1.35,
                                              color: const Color(0xFF130A2A),
                                              letterSpacing: -0.2,
                                            ),
                                          ),
                                          GestureDetector(
                                            onTap: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (context) => AllRestaurantsPage(
                                                    restaurants: trendRestaurants,
                                                    title: langProvider.translate('trend_restaurants'),
                                                  ),
                                                ),
                                              );
                                            },
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  "${langProvider.translate('all')} (${trendRestaurants.length})",
                                                  style: GoogleFonts.nunito(
                                                    color: const Color(0xFF5D3EBC),
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 13.5,
                                                    height: 1.35,
                                                  ),
                                                ),
                                                const SizedBox(width: 2),
                                                const Icon(Icons.chevron_right_rounded, color: Color(0xFF5D3EBC), size: 17),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    HorizontalRestaurantList(
                                      restaurants: trendRestaurants,
                                      campaigns: _campaigns,
                                    ),
                                  ],

                                  // ⭐ MÜŞTERİ YORUMLARI AKIŞI (Sadece seçili şehre ait restoranlar)
                                  HomeReviewsFeed(allRestaurants: filteredAllRestaurants),

                                  // 3. 🍕 SAÝLANANLAR (Sadece Kampanyalı Yemek Menüleri - İçecekler Hariç!)
                                  if (effectiveCampaignFoods.isNotEmpty) ...[
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        crossAxisAlignment: CrossAxisAlignment.center,
                                        children: [
                                          Text(
                                            langProvider.translate('highlights'),
                                            style: GoogleFonts.nunito(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 16.5,
                                              height: 1.35,
                                              color: const Color(0xFF130A2A),
                                              letterSpacing: -0.2,
                                            ),
                                          ),
                                          GestureDetector(
                                            onTap: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (context) => AllFoodsPage(foods: effectiveCampaignFoods),
                                                ),
                                              );
                                            },
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  "${langProvider.translate('all')} (${effectiveCampaignFoods.length})",
                                                  style: GoogleFonts.nunito(
                                                    color: const Color(0xFF5D3EBC),
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 13.5,
                                                  height: 1.35,
                                              ),
                                                ),
                                                const SizedBox(width: 2),
                                                const Icon(Icons.chevron_right_rounded, color: Color(0xFF5D3EBC), size: 17),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    HorizontalFoodList(
                                      items: effectiveCampaignFoods,
                                      onItemTap: (item) => _navigateToRestaurant(item.restaurantId),
                                    ),
                                  ],

                                  // 3. 🏪 ÜCRETLİ RESTORANLAR (Teslimat Ücreti Olan Restoranlar)
                                  if (paidDeliveryRestaurants.isNotEmpty) ...[
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        crossAxisAlignment: CrossAxisAlignment.center,
                                        children: [
                                          Text(
                                            langProvider.translate('restaurants'),
                                            style: GoogleFonts.nunito(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 16.5,
                                              height: 1.35,
                                              color: const Color(0xFF130A2A),
                                              letterSpacing: -0.2,
                                            ),
                                          ),
                                          GestureDetector(
                                            onTap: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (context) => AllRestaurantsPage(restaurants: paidDeliveryRestaurants),
                                                ),
                                              );
                                            },
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  "${langProvider.translate('all')} (${paidDeliveryRestaurants.length})",
                                                  style: GoogleFonts.nunito(
                                                    color: const Color(0xFF5D3EBC),
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 13.5,
                                                  height: 1.35,
                                              ),
                                                ),
                                                const SizedBox(width: 2),
                                                const Icon(Icons.chevron_right_rounded, color: Color(0xFF5D3EBC), size: 17),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    HorizontalRestaurantList(restaurants: paidDeliveryRestaurants),
                                  ],
                                  
                                  // 4. 🍽️ TÜM RESTORANLAR IZGARASI
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      crossAxisAlignment: CrossAxisAlignment.center,
                                      children: [
                                        Text(
                                          langProvider.translate('view_all'),
                                          style: GoogleFonts.nunito(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 16.5,
                                              height: 1.35,
                                            color: const Color(0xFF130A2A),
                                            letterSpacing: -0.2,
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
                                                "${langProvider.translate('all')} (${filteredDisplayedRestaurants.length})",
                                                style: GoogleFonts.nunito(
                                                  color: const Color(0xFF5D3EBC),
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 13.5,
                                                height: 1.35,
                                              ),
                                              ),
                                              const SizedBox(width: 2),
                                              const Icon(Icons.chevron_right_rounded, color: Color(0xFF5D3EBC), size: 17),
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
                        const SizedBox(height: 150),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
