import 'dart:async';
import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/pages/home/widgets/home_address_bar.dart';
import 'package:mugut_gelsin/pages/home/widgets/home_search_bar.dart';
import 'package:mugut_gelsin/pages/home/widgets/home_search_results.dart';
import 'package:mugut_gelsin/pages/profile/live_support_page.dart';
import 'package:mugut_gelsin/pages/home/widgets/active_order_widget.dart';
import 'package:mugut_gelsin/pages/home/widgets/home_empty_state.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/pages/home/widgets/banner_slider.dart';
import 'package:mugut_gelsin/pages/home/widgets/category_list.dart';
import 'package:mugut_gelsin/pages/home/widgets/dine_gelsinde_banner.dart';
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
import 'package:mugut_gelsin/utils/search_engine.dart';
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
  List<FoodWithRestaurant> exclusiveFoods = []; // 👑 Diňe Gelsin'de özel menüler
  List<FoodWithRestaurant> matchedFoods = []; // ✅ Arama ile eşleşen yemekler
  String _searchQuery = ""; // ✅ Mevcut arama sorgusu
  bool isLoading = true;
  Timer? _searchDebounce; // ✅ Arama geciktirici (performans için)
  StreamSubscription<List<Restaurant>>? _restaurantSub; // ✅ Canlı restoran durumu dinleyici
  int _lastResetCounter = 0; // ✅ Sıfırlama takibi için
  int _lastAllProductsCounter = 0; // ✅ Tüm yemekler geçiş takibi için
  final ScrollController _scrollController = ScrollController(); // ✅ Yukarı kaydırmak için
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  bool _isSearchFocused = false;
  List<String> _recentSearches = [];
  static const String _recentSearchesKey = 'home_recent_searches_v1';
  Set<String> _selectedFilters = {}; // Missing filter state
  int _shuffleSeed = Random().nextInt(1 << 30);
  int _refreshNonce = 0;
  DateTime? _lastFullFetchAt;
  bool _didRefreshHaptic = false;
  Set<String> _avoidFrontFoodKeys = {};
  Set<String> _avoidFrontRestaurantIds = {};
  final Set<String> _latestFrontFoodKeys = {};
  final Set<String> _latestFrontRestaurantIds = {};

  String _foodKey(FoodWithRestaurant item) => '${item.restaurantId}::${item.food.id}';

  List<Restaurant> _shuffleByOpenWithSeed(List<Restaurant> source, int salt) {
    final openList = source.where((r) => r.isOpen).toList();
    final closedList = source.where((r) => !r.isOpen).toList();

    if (_avoidFrontRestaurantIds.isNotEmpty && openList.length > 2) {
      final backOpen = openList.where((r) => !_avoidFrontRestaurantIds.contains(r.id)).toList();
      final prevFrontOpen = openList.where((r) => _avoidFrontRestaurantIds.contains(r.id)).toList();
      backOpen.shuffle(Random((_shuffleSeed + salt) & 0x3FFFFFFF));
      prevFrontOpen.shuffle(Random((_shuffleSeed + salt + 3) & 0x3FFFFFFF));
      final combinedOpen = [...backOpen, ...prevFrontOpen];
      final int trackCount = (combinedOpen.length / 2).ceil().clamp(1, 6);
      for (int i = 0; i < trackCount; i++) {
        _latestFrontRestaurantIds.add(combinedOpen[i].id);
      }
      closedList.shuffle(Random((_shuffleSeed + salt + 7) & 0x3FFFFFFF));
      return [...combinedOpen, ...closedList];
    }

    openList.shuffle(Random((_shuffleSeed + salt) & 0x3FFFFFFF));
    closedList.shuffle(Random((_shuffleSeed + salt + 7) & 0x3FFFFFFF));
    final int trackCount = (openList.length / 2).ceil().clamp(0, 6);
    for (int i = 0; i < trackCount; i++) {
      _latestFrontRestaurantIds.add(openList[i].id);
    }
    return [...openList, ...closedList];
  }

  List<FoodWithRestaurant> _interleaveByShop(List<FoodWithRestaurant> items, Random rng) {
    if (items.length <= 1) return List<FoodWithRestaurant>.from(items);
    final Map<String, List<FoodWithRestaurant>> byShop = {};
    for (final item in items) {
      byShop.putIfAbsent(item.restaurantId, () => []).add(item);
    }
    final shopKeys = byShop.keys.toList()..shuffle(rng);
    for (final k in shopKeys) {
      byShop[k]!.shuffle(rng);
    }
    final List<FoodWithRestaurant> interleaved = [];
    int depth = 0;
    bool addedAny = true;
    while (addedAny) {
      addedAny = false;
      for (final k in shopKeys) {
        final list = byShop[k]!;
        if (depth < list.length) {
          interleaved.add(list[depth]);
          addedAny = true;
        }
      }
      depth++;
    }
    return interleaved;
  }

  List<FoodWithRestaurant> _interleaveAndShuffleFoods(List<FoodWithRestaurant> source, int salt) {
    if (source.length <= 1) return source;
    final rng = Random((_shuffleSeed + salt) & 0x3FFFFFFF);

    List<FoodWithRestaurant> result;
    if (_avoidFrontFoodKeys.isNotEmpty && source.length > 2) {
      final backItems = source.where((item) => !_avoidFrontFoodKeys.contains(_foodKey(item))).toList();
      final prevFrontItems = source.where((item) => _avoidFrontFoodKeys.contains(_foodKey(item))).toList();
      if (backItems.isNotEmpty) {
        result = [
          ..._interleaveByShop(backItems, rng),
          ..._interleaveByShop(prevFrontItems, Random((_shuffleSeed + salt + 19) & 0x3FFFFFFF)),
        ];
      } else {
        result = _interleaveByShop(source, rng);
      }
    } else {
      result = _interleaveByShop(source, rng);
    }

    final int trackCount = (result.length / 2).ceil().clamp(1, 6);
    for (int i = 0; i < trackCount; i++) {
      _latestFrontFoodKeys.add(_foodKey(result[i]));
    }
    return result;
  }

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
  
  void _onSearchFocusChanged() {
    if (!mounted) return;
    if (_searchFocusNode.hasFocus && !_isSearchFocused) {
      setState(() {
        _isSearchFocused = true;
      });
    }
    // Not: Klavye kapatıldığında veya ekrana yanlışlıkla dokunulduğunda arama ekranı kendiliğinden kapanmaz;
    // kullanıcı "Ýap", arama çubuğundaki "X" veya alt menü üzerinden kapatır.
  }

  Future<void> _loadRecentSearches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_recentSearchesKey) ?? [];
      if (mounted) {
        setState(() => _recentSearches = saved);
      }
    } catch (_) {}
  }

  Future<void> _saveRecentSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return;
    final normNew = SearchEngine.normalize(trimmed);
    final updated = [
      trimmed,
      ..._recentSearches.where((item) => SearchEngine.normalize(item) != normNew),
    ].take(6).toList();
    if (mounted) {
      setState(() => _recentSearches = updated);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_recentSearchesKey, updated);
    } catch (_) {}
  }

  Future<void> _removeRecentSearch(String query) async {
    final updated = _recentSearches.where((e) => e != query).toList();
    if (mounted) {
      setState(() => _recentSearches = updated);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_recentSearchesKey, updated);
    } catch (_) {}
  }

  Future<void> _clearRecentSearches() async {
    if (mounted) {
      setState(() => _recentSearches = []);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_recentSearchesKey);
    } catch (_) {}
  }

  void _applyQuickSearch(String query) {
    _searchController.text = query;
    _searchController.selection = TextSelection.fromPosition(
      TextPosition(offset: query.length),
    );
    _saveRecentSearch(query);
    _applySearchImmediate(query);
    _searchFocusNode.unfocus();
  }

  void _clearSearch() {
    if (!mounted) return;
    _searchDebounce?.cancel();
    _searchController.clear();
    _searchFocusNode.unfocus();
    setState(() {
      _searchQuery = "";
      _isSearchFocused = false;
      displayedRestaurants = List.from(allRestaurants);
      matchedFoods = [];
    });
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
            deliveryFee: res.deliveryFee,
            restaurantIsOpen: res.isOpen,
            deliveryTime: res.deliveryTime,
            restaurantRating: res.rating,
            restaurantReviewCount: res.reviewCount,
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
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarDividerColor: Colors.transparent,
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

    _searchFocusNode.addListener(_onSearchFocusChanged);
    _loadRecentSearches();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final nav = context.read<NavigationProvider>();
      nav.isHomeSearchActive = () => mounted && (_searchQuery.trim().isNotEmpty || _isSearchFocused);
      nav.onClearHomeSearch = _clearSearch;
    });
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
    exclusiveFoods = [];
    final List<FoodWithRestaurant> fallbackFoods = [];
    for (var res in allRestaurants) {
      if (!res.isOpen) continue; // Kapalı dükkanların ürünleri vitrine çıkmaz
      for (var food in res.menu) {
        if (!food.isAvailable || !food.inStock) continue; // Stokta biten ürünler vitrine çıkmaz
        final item = FoodWithRestaurant(
          food: food,
          restaurantId: res.id,
          restaurantName: res.name,
          minOrderAmount: res.minOrderAmount,
          deliveryFee: res.deliveryFee,
          restaurantIsOpen: res.isOpen,
          deliveryTime: res.deliveryTime,
          restaurantRating: res.rating,
          restaurantReviewCount: res.reviewCount,
        );
        if (food.isGelsinExclusive &&
            food.exclusiveApproved &&
            food.oldPrice != null &&
            food.oldPrice! > food.price) {
          exclusiveFoods.add(item);
        }
        if (_isDrink(food)) continue;
        cheapestFoods.add(item);
        if (food.isCampaign || (food.oldPrice != null && food.oldPrice! > food.price) || food.isDailyOffer) {
          campaignFoods.add(item);
        } else {
          fallbackFoods.add(item);
        }
      }
    }
    exclusiveFoods.sort((a, b) {
      final cmp = b.food.discountPercent.compareTo(a.food.discountPercent);
      if (cmp != 0) return cmp;
      return a.food.price.compareTo(b.food.price);
    });
    cheapestFoods.sort((a, b) => a.food.price.compareTo(b.food.price));
    if (cheapestFoods.length > 15) {
      cheapestFoods = cheapestFoods.sublist(0, 15);
    }
    if (campaignFoods.length < 18 && fallbackFoods.isNotEmpty) {
      final shuffledFallback = List<FoodWithRestaurant>.from(fallbackFoods)
        ..shuffle(Random((_shuffleSeed + 888) & 0x3FFFFFFF));
      for (var item in shuffledFallback) {
        if (!campaignFoods.any((cf) => cf.food.id == item.food.id && cf.restaurantId == item.restaurantId)) {
          campaignFoods.add(item);
        }
        if (campaignFoods.length >= 24) break;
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
    _searchController.dispose();
    _searchFocusNode.removeListener(_onSearchFocusChanged);
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _prepareReshuffle() {
    _avoidFrontFoodKeys = Set<String>.from(_latestFrontFoodKeys);
    _avoidFrontRestaurantIds = Set<String>.from(_latestFrontRestaurantIds);
    _shuffleSeed = Random().nextInt(1 << 30);
    _refreshNonce++;
    if (allRestaurants.isNotEmpty) {
      _recalculateFoods();
    }
  }

  Future<void> _handlePullToRefresh() async {
    HapticFeedback.lightImpact();
    final bool canFastReshuffle =
        allRestaurants.isNotEmpty &&
        _lastFullFetchAt != null &&
        DateTime.now().difference(_lastFullFetchAt!) < const Duration(seconds: 60);

    if (canFastReshuffle) {
      await Future.delayed(const Duration(milliseconds: 420));
      if (mounted) {
        setState(() => _prepareReshuffle());
        HapticFeedback.selectionClick();
      }
      return;
    }

    await Future.wait([
      _loadData(forceRefresh: true, reshuffleAtEnd: true),
      Future.delayed(const Duration(milliseconds: 450)),
    ]);
    if (mounted) {
      HapticFeedback.selectionClick();
    }
  }

  Future<void> _loadData({bool forceRefresh = false, bool reshuffleAtEnd = false}) async {
    if (forceRefresh && !reshuffleAtEnd) {
      if (mounted) {
        setState(() => _prepareReshuffle());
      } else {
        _prepareReshuffle();
      }
    }
    final apiService = ApiService();
    try {
      // ⚡ Parallel Loading: Bütin maglumatlary yzly-yzyna däl-de, bir wagtda parallel çekýäris!
      final results = await Future.wait([
        apiService.fetchRestaurants(forceRefresh: forceRefresh).timeout(const Duration(seconds: 8)),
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
      _lastFullFetchAt = DateTime.now();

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
        if (reshuffleAtEnd) {
          _prepareReshuffle();
        } else {
          _recalculateFoods();
        }
        displayedRestaurants = List.from(allRestaurants);
        isLoading = false;
        if (context.read<NavigationProvider>().homeMode == HomeMode.allProducts) {
          _showAllFoods();
        }
      });

      // 📡 Canlı Restoran Durumu Dinleyici (Yalnızca bir kez bağlanır; yenilemede ekstra rebuild yapmaz)
      _restaurantSub ??= apiService.getRestaurantsStream().listen((streamRestaurants) {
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
      if (mounted && (isLoading || reshuffleAtEnd)) {
        setState(() {
          if (allRestaurants.isEmpty) allRestaurants = dummyRestaurants.where((r) => !r.isMarket && !r.isWater && !r.isTaxi).toList();
          if (reshuffleAtEnd) {
            _prepareReshuffle();
          } else {
            _recalculateFoods();
          }
          displayedRestaurants = List.from(allRestaurants);
          isLoading = false;
        });
      }
    }
  }

  void _applySearchImmediate(String query) {
    if (!mounted) return;
    final trimmed = query.trim();
    setState(() {
      _searchQuery = trimmed;
      if (trimmed.isEmpty) {
        if (!_searchFocusNode.hasFocus) {
          _isSearchFocused = false;
        }
        displayedRestaurants = List.from(allRestaurants);
        matchedFoods = [];
      } else {
        final bundle = SearchEngine.search(
          restaurants: allRestaurants,
          rawQuery: trimmed,
        );
        displayedRestaurants = bundle.restaurants.map((e) => e.restaurant).toList();
        matchedFoods = bundle.foods.map((e) => e.item).toList();
      }
    });
  }

  void _filterRestaurants(String query) {
    if (_searchDebounce?.isActive ?? false) _searchDebounce!.cancel();
    if (query.trim().isEmpty) {
      _applySearchImmediate("");
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 120), () {
      _applySearchImmediate(query);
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
      Navigator.of(context, rootNavigator: true).push(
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
    Navigator.of(context, rootNavigator: true).push(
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

    // ✅ SIFIRLAMA & TÜM YEMEKLER SİNYALLERİ (filtreleme öncesi, ilk karede tek hamlede geçiş için)
    if (navProvider.resetHomeCounter > _lastResetCounter) {
      _lastResetCounter = navProvider.resetHomeCounter;
      _prepareReshuffle();
      _searchQuery = "";
      _isSearchFocused = false;
      _searchController.clear();
      _searchFocusNode.unfocus();
      matchedFoods = [];
      displayedRestaurants = List.from(allRestaurants);

      if (_scrollController.hasClients) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _scrollController.hasClients) {
            _scrollController.jumpTo(0);
          }
        });
      }
    }

    void prepareAllFoodsSync() {
      if (allRestaurants.isEmpty && ApiService.cachedRestaurants != null && ApiService.cachedRestaurants!.isNotEmpty) {
        allRestaurants = ApiService.cachedRestaurants!.where((r) => !r.isMarket && !r.isWater && !r.isTaxi).toList();
      }
      _searchQuery = "Tüm Ürünler";
      matchedFoods = [];
      for (final res in allRestaurants) {
        if (!res.isOpen) continue;
        for (final food in res.menu) {
          if (!food.isAvailable || !food.inStock) continue;
          if (_isDrink(food)) continue;
          matchedFoods.add(FoodWithRestaurant(
            food: food,
            restaurantId: res.id,
            restaurantName: res.name,
            minOrderAmount: res.minOrderAmount,
            deliveryFee: res.deliveryFee,
            restaurantIsOpen: res.isOpen,
            deliveryTime: res.deliveryTime,
            restaurantRating: res.rating,
            restaurantReviewCount: res.reviewCount,
          ));
        }
      }
      displayedRestaurants = List.from(allRestaurants);
    }

    if (navProvider.allProductsCounter > _lastAllProductsCounter) {
      _lastAllProductsCounter = navProvider.allProductsCounter;
      prepareAllFoodsSync();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scrollController.hasClients) {
          _scrollController.jumpTo(0);
        }
      });
    } else if (navProvider.homeMode == HomeMode.allProducts && _searchQuery != "Tüm Ürünler" && !isLoading) {
      prepareAllFoodsSync();
    }

    // 🚀 PERFORMANS: Filtrelemeyi build başına yalnızca bir kez hesapla (Açık olanlar başta, kapalı olanlar en sonda)
    // Açılışta ve yenilemede restoran ve yemek kartları bölüm bazlı akıllı biçimde karıştırılır
    _latestFrontFoodKeys.clear();
    _latestFrontRestaurantIds.clear();
    final bool isDefaultBrowse = _searchQuery.trim().isEmpty;
    final rawFiltered = _getRegionFilteredRestaurants(displayedRestaurants);
    final filteredDisplayedRestaurants = isDefaultBrowse
        ? _shuffleByOpenWithSeed(rawFiltered, 303)
        : (List<Restaurant>.from(rawFiltered)
          ..sort((a, b) {
            if (a.isOpen && !b.isOpen) return -1;
            if (!a.isOpen && b.isOpen) return 1;
            return 0;
          }));
    final filteredAllRestaurants = _getRegionFilteredRestaurants(allRestaurants);
    final validResIds = filteredDisplayedRestaurants.map((e) => e.id).toSet();
    final rawMatchedFoods = matchedFoods.where((f) {
      if (!validResIds.contains(f.restaurantId)) return false;
      if (_searchQuery == "Tüm Ürünler" && _isDrink(f.food)) return false;
      return true;
    }).toList();
    final currentMatchedFoods = _searchQuery == "Tüm Ürünler"
        ? _interleaveAndShuffleFoods(rawMatchedFoods, 909)
        : rawMatchedFoods;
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

    final freeDeliveryRestaurants = _shuffleByOpenWithSeed(
      rawFiltered.where((r) {
        final fee = r.getEffectiveDeliveryFee(userLat, userLng, userRegion: currentRegion, userDistrict: currentDistrict);
        return fee <= 0.0;
      }).toList(),
      101,
    );

    final paidDeliveryRestaurants = _shuffleByOpenWithSeed(
      rawFiltered.where((r) {
        final fee = r.getEffectiveDeliveryFee(userLat, userLng, userRegion: currentRegion, userDistrict: currentDistrict);
        return fee > 0.0;
      }).toList(),
      202,
    );

    // 🔥 TREND RESTORANLAR (Açık trend olanlar ve diğer açıklar her yenilemede arkadan öne rotasyon yapar)
    final openTrendFlagged = _shuffleByOpenWithSeed(
      rawFiltered.where((r) => r.isOpen && r.isTrending).toList(),
      404,
    );
    final openTrendOthers = _shuffleByOpenWithSeed(
      rawFiltered.where((r) => r.isOpen && !r.isTrending).toList(),
      417,
    );
    final closedTrend = rawFiltered.where((r) => !r.isOpen).toList()
      ..shuffle(Random((_shuffleSeed + 431) & 0x3FFFFFFF));
    final trendRestaurants = [...openTrendFlagged, ...openTrendOthers, ...closedTrend];

    // 🍕 Sadece Kampanyalı Yemek Menüleri (İçecekler Hariç - Dükkanlara göre dağıtılıp karıştırılır)
    final filteredCampaignFoods = _interleaveAndShuffleFoods(
      campaignFoods.where((f) => validResIds.contains(f.restaurantId)).toList(),
      505,
    );
    final filteredExclusiveFoods = _interleaveAndShuffleFoods(
      exclusiveFoods.where((f) => validResIds.contains(f.restaurantId)).toList(),
      707,
    );
    final effectiveCampaignFoods = currentMatchedFoods.isNotEmpty
        ? currentMatchedFoods.where((f) => !_isDrink(f.food)).toList()
        : filteredCampaignFoods;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: const Color(0xFF531ABF), // Gelsin Orijinal Moru
        body: Column(
          children: [
                  // 1. ÜST BİRLEŞİK MOR BAŞLIK ALANI (Orijinal Gelsin Moru - Düz Tek Renk)
                  Container(
                    color: const Color(0xFF531ABF),
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 7),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 1. En üstte: gelsin Logo (Ortada) ve Bildirim Zili (Sağda)
                            SizedBox(
                              height: 36,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  // Ortalanmış Sarı gelsin Logosu
                                  Center(
                                    child: Text(
                                      "gelsin",
                                      style: GoogleFonts.nunito(
                                        color: const Color(0xFFFFD500),
                                        fontSize: 25,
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
                                            width: 36,
                                            height: 36,
                                            alignment: Alignment.center,
                                            child: Stack(
                                              alignment: Alignment.center,
                                              clipBehavior: Clip.none,
                                              children: [
                                                const Icon(Icons.notifications_outlined, color: Colors.white, size: 24),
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
                            // 2. Yukarı çekilmiş Adres Çubuğu (Siziň salgyňyz + Şehir)
                            Transform.translate(
                              offset: const Offset(0, -3),
                              child: const HomeAddressBar(),
                            ),
                            const SizedBox(height: 1),
                            // 3. Arama Çubuğu
                            HomeSearchBar(
                              controller: _searchController,
                              focusNode: _searchFocusNode,
                              alwaysShowClear: _isSearchFocused,
                              onTap: () {
                                if (!_isSearchFocused) {
                                  setState(() => _isSearchFocused = true);
                                }
                              },
                              onSearchChanged: _filterRestaurants,
                              onSubmitted: (value) {
                                _saveRecentSearch(value);
                                _applySearchImmediate(value);
                              },
                              onClear: _clearSearch,
                              onRefresh: () => _loadData(forceRefresh: true),
                            ),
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
                          : CustomScrollView(
                              controller: _scrollController,
                              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                              physics: const BouncingScrollPhysics(
                                parent: AlwaysScrollableScrollPhysics(),
                              ),
                              slivers: [
                                CupertinoSliverRefreshControl(
                                  refreshTriggerPullDistance: 84.0,
                                  refreshIndicatorExtent: 58.0,
                                  builder: (context, refreshState, pulledExtent, refreshTriggerPullDistance, refreshIndicatorExtent) {
                                    return _buildRefreshControl(
                                      context,
                                      refreshState,
                                      pulledExtent,
                                      refreshTriggerPullDistance,
                                      refreshIndicatorExtent,
                                    );
                                  },
                                  onRefresh: _handlePullToRefresh,
                                ),
                                SliverPadding(
                                  padding: EdgeInsets.only(
                                    bottom: (_isSearchFocused || _searchQuery.isNotEmpty)
                                        ? MediaQuery.viewInsetsOf(context).bottom + 24
                                        : 0,
                                  ),
                                  sliver: SliverToBoxAdapter(
                                    child: Column(
                                      children: [
                                        SizedBox(height: (_isSearchFocused || _searchQuery.trim().isNotEmpty) ? 4 : 10),
                                        Container(
                                          color: AppColors.background,
                                          child: Column(
                                            children: [
                              // 🔍 TÜM ÜRÜNLER MODU
                              if (_searchQuery == "Tüm Ürünler") ...[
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
                                            showRestaurantName: true,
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
                              ]
                              // 🔍 PROFESYONEL ARAMA SONUÇLARI
                              else if (_searchQuery.trim().isNotEmpty) ...[
                                HomeSearchResults(
                                  query: _searchQuery.trim(),
                                  regionRestaurants: filteredAllRestaurants,
                                  campaigns: _campaigns,
                                  topCategories: _topCategories,
                                  userLat: userLat,
                                  userLng: userLng,
                                  currentRegion: currentRegion,
                                  currentDistrict: currentDistrict,
                                  onSelectSuggestion: _applyQuickSearch,
                                  onClearSearch: _clearSearch,
                                ),
                              ]
                              // 🔎 ODAKLANILMIŞ BOŞ ARAMA (Geçmiş + Popüler Aramalar + Hızlı Restoranlar)
                              else if (_isSearchFocused) ...[
                                HomeSearchDiscovery(
                                  recentSearches: _recentSearches,
                                  quickRestaurants: filteredAllRestaurants,
                                  topCategories: _topCategories,
                                  userLat: userLat,
                                  userLng: userLng,
                                  currentRegion: currentRegion,
                                  currentDistrict: currentDistrict,
                                  onSelectQuery: _applyQuickSearch,
                                  onSelectCategory: (categoryQuery) {
                                    _searchFocusNode.unfocus();
                                    _saveRecentSearch(categoryQuery);
                                    _filterByCategory(categoryQuery);
                                  },
                                  onRemoveRecent: _removeRecentSearch,
                                  onClearRecent: _clearRecentSearches,
                                  onTapRestaurant: (res) => _navigateToRestaurant(res.id),
                                  onDismiss: _clearSearch,
                                ),
                              ],

                              // 🏠 ANA SAYFA MODU: Banner, Kategori, Fırsatlar
                              if (_searchQuery.isEmpty && !_isSearchFocused) ...[
                                RepaintBoundary(
                                  child: BannerSlider(
                                    campaigns: _campaigns,
                                    restaurants: filteredAllRestaurants,
                                    onRestaurantSelected: _navigateToRestaurant,
                                    onCategorySelected: _filterByCategory,
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Expanded(
                                        child: Row(
                                          children: [
                                            _buildSectionIconBox(Icons.lunch_dining_rounded),
                                            const SizedBox(width: 8),
                                            Flexible(
                                              child: Text(
                                                langProvider.selectedLang == 'RU'
                                                    ? "Категории"
                                                    : (langProvider.selectedLang == 'TR' ? "Mutfaklar" : "Tagamlar"),
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.nunito(
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 16.5,
                                                  height: 1.35,
                                                  color: const Color(0xFF130A2A),
                                                  letterSpacing: -0.2,
                                                ),
                                              ),
                                            ),
                                          ],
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

                                RepaintBoundary(
                                  child: CategoryList(
                                    topCategories: _topCategories,
                                    onCategorySelected: (cat) => _filterByCategory(cat),
                                  ),
                                ),

                                if (filteredExclusiveFoods.isNotEmpty)
                                  RepaintBoundary(
                                    child: DineGelsinBanner(
                                      items: filteredExclusiveFoods,
                                      refreshToken: _refreshNonce,
                                    ),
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
                                          Expanded(
                                            child: Row(
                                              children: [
                                                _buildSectionIconBox(Icons.delivery_dining_rounded),
                                                const SizedBox(width: 8),
                                                Flexible(
                                                  child: Text(
                                                    langProvider.translate('free_delivery_shops'),
                                                    overflow: TextOverflow.ellipsis,
                                                    style: GoogleFonts.nunito(
                                                      fontWeight: FontWeight.w600,
                                                      fontSize: 16.5,
                                                      height: 1.35,
                                                      color: const Color(0xFF130A2A),
                                                      letterSpacing: -0.2,
                                                    ),
                                                  ),
                                                ),
                                              ],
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
                                    RepaintBoundary(
                                      child: HorizontalRestaurantList(
                                        restaurants: freeDeliveryRestaurants,
                                        refreshToken: _refreshNonce,
                                      ),
                                    ),
                                  ],
                                  
                                  // 2. 🔥 TREND RESTORANLAR (Mugt getirenin hemen altında)
                                  if (trendRestaurants.isNotEmpty) ...[
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        crossAxisAlignment: CrossAxisAlignment.center,
                                        children: [
                                          Expanded(
                                            child: Row(
                                              children: [
                                                _buildSectionIconBox(Icons.local_fire_department_rounded),
                                                const SizedBox(width: 8),
                                                Flexible(
                                                  child: Text(
                                                    langProvider.translate('trend_restaurants'),
                                                    overflow: TextOverflow.ellipsis,
                                                    style: GoogleFonts.nunito(
                                                      fontWeight: FontWeight.w600,
                                                      fontSize: 16.5,
                                                      height: 1.35,
                                                      color: const Color(0xFF130A2A),
                                                      letterSpacing: -0.2,
                                                    ),
                                                  ),
                                                ),
                                              ],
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
                                    RepaintBoundary(
                                      child: HorizontalRestaurantList(
                                        restaurants: trendRestaurants,
                                        campaigns: _campaigns,
                                        refreshToken: _refreshNonce,
                                      ),
                                    ),
                                  ],

                                  // 💰 MUGT GAPJYK ÖDÜL İLERLEME ÇUBUĞU (Müşteri Yorumları Üstü)
                                  const RepaintBoundary(child: WalletProgressWidget()),

                                  // ⭐ MÜŞTERİ YORUMLARI AKIŞI (Sadece seçili şehre ait restoranlar - rotasyonlu)
                                  RepaintBoundary(
                                    child: HomeReviewsFeed(
                                      allRestaurants: filteredAllRestaurants,
                                      shuffleSeed: _shuffleSeed,
                                    ),
                                  ),

                                  // 3. 🍕 SAÝLANANLAR (Sadece Kampanyalı Yemek Menüleri - İçecekler Hariç!)
                                  if (effectiveCampaignFoods.isNotEmpty) ...[
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        crossAxisAlignment: CrossAxisAlignment.center,
                                        children: [
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              _buildSectionIconBox(Icons.restaurant_rounded),
                                              const SizedBox(width: 8),
                                              Text(
                                                langProvider.translate('highlights'),
                                                style: GoogleFonts.nunito(
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 19,
                                                  height: 1.2,
                                                  color: const Color(0xFF22095E),
                                                  letterSpacing: -0.3,
                                                ),
                                              ),
                                            ],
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
                                            behavior: HitTestBehavior.opaque,
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  "${langProvider.translate('all')} (${effectiveCampaignFoods.length})",
                                                  style: GoogleFonts.nunito(
                                                    color: const Color(0xFF4B1BBF),
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 13.5,
                                                    height: 1.25,
                                                  ),
                                                ),
                                                const SizedBox(width: 2),
                                                const Icon(Icons.chevron_right_rounded, color: Color(0xFF4B1BBF), size: 18),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    RepaintBoundary(
                                      child: HorizontalFoodList(
                                        items: effectiveCampaignFoods,
                                        onItemTap: (item) => _navigateToRestaurant(item.restaurantId),
                                        refreshToken: _refreshNonce,
                                      ),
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
                                          Expanded(
                                            child: Row(
                                              children: [
                                                _buildSectionIconBox(Icons.storefront_rounded),
                                                const SizedBox(width: 8),
                                                Flexible(
                                                  child: Text(
                                                    langProvider.translate('restaurants'),
                                                    overflow: TextOverflow.ellipsis,
                                                    style: GoogleFonts.nunito(
                                                      fontWeight: FontWeight.w600,
                                                      fontSize: 16.5,
                                                      height: 1.35,
                                                      color: const Color(0xFF130A2A),
                                                      letterSpacing: -0.2,
                                                    ),
                                                  ),
                                                ),
                                              ],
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
                                    RepaintBoundary(
                                      child: HorizontalRestaurantList(
                                        restaurants: paidDeliveryRestaurants,
                                        refreshToken: _refreshNonce,
                                      ),
                                    ),
                                  ],
                                  
                                  // 4. 🍽️ TÜM RESTORANLAR IZGARASI
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      crossAxisAlignment: CrossAxisAlignment.center,
                                      children: [
                                        Expanded(
                                          child: Row(
                                            children: [
                                              _buildSectionIconBox(Icons.grid_view_rounded),
                                              const SizedBox(width: 8),
                                              Flexible(
                                                child: Text(
                                                  langProvider.translate('view_all'),
                                                  overflow: TextOverflow.ellipsis,
                                                  style: GoogleFonts.nunito(
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 16.5,
                                                    height: 1.35,
                                                    color: const Color(0xFF130A2A),
                                                    letterSpacing: -0.2,
                                                  ),
                                                ),
                                              ),
                                            ],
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
                                ],
                              ],
                            ],
                          ),
                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                if (_searchQuery.isEmpty && !_isSearchFocused && filteredDisplayedRestaurants.isNotEmpty)
                                  SliverRestaurantGrid(
                                    restaurants: filteredDisplayedRestaurants,
                                  ),
                                const SliverToBoxAdapter(
                                  child: SizedBox(height: 150),
                                ),
                              ],
                            ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildRefreshControl(
    BuildContext context,
    RefreshIndicatorMode refreshState,
    double pulledExtent,
    double refreshTriggerPullDistance,
    double refreshIndicatorExtent,
  ) {
    if (refreshState == RefreshIndicatorMode.inactive) {
      _didRefreshHaptic = false;
      return const SizedBox.shrink();
    }
    if (refreshState == RefreshIndicatorMode.armed && !_didRefreshHaptic) {
      _didRefreshHaptic = true;
      HapticFeedback.mediumImpact();
    }

    final double progress = (pulledExtent / refreshTriggerPullDistance).clamp(0.0, 1.0);
    final double opacity = ((pulledExtent - 6.0) / 24.0).clamp(0.0, 1.0);
    final bool isDrag = refreshState == RefreshIndicatorMode.drag;

    const Color indicatorColor = Color(0xFF5E48B8);

    return SizedBox(
      height: pulledExtent,
      width: double.infinity,
      child: ClipRect(
        child: Center(
          child: OverflowBox(
            minWidth: 0,
            maxWidth: 44,
            minHeight: 0,
            maxHeight: 44,
            alignment: Alignment.center,
            child: RepaintBoundary(
              child: Opacity(
                opacity: isDrag ? opacity : 1.0,
                child: isDrag
                    ? CupertinoActivityIndicator.partiallyRevealed(
                        radius: 15,
                        color: indicatorColor,
                        progress: progress,
                      )
                    : const CupertinoActivityIndicator(
                        radius: 15,
                        color: indicatorColor,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Soft lavender rounded icon badge matching the Highlights section header.
  Widget _buildSectionIconBox(IconData icon) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: const Color(0xFFEDE8FA),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        icon,
        color: const Color(0xFF4B1BBF),
        size: 16,
      ),
    );
  }
}
