import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/cart_provider.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/lucky_reward_provider.dart';
import 'package:mugut_gelsin/pages/cart/checkout_page.dart';
import 'package:mugut_gelsin/pages/auth/register_page.dart';
import 'package:mugut_gelsin/providers/address_provider.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart' as app_auth;
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/pages/cart/widgets/animated_cart_mascot.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/models/delivery_zone_model.dart';
import 'package:mugut_gelsin/providers/region_provider.dart';
import 'package:mugut_gelsin/services/api_service.dart';
import 'package:mugut_gelsin/utils/dummy_data.dart';
import 'package:mugut_gelsin/presentation/common/cards/compact_food_card.dart';
import 'package:mugut_gelsin/services/analytics_service.dart';
import 'package:mugut_gelsin/widgets/min_order_info_dialog.dart';


class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  static List<FoodWithRestaurant>? _cachedMenuFoods;
  static DateTime? _menuFoodsCacheTime;

  List<Restaurant> _allRestaurants = [];
  List<FoodWithRestaurant> _firestoreMenuFoods = [];
  StreamSubscription? _menuSub;

  static final List<Food> _fallbackMarketFoods = [
    Food(
      id: 'sug_corek_1',
      name: 'Tamdyr çörek',
      description: 'Täzeje yssy tamdyr çöregi',
      price: 5.0,
      imageUrl: 'https://images.unsplash.com/photo-1509440159596-0249088772ff?w=500',
      category: 'Çörek',
    ),
    Food(
      id: 'sug_alma_1',
      name: 'Gyzyl alma 1 kg',
      description: 'Süýji we ter alma',
      price: 12.0,
      imageUrl: 'https://images.unsplash.com/photo-1560806887-1e4cd0b6cbd6?w=500',
      category: 'Miweler',
    ),
    Food(
      id: 'sug_pomidor_1',
      name: 'Ter pomidor 1 kg',
      description: 'Ýerli ter pomidor',
      price: 8.0,
      imageUrl: 'https://images.unsplash.com/photo-1592924357228-91a4daadcfea?w=500',
      category: 'Gök önümler',
    ),
    Food(
      id: 'sug_suyt_1',
      name: 'Süýt 3.2% 1L',
      description: 'Tebigy süýt önümi',
      price: 14.0,
      imageUrl: 'https://images.unsplash.com/photo-1550583724-b2692b85b150?w=500',
      category: 'Süýt önümleri',
    ),
    Food(
      id: 'sug_cola_1',
      name: 'Cola 1L',
      description: 'Sowuk gazly içgi',
      price: 10.0,
      imageUrl: 'https://images.unsplash.com/photo-1622483767028-3f66f32aef97?w=500',
      category: 'Içgiler',
    ),
    Food(
      id: 'sug_banan_1',
      name: 'Banan 1 kg',
      description: 'Täze ýetişen datly banan',
      price: 22.0,
      imageUrl: 'https://images.unsplash.com/photo-1571771894821-ce9b6c11b08e?w=500',
      category: 'Miweler',
    ),
    Food(
      id: 'sug_limon_1',
      name: 'Limon 500g',
      description: 'Täzeje ter limon',
      price: 9.0,
      imageUrl: 'https://images.unsplash.com/photo-1587496679742-bad502958fbf?w=500',
      category: 'Miweler',
    ),
  ];

  static final List<Food> _fallbackRestaurantFoods = [
    Food(
      id: 'sug_cola_can',
      name: 'Coca-Cola 0.33L',
      description: 'Sowuk gazly içgi',
      price: 8.0,
      imageUrl: 'https://images.unsplash.com/photo-1622483767028-3f66f32aef97?w=500',
      category: 'Içgiler',
    ),
    Food(
      id: 'sug_fanta_can',
      name: 'Fanta 0.33L',
      description: 'Portagally sowuk içgi',
      price: 8.0,
      imageUrl: 'https://images.unsplash.com/photo-1624517452488-04869289c4ca?w=500',
      category: 'Içgiler',
    ),
    Food(
      id: 'sug_ayran',
      name: 'Aýran 0.5L',
      description: 'Tebigy milli aýran',
      price: 6.0,
      imageUrl: 'https://images.unsplash.com/photo-1550583724-b2692b85b150?w=500',
      category: 'Içgiler',
    ),
    Food(
      id: 'sug_suw',
      name: 'Agyz suwy 0.5L',
      description: 'Gazsyz arassa agyz suwy',
      price: 4.0,
      imageUrl: 'https://images.unsplash.com/photo-1548839140-29a749e1bc4e?w=500',
      category: 'Içgiler',
    ),
    Food(
      id: 'sug_fries',
      name: 'Fri kartoşka',
      description: 'Gyzgyn we hysyrdak kartoşka fri',
      price: 15.0,
      imageUrl: 'https://images.unsplash.com/photo-1576107232684-1279f3908594?w=500',
      category: 'Garnirler',
    ),
  ];

  static final List<Food> _fallbackWaterFoods = [
    Food(
      id: 'water_damacana_exchange_19l',
      name: 'Arassa Agyz Suwy 19L (Damajana Değişimli)',
      description: 'Boş damajana çalşygy bilen arassa agyz suwy',
      price: 15.0,
      oldPrice: 20.0,
      isCampaign: true,
      imageUrl: 'assets/images/hd_clean_ill_su.png',
      category: '19L Damajana',
    ),
    Food(
      id: 'water_pump_electric',
      name: 'Elektrik USB Damajana Pompasy',
      description: 'Zarýadly awtomatik elektrik suw pompasy',
      price: 60.0,
      oldPrice: 75.0,
      isCampaign: true,
      imageUrl: 'assets/images/ill_su.png',
      category: 'Pompalar & Enjamlar',
    ),
    Food(
      id: 'water_bottle_5l',
      name: 'Tebigy Dag Suwy 5L (2\'li Bukja)',
      description: 'Çaý we nahar üçin minerally arassa suw',
      price: 22.0,
      imageUrl: 'assets/images/card_su.png',
      category: 'Kiçi Çüýşeler',
    ),
    Food(
      id: 'water_arcalyk_05l_pack',
      name: 'Arçalyk Suw 0.5L (24\'li Koli)',
      description: 'Gazsyz arassa agyz suwy amatly paket',
      price: 45.0,
      imageUrl: 'assets/images/clean_ill_su.png',
      category: 'Kiçi Çüýşeler',
    ),
    Food(
      id: 'water_arcalyk_15l_pack',
      name: 'Arçalyk Suw 1.5L (12\'li Koli)',
      description: 'Gündelik suw sarp edilişi üçin tebigy suw',
      price: 40.0,
      imageUrl: 'assets/images/card_su.png',
      category: 'Kiçi Çüýşeler',
    ),
    Food(
      id: 'water_bottle_10l',
      name: 'Arassa Agyz Suwy 10L Bidon',
      description: 'Amatly tutawaçly uly göwrümli suw gaby',
      price: 18.0,
      imageUrl: 'assets/images/hd_clean_ill_su.png',
      category: 'Uly Çüýşeler',
    ),
    Food(
      id: 'water_pump_manual',
      name: 'Mehaniki El Pompasy',
      description: 'Çydamly basyşly standart damajana el pompasy',
      price: 25.0,
      imageUrl: 'assets/images/dashboard_banner_su.png',
      category: 'Pompalar & Enjamlar',
    ),
  ];


  @override
  void initState() {
    super.initState();
    AnalyticsService.trackScreen("Sepetim", detail: "Sepetindeki ürünleri inceliyor");

    // Instant in-memory hydration so frame 1 renders cleanly without mid-transition flicker
    final cachedRes = ApiService.cachedRestaurants;
    if (cachedRes != null && cachedRes.isNotEmpty) {
      _allRestaurants = List<Restaurant>.from(cachedRes);
    }
    final cachedMenus = _cachedMenuFoods;
    if (cachedMenus != null && cachedMenus.isNotEmpty) {
      _firestoreMenuFoods = List<FoodWithRestaurant>.from(cachedMenus);
    }

    final bool hasWarmCache = _allRestaurants.isNotEmpty || _firestoreMenuFoods.isNotEmpty;
    if (hasWarmCache) {
      // Defer background refresh until after route transition completes cleanly
      Future.delayed(const Duration(milliseconds: 280), () {
        if (!mounted) return;
        _loadRestaurants();
        _listenToMenuFoods();
      });
    } else {
      _loadRestaurants();
      _listenToMenuFoods();
    }
  }

  @override
  void dispose() {
    _menuSub?.cancel();
    super.dispose();
  }

  void _listenToMenuFoods() {
    final now = DateTime.now();
    if (_cachedMenuFoods != null &&
        _cachedMenuFoods!.isNotEmpty &&
        _menuFoodsCacheTime != null &&
        now.difference(_menuFoodsCacheTime!) < const Duration(minutes: 3)) {
      return;
    }
    try {
      _menuSub = FirebaseFirestore.instance
          .collection('Menuler')
          .where('deleted', isEqualTo: false)
          .snapshots()
          .listen((snapshot) {
        final List<FoodWithRestaurant> foods = [];
        for (var doc in snapshot.docs) {
          final data = doc.data();
          final String shopId = (data['shop_id'] ?? data['shopId'] ?? '').toString();
          
          double parsedPrice = 0.0;
          if (data['price'] != null) {
            parsedPrice = double.tryParse(data['price'].toString()) ?? 0.0;
          } else if (data['Fiyat'] != null) {
            parsedPrice = double.tryParse(data['Fiyat'].toString()) ?? 0.0;
          }
          
          final String img = (data['image_url'] ?? data['imageUrl'] ?? data['Resim'] ?? '').toString();
          final String name = (data['name'] ?? data['İsim'] ?? '').toString();
          if (name.isEmpty) continue;
          
          final food = Food(
            id: doc.id,
            name: name,
            description: (data['description'] ?? data['Açıklama'] ?? '').toString(),
            price: parsedPrice,
            imageUrl: img,
            isCampaign: data['isCampaign'] == true || data['is_campaign'] == true,
            oldPrice: double.tryParse(data['oldPrice']?.toString() ?? data['old_price']?.toString() ?? ''),
            category: (data['category'] ?? data['kategori'] ?? 'Beýlekiler').toString(),
          );
          
          foods.add(FoodWithRestaurant(
            food: food,
            restaurantId: shopId,
            restaurantName: (data['restaurantName'] ?? data['shopName'] ?? '').toString(),
          ));
        }

        _cachedMenuFoods = foods;
        _menuFoodsCacheTime = DateTime.now();
        
        if (mounted) {
          setState(() {
            _firestoreMenuFoods = foods;
          });
        }
      }, onError: (e) {
        debugPrint('CartPage Menuler listener error: $e');
      });
    } catch (e) {
      debugPrint('CartPage listen error: $e');
    }
  }

  Future<void> _loadRestaurants() async {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    final targetShopId = cartProvider.restaurantId;
    final targetShopName = cartProvider.restaurantName;
    final apiService = ApiService();

    List<Restaurant> resList = List<Restaurant>.from(_allRestaurants);
    try {
      final restaurants = await apiService.fetchRestaurants();
      if (!mounted) return;
      if (restaurants.isNotEmpty) {
        resList = List<Restaurant>.from(restaurants);
      } else if (resList.isEmpty) {
        resList = List<Restaurant>.from(dummyRestaurants);
      }
    } catch (_) {
      if (resList.isEmpty) {
        resList = List<Restaurant>.from(dummyRestaurants);
      }
    }

    if (targetShopId != null || targetShopName != null) {
      try {
        final activeShop = await apiService.fetchShopOrRestaurant(
          targetShopId,
          name: targetShopName,
        );
        if (activeShop != null) {
          final idx = resList.indexWhere((r) => r.id == activeShop.id || r.docId == activeShop.docId);
          if (idx >= 0) {
            resList[idx] = activeShop;
          } else {
            resList.add(activeShop);
          }
        }
      } catch (e) {
        debugPrint('CartPage fetchShopOrRestaurant error: $e');
      }
    }

    if (mounted) {
      setState(() {
        _allRestaurants = resList;
      });
    }
  }

  Restaurant? _findMatchingRestaurant(String? targetIdRaw, String? targetNameRaw) {
    final String targetId = (targetIdRaw ?? '').trim();
    final String targetIdNoPlus = targetId.replaceAll('+', '');
    final String targetName = (targetNameRaw ?? '').toLowerCase().trim();

    if (targetId.isNotEmpty) {
      for (final r in _allRestaurants) {
        final String phoneNoPlus = (r.phone ?? '').replaceAll('+', '');
        if (r.id == targetId ||
            r.docId == targetId ||
            r.mugutId == targetId ||
            r.phone == targetId ||
            (targetIdNoPlus.isNotEmpty && phoneNoPlus == targetIdNoPlus)) {
          return r;
        }
      }
    }
    if (targetId.isEmpty && targetName.isNotEmpty) {
      for (final r in _allRestaurants) {
        if (r.name.toLowerCase().trim() == targetName) {
          return r;
        }
      }
    }
    return null;
  }

  List<FoodWithRestaurant> _getSameRestaurantSuggestions(String? currentResId, String? currentResName, List<dynamic> cartItems) {
    if (cartItems.isEmpty) return [];

    final inCartNames = cartItems.map((e) => e.food.name.toString().toLowerCase().trim()).toSet();
    final inCartIds = cartItems.map((e) => e.food.id.toString()).toSet();

    final safeResId = (currentResId ?? '').trim();
    final safeResName = (currentResName ?? '').trim();

    // 1. Is this a WATER store or water order?
    final bool isWater = (safeResName.isNotEmpty && (
          safeResName.toLowerCase().contains('suw') ||
          safeResName.toLowerCase().contains('su ') ||
          safeResName.toLowerCase().startsWith('su') ||
          safeResName.toLowerCase().contains('arassa') ||
          safeResName.toLowerCase().contains('çeşme') ||
          safeResName.toLowerCase().contains('cesme') ||
          safeResName.toLowerCase().contains('arçalyk') ||
          safeResName.toLowerCase().contains('arcalyk')
        )) ||
        (safeResId.isNotEmpty && (
          safeResId.toLowerCase().contains('water') ||
          safeResId.toLowerCase().contains('su_') ||
          safeResId.toLowerCase().contains('suw')
        )) ||
        cartItems.any((item) {
          final n = item.food.name.toString().toLowerCase();
          final c = item.food.category.toString().toLowerCase();
          final id = item.food.id.toString().toLowerCase();
          return id.startsWith('water_') || n.contains('suw') || n.contains('damajana') || c.contains('suw');
        });

    // 2. Is this a MARKET store?
    final bool isMarket = !isWater && (
        _allRestaurants.any((r) =>
            r.isMarket &&
            ((safeResId.isNotEmpty &&
                    (r.id == safeResId || r.docId == safeResId || r.mugutId == safeResId || r.phone == safeResId)) ||
                (safeResName.isNotEmpty && r.name.toLowerCase().trim() == safeResName.toLowerCase()))) ||
        (safeResName.isNotEmpty &&
            (safeResName.toLowerCase().contains('market') ||
                safeResName.toLowerCase().contains('azyk') ||
                safeResName.toLowerCase().contains('azik'))) ||
        (safeResId.isNotEmpty && (safeResId.contains('64527845') || safeResId.contains('64550001') || safeResId.contains('market')))
    );

    final List<FoodWithRestaurant> availableFoods = [];
    final Set<String> addedNames = {};

    // A) SUW MAĞAZASI DURUMU: KESİNLİKLE YEMEK/AYRAN KARIŞTIRMA!
    if (isWater) {
      // 1. Firestore Menuler'den varsa sadece bu su mağazasına ait ve su kategorisindeki ürünler
      if (_firestoreMenuFoods.isNotEmpty && safeResId.isNotEmpty) {
        for (var item in _firestoreMenuFoods) {
          final sId = item.restaurantId;
          final matchStore = sId == safeResId || sId.replaceAll('+', '') == safeResId.replaceAll('+', '');
          final isWaterItem = item.food.category.toLowerCase().contains('su') ||
              item.food.name.toLowerCase().contains('suw') ||
              item.food.name.toLowerCase().contains('damajana') ||
              item.food.name.toLowerCase().contains('pompa');

          if (matchStore && isWaterItem) {
            final nameLower = item.food.name.toLowerCase().trim();
            if (!inCartNames.contains(nameLower) && !inCartIds.contains(item.food.id) && !addedNames.contains(nameLower)) {
              addedNames.add(nameLower);
              availableFoods.add(FoodWithRestaurant(
                food: item.food,
                restaurantId: safeResId,
                restaurantName: safeResName.isNotEmpty ? safeResName : 'Suw Paýlaýjy',
              ));
            }
          }
        }
      }

      // 2. Eksik kalanları sadece ve sadece su ürünleri kataloğundan tamamla
      for (var fallback in _fallbackWaterFoods) {
        final nameLower = fallback.name.toLowerCase().trim();
        if (!inCartNames.contains(nameLower) && !inCartIds.contains(fallback.id) && !addedNames.contains(nameLower)) {
          addedNames.add(nameLower);
          availableFoods.add(FoodWithRestaurant(
            food: fallback,
            restaurantId: safeResId.isNotEmpty ? safeResId : 'water_store',
            restaurantName: safeResName.isNotEmpty ? safeResName : 'Ýaşlyk Arassa Suw',
          ));
        }
        if (availableFoods.length >= 6) break;
      }

      availableFoods.sort((a, b) => a.food.price.compareTo(b.food.price));
      return availableFoods;
    }

    // B) MARKET DURUMU: Sadece o markete ait ürünler veya taze market ürünleri
    if (isMarket) {
      final Set<String> marketIds = {
        if (safeResId.isNotEmpty) ...[safeResId, safeResId.replaceAll('+', '')],
        '+99364527845', '64527845', 'mugut_1590', '+99364550001', 'gelsin_market'
      };

      if (_firestoreMenuFoods.isNotEmpty) {
        for (var item in _firestoreMenuFoods) {
          final sId = item.restaurantId;
          final bool matches = marketIds.contains(sId) || marketIds.contains(sId.replaceAll('+', ''));
          if (matches) {
            final nameLower = item.food.name.toLowerCase().trim();
            if (!inCartNames.contains(nameLower) && !inCartIds.contains(item.food.id) && !addedNames.contains(nameLower)) {
              addedNames.add(nameLower);
              availableFoods.add(FoodWithRestaurant(
                food: item.food,
                restaurantId: safeResId.isNotEmpty ? safeResId : sId,
                restaurantName: safeResName.isNotEmpty ? safeResName : (item.restaurantName.isNotEmpty ? item.restaurantName : 'Gelsin Market'),
              ));
            }
          }
        }
      }

      if (availableFoods.length < 4) {
        for (var fallback in _fallbackMarketFoods) {
          final nameLower = fallback.name.toLowerCase().trim();
          if (!inCartNames.contains(nameLower) && !inCartIds.contains(fallback.id) && !addedNames.contains(nameLower)) {
            addedNames.add(nameLower);
            availableFoods.add(FoodWithRestaurant(
              food: fallback,
              restaurantId: safeResId.isNotEmpty ? safeResId : '+99364527845',
              restaurantName: safeResName.isNotEmpty ? safeResName : 'Gelsin Market',
            ));
          }
        }
      }

      availableFoods.sort((a, b) => a.food.price.compareTo(b.food.price));
      return availableFoods;
    }

    // C) RESTORAN DURUMU: KESİNLİKLE SADECE O RESTORANIN KENDİ MENÜSÜ!
    // 1. Önce aktif restoranın kendi menüsünden çek
    Restaurant? restaurant;
    if (safeResId.isNotEmpty) {
      try {
        restaurant = _allRestaurants.firstWhere((r) => r.id == safeResId || r.docId == safeResId);
      } catch (_) {}
    }
    if (restaurant == null && safeResName.isNotEmpty) {
      try {
        restaurant = _allRestaurants.firstWhere((r) => r.name.toLowerCase() == safeResName.toLowerCase());
      } catch (_) {}
    }

    if (restaurant != null && restaurant.menu.isNotEmpty) {
      for (var food in restaurant.menu) {
        final nameLower = food.name.toLowerCase().trim();
        if (!inCartNames.contains(nameLower) && !inCartIds.contains(food.id) && !addedNames.contains(nameLower)) {
          addedNames.add(nameLower);
          availableFoods.add(FoodWithRestaurant(
            food: food,
            restaurantId: restaurant.id,
            restaurantName: restaurant.name,
          ));
        }
      }
    }

    // 2. Firestore'daki o restorana ait menü ürünleri
    if (_firestoreMenuFoods.isNotEmpty && (safeResId.isNotEmpty || safeResName.isNotEmpty)) {
      for (var item in _firestoreMenuFoods) {
        final sId = item.restaurantId;
        final bool matches = (safeResId.isNotEmpty && (sId == safeResId || sId.replaceAll('+', '') == safeResId.replaceAll('+', ''))) ||
            (safeResName.isNotEmpty && item.restaurantName.toLowerCase() == safeResName.toLowerCase());

        if (matches) {
          final nameLower = item.food.name.toLowerCase().trim();
          if (!inCartNames.contains(nameLower) && !inCartIds.contains(item.food.id) && !addedNames.contains(nameLower)) {
            addedNames.add(nameLower);
            availableFoods.add(FoodWithRestaurant(
              food: item.food,
              restaurantId: safeResId.isNotEmpty ? safeResId : sId,
              restaurantName: safeResName.isNotEmpty ? safeResName : item.restaurantName,
            ));
          }
        }
      }
    }

    // 3. Eğer restoranın menüsü bomboşsa (0 ürünse), yalnızca o zaman restoran içi içecek/yan ürün fallback ekle
    if (availableFoods.isEmpty && restaurant != null) {
      for (var fallback in _fallbackRestaurantFoods) {
        final nameLower = fallback.name.toLowerCase().trim();
        if (!inCartNames.contains(nameLower) && !inCartIds.contains(fallback.id) && !addedNames.contains(nameLower)) {
          addedNames.add(nameLower);
          availableFoods.add(FoodWithRestaurant(
            food: fallback,
            restaurantId: restaurant.id,
            restaurantName: restaurant.name,
          ));
        }
      }
    }

    availableFoods.sort((a, b) => a.food.price.compareTo(b.food.price));
    return availableFoods;
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = context.watch<CartProvider>();
    final langProvider = context.watch<LanguageProvider>();
    final luckyProvider = context.watch<LuckyRewardProvider>();
    final authProvider = context.watch<app_auth.AuthProvider>();
    final double walletBalance = authProvider.walletBalance;
    final activeReward = luckyProvider.reward;
    final isRu = langProvider.selectedLang == 'RU';
    final cartItems = cartProvider.items;
    final sameResSuggestions = _getSameRestaurantSuggestions(cartProvider.restaurantId, cartProvider.restaurantName, cartItems);

    Restaurant? activeRes = _findMatchingRestaurant(cartProvider.restaurantId, cartProvider.restaurantName);

    // Eğer activeRes bulunamadıysa (örneğin market ise), varsayılan geçerli market nesnesi oluştur
    activeRes ??= Restaurant(
      id: cartProvider.restaurantId ?? '+99364527845',
      docId: cartProvider.restaurantId ?? '+99364527845',
      name: cartProvider.restaurantName ?? 'Gelsin Market',
      imageUrl: 'https://images.unsplash.com/photo-1542838132-92c53300491e?w=800',
      rating: '5.0',
      deliveryTime: '15-20 min',
      category: 'Market',
      minOrderAmount: cartProvider.minOrderAmount,
      deliveryFee: cartProvider.deliveryFee,
      isOpen: true,
      menu: [],
      businessType: 'market',
    );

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
        backgroundColor: const Color(0xFFF9F7FC),
        bottomNavigationBar: cartItems.isEmpty
            ? null
            : _buildOrderSummary(context, cartProvider, langProvider, activeReward, isRu),
        body: Column(
          children: [
            // 1. Üst Orijinal Gelsin Mor Başlık Alanı (Kararma olmadan temiz mor)
            Container(
              color: const Color(0xFF531ABF),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                  child: SizedBox(
                    height: 38,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Sol köşede Geri Dönüş Butonu
                        Positioned(
                          left: 0,
                          child: InkWell(
                            onTap: () {
                              if (Navigator.of(context).canPop()) {
                                Navigator.of(context).pop();
                              } else {
                                context.read<NavigationProvider>().setIndex(2);
                              }
                            },
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                        ),
                        // Ortalanmış Başlık: Sebedim / Sepetim / Корзина
                        Center(
                          child: Text(
                            langProvider.translate('nav_cart'),
                            style: GoogleFonts.nunito(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        // Sağ köşede Sepeti Boşalt Butonu (Beyaz İkon)
                        if (cartItems.isNotEmpty)
                          Positioned(
                            right: 0,
                            child: InkWell(
                              onTap: () => _showClearCartDialog(context, cartProvider, langProvider),
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Gövde Alanı - Düz Temiz Bağlantı
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Color(0xFFF9F7FC),
                ),
                child: cartItems.isEmpty
                    ? _buildEmptyCart(context, langProvider, activeReward, isRu)
                    : SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 8),


                            // Bagt Çarhy Mugt Pepsi Sowgady
                            if (activeReward != null && activeReward.type == 'pepsi')
                              _buildFreePepsiItemCard(activeReward, isRu),

                            // 1. Sepetteki Ürünler
                            ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              padding: EdgeInsets.zero,
                              itemCount: cartItems.length,
                              itemBuilder: (context, index) {
                                final item = cartItems[index];

                                return Dismissible(
                                  key: ValueKey('${item.food.id}_${item.note ?? ''}_$index'),
                                  direction: DismissDirection.endToStart,
                                  background: Container(
                                    alignment: Alignment.centerRight,
                                    padding: const EdgeInsets.only(right: 20),
                                    color: Colors.redAccent.withOpacity(0.1),
                                    child: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                  ),
                                  onDismissed: (direction) {
                                    cartProvider.removeFromCart(item);
                                  },
                                  child: _buildCartItemCard(cartProvider, item, langProvider),
                                );
                              },
                            ),

                            // 1.5. Restoran Kampanyası / Teklif Bilgi Kartı (Sepetin hemen altında)
                            if (activeRes.specialOfferActive && (activeRes.specialOfferText?.isNotEmpty ?? false))
                              _buildSpecialOfferBanner(activeRes, cartProvider.totalPrice, isRu),

                            // 1.6. Cüzdan & 100 TMT Mugt Gapjyk Gazanç Bilgisi
                            _buildWalletBanner(walletBalance, cartProvider.totalPrice, langProvider),

                            // 2. Yatay Kayan Önüm Sanawy (Ýanyna goşup bilersiňiz)
                            if (sameResSuggestions.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          langProvider.selectedLang == 'RU'
                                              ? "Добавьте к заказу"
                                              : "Ýanyna goşup bilersiňiz",
                                          style: GoogleFonts.nunito(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 16,
                                            color: const Color(0xFF130A2A),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          langProvider.selectedLang == 'RU'
                                              ? "Выгодные предложения из ${cartProvider.restaurantName ?? 'меню'}"
                                              : "${cartProvider.restaurantName ?? 'Gelsin'} menýusyndan amatly teklipler",
                                          style: GoogleFonts.nunito(
                                            fontSize: 11.5,
                                            color: Colors.grey.shade600,
                                            fontWeight: FontWeight.w600,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEDE9FE),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.flash_on_rounded, size: 14, color: Color(0xFF5D3EBC)),
                                          const SizedBox(width: 4),
                                          Text(
                                            langProvider.selectedLang == 'RU' ? "Быстро" : "Tiz goş",
                                            style: GoogleFonts.nunito(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: const Color(0xFF5D3EBC),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                height: 222,
                                child: ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  physics: const BouncingScrollPhysics(),
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  itemCount: sameResSuggestions.length,
                                  itemBuilder: (context, index) {
                                    final item = sameResSuggestions[index];
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 10.0),
                                      child: CompactFoodCard(
                                        food: item.food,
                                        restaurantId: cartProvider.restaurantId,
                                        restaurantName: cartProvider.restaurantName,
                                        minOrderAmount: activeRes?.minOrderAmount ?? cartProvider.minOrderAmount,
                                        deliveryFee: activeRes?.deliveryFee ?? cartProvider.deliveryFee,
                                        restaurantIsOpen: activeRes?.isOpen ?? true,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],

                            const SizedBox(height: 120),
                          ],
                        ),
                      ),
        ),
      ),
    ],
  ),
),
);
  }

  void _showClearCartDialog(BuildContext context, CartProvider cart, LanguageProvider lang) {
    showDialog(
      context: context,
      barrierColor: Colors.transparent, // Arka planda ve gelsin yüzünde kararma oluşmasın
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
          decoration: BoxDecoration(
            color: Colors.white, // Düz beyaz
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Çöp Kutusu İkonu (Açık mor yuvarlak içinde)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: const BoxDecoration(
                  color: Color(0xFFEDE9FE),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.delete_sweep_rounded,
                  color: Color(0xFF5D3EBC),
                  size: 34,
                ),
              ),
              const SizedBox(height: 16),

              // Siyah ve bir tık büyük Başlık
              Text(
                lang.translate('clear_cart'),
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFF0F172A), // Siyah
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 10),

              // Siyah / koyu ve bir tık büyük Açıklama Metni
              Text(
                lang.translate('clear_cart_confirm'),
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF334155), // Koyu siyahımsı
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 24),

              // Butonlar (Bes et: Beyaz, Poz: Mor)
              Row(
                children: [
                  // Bes et (Beyaz Buton)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                      child: Text(
                        lang.translate('cancel'),
                        style: GoogleFonts.nunito(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF475569),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Poz (Gelsin Moru Buton)
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        cart.clearCart();
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF5D3EBC), // Mor
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(
                        lang.translate('clear'),
                        style: GoogleFonts.nunito(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCartItemCard(CartProvider cartProvider, dynamic item, LanguageProvider langProvider) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: (item.food.imageUrl != null && item.food.imageUrl.isNotEmpty)
                ? (kIsWeb && item.food.imageUrl.startsWith('http'))
                    ? Image.network(
                        item.food.imageUrl,
                        width: 78,
                        height: 78,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return Container(
                            width: 78,
                            height: 78,
                            color: Colors.white,
                            child: const Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2B0F6B)),
                              ),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) => Container(
                          width: 78,
                          height: 78,
                          color: const Color(0xFFF8FAFC),
                          child: const Icon(Icons.lunch_dining_rounded, color: Color(0xFFCBD5E1), size: 30),
                        ),
                      )
                    : CachedNetworkImage(
                        imageUrl: item.food.imageUrl,
                        width: 78,
                        height: 78,
                        fit: BoxFit.cover,
                        memCacheWidth: 160,
                        memCacheHeight: 160,
                        placeholder: (context, url) => Container(
                          width: 78,
                          height: 78,
                          color: Colors.white,
                          child: const Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2B0F6B)),
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          width: 78,
                          height: 78,
                          color: const Color(0xFFF8FAFC),
                          child: const Icon(Icons.lunch_dining_rounded, color: Color(0xFFCBD5E1), size: 30),
                        ),
                      )
                : Container(
                    width: 78,
                    height: 78,
                    color: const Color(0xFFF8FAFC),
                    child: const Icon(Icons.lunch_dining_rounded, color: Color(0xFFCBD5E1), size: 30),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.food.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF130A2A)),
                ),
                if (item.food.description != null && item.food.description.toString().trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.food.description.toString().trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 11.5,
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w400,
                      height: 1.2,
                    ),
                  ),
                ],
                if (item.note != null && item.note!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      "${langProvider.get('order_note')}: ${item.note}",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.orange,
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      "${item.food.price.toStringAsFixed(2)} TMT",
                      style: const TextStyle(
                        color: Color(0xFF5D3EBC),
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF6F4FA),
                        border: Border.all(color: const Color(0xFFE8DEF8)),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildQuantityBtn(
                            icon: Icons.remove,
                            color: const Color(0xFF5D3EBC),
                            onPressed: () => cartProvider.removeFromCart(item),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              "${item.quantity}",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: Color(0xFF130A2A),
                              ),
                            ),
                          ),
                          _buildQuantityBtn(
                            icon: Icons.add,
                            color: const Color(0xFF5D3EBC),
                            onPressed: () => cartProvider.addToCart(
                              item.food,
                              note: item.note,
                              restaurantId: cartProvider.restaurantId,
                              restaurantName: cartProvider.restaurantName,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuantityBtn({required IconData icon, required Color color, required VoidCallback onPressed}) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(4.0),
        child: Icon(icon, size: 20, color: color),
      ),
    );
  }

  Widget _buildEmptyCart(BuildContext context, LanguageProvider lang, [LuckyReward? reward, bool isRu = false]) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicHeight(
              child: Column(
                children: [
                  const Spacer(),
                  // 1. Ak Sebet Karty (3D Maskot we Tekstler)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(32),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        )
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AnimatedCartMascot(size: 190),
                        const SizedBox(height: 18),
                        Text(
                          lang.translate('empty_cart_msg'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontFamily: 'Nunito', fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF5D3EBC)),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          lang.translate('empty_cart_desc'),
                          textAlign: TextAlign.center,
                          style: TextStyle(fontFamily: 'Nunito', color: Colors.grey.shade600, fontSize: 14, height: 1.45, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  // 2. Aşak getirilen "Sargyt etmäge başla" düwmesi
                  Builder(
                    builder: (context) {
                      final bool isInsideTab = !Navigator.of(context).canPop();
                      final mq = MediaQuery.of(context);
                      final double systemBottom = [
                        mq.padding.bottom,
                        mq.viewPadding.bottom,
                      ].reduce(math.max);
                      final double bottomPad = isInsideTab
                          ? 22.0
                          : (systemBottom > 0 ? (systemBottom + 26.0) : 48.0);

                      return Padding(
                        padding: EdgeInsets.fromLTRB(20, 8, 20, bottomPad),
                        child: SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: () {
                              final nav = context.read<NavigationProvider>();
                              final rootNav = Navigator.of(context, rootNavigator: true);
                              if (rootNav.canPop()) {
                                rootNav.popUntil((route) => route.isFirst);
                              }
                              nav.triggerHomeReset();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFFD500),
                              foregroundColor: const Color(0xFF5D3EBC),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              elevation: 0,
                            ),
                            child: Text(
                              lang.translate('empty_cart_action'),
                              style: const TextStyle(fontFamily: 'Nunito', fontSize: 16, fontWeight: FontWeight.w900),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }


  Widget _buildFreePepsiItemCard(LuckyReward reward, bool isRu) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.4), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF10B981).withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              color: const Color(0xFFE52535).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE52535).withValues(alpha: 0.2)),
            ),
            child: const Center(
              child: Icon(Icons.local_drink_rounded, color: Color(0xFFE52535), size: 36),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFD500),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isRu ? "АКЦИЯ 1 TMT" : "1 TMT KOLA SOWGAT",
                        style: GoogleFonts.nunito(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF240B56),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        "0.5L Pepsi",
                        style: GoogleFonts.nunito(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: const Color(0xFF130A2A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  isRu ? "Колесо удачи (30 мин)" : "Bagt Çarhy Sowgady (30 min)",
                  style: GoogleFonts.nunito(
                    fontSize: 11.5,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Text(
                          "1.00 TMT",
                          style: GoogleFonts.nunito(
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                            color: const Color(0xFF10B981),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          "12.00 TMT",
                          style: GoogleFonts.nunito(
                            fontWeight: FontWeight.w600,
                            fontSize: 11.5,
                            color: Colors.grey.shade400,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.lock_rounded, size: 12, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text(
                            "1 ${isRu ? 'шт' : 'sany'}",
                            style: GoogleFonts.nunito(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecialOfferBanner(Restaurant activeRes, double subtotal, bool isRu) {
    final double targetAmount = activeRes.specialOfferMinAmount ?? 300.0;
    final bool isAchieved = subtotal >= targetAmount;
    final double remaining = (targetAmount - subtotal).clamp(0.0, double.infinity);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isAchieved ? const Color(0xFFF0FDF4) : const Color(0xFFFAF5FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isAchieved ? const Color(0xFF86EFAC) : const Color(0xFFD8B4FE),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isAchieved ? Icons.celebration_rounded : Icons.card_giftcard_rounded,
            color: isAchieved ? const Color(0xFF16A34A) : const Color(0xFF9333EA),
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isAchieved
                  ? (isRu
                      ? "🎉 Поздравляем! Акция применена: ${activeRes.specialOfferText}"
                      : "🎉 Gutlaýarys! Ýörite teklip gazanyldy: ${activeRes.specialOfferText}")
                  : (isRu
                      ? "🎁 ${activeRes.specialOfferText} (Еще ${remaining.toStringAsFixed(1)} TMT до бонуса!)"
                      : "🎁 ${activeRes.specialOfferText} (Ýene ${remaining.toStringAsFixed(1)} TMT goşsaňyz gazanýarsyňyz!)"),
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isAchieved ? const Color(0xFF15803D) : const Color(0xFF7E22CE),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWalletBanner(double walletBalance, double cartTotal, LanguageProvider lang) {
    final bool isRu = lang.selectedLang == 'RU';
    final bool isTr = lang.selectedLang == 'TR';
    final bool reachesHundred = cartTotal >= 100.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (walletBalance > 0)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE5E7EB)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 6,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF3F4F6),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.stars_rounded, color: Color(0xFF5D3EBC), size: 16),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isRu
                        ? "У вас есть ${walletBalance.toStringAsFixed(2)} TMT в Mugt Gapjyk! Примените их при оформлении."
                        : (isTr
                            ? "Mugt Gapjyk'ta ${walletBalance.toStringAsFixed(2)} TMT bakiyeniz var! Siparişte indirim olarak kullanın."
                            : "Sizde ${walletBalance.toStringAsFixed(2)} TMT Mugt Gapjyk balansy bar! Sargytda ulanyp arzanladyş alyň."),
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF130A2A),
                    ),
                  ),
                ),
              ],
            ),
          ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: reachesHundred ? const Color(0xFFFEF3C7) : const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: reachesHundred ? const Color(0xFFFDE68A) : const Color(0xFFBBF7D0),
            ),
          ),
          child: Row(
            children: [
              Icon(
                reachesHundred ? Icons.stars_rounded : Icons.savings_outlined,
                color: reachesHundred ? const Color(0xFFD97706) : const Color(0xFF16A34A),
                size: 17,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  reachesHundred
                      ? (isRu
                          ? "🎉 Заказ от 100 TMT! Вам будет начислено +2.00 TMT в Mugt Gapjyk!"
                          : (lang.selectedLang == 'TR'
                              ? "🎉 100 TMT ve üzeri sipariş! Mugt Gapjyk'a +2.00 TMT hediye bakiye eklenecek!"
                              : "🎉 100 TMT we ýokary sargyt! Mugt Gapjyk-a +2.00 TMT sowgat balans goşular!"))
                      : (isRu
                          ? "💡 Добавьте еще ${(100.0 - cartTotal).toStringAsFixed(2)} TMT и получите +2.00 TMT в Mugt Gapjyk!"
                          : (lang.selectedLang == 'TR'
                              ? "💡 ${(100.0 - cartTotal).toStringAsFixed(2)} TMT daha ekleyin, Mugt Gapjyk'a +2 TMT kazanın!"
                              : "💡 Ýene ${(100.0 - cartTotal).toStringAsFixed(2)} TMT goşuň, Mugt Gapjyk-a +2.00 TMT gazanyň!")),
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: reachesHundred ? FontWeight.w800 : FontWeight.w600,
                    color: reachesHundred ? const Color(0xFF92400E) : const Color(0xFF15803D),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOrderSummary(
    BuildContext context,
    CartProvider cart,
    LanguageProvider lang, [
    LuckyReward? luckyReward,
    bool isRu = false,
  ]) {
    final double subtotal = cart.totalPrice;

    Restaurant? activeRes = _findMatchingRestaurant(cart.restaurantId, cart.restaurantName);

    final addressProvider = Provider.of<AddressProvider>(context, listen: false);
    final defAddr = addressProvider.defaultAddress;

    double minOrderAmount = cart.minOrderAmount;
    if (activeRes != null) {
      final regProv = Provider.of<RegionProvider>(context, listen: false);
      final zone = activeRes.getActiveZone(
        defAddr?.latitude,
        defAddr?.longitude,
        userRegion: defAddr?.city ?? regProv.selectedGuestRegion,
        userDistrict: defAddr?.district ?? regProv.selectedGuestDistrict,
      ) ?? (activeRes.deliveryZones.isNotEmpty ? activeRes.deliveryZones.first : null);

      if (zone != null && zone.minOrder > 0) {
        minOrderAmount = zone.minOrder;
      } else if (activeRes.minOrderAmount > 0) {
        minOrderAmount = activeRes.minOrderAmount;
      } else {
        minOrderAmount = 0.0;
      }

      final double effectiveFee = (zone != null && zone.fee > 0)
          ? zone.fee
          : activeRes.deliveryFee;

      if (cart.minOrderAmount != minOrderAmount || cart.deliveryFee != effectiveFee) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          cart.setMinOrderAmount(minOrderAmount);
          cart.setDeliveryFee(effectiveFee);
        });
      }
    }
    double offerDiscount = 0.0;
    if (activeRes != null) {
      offerDiscount = activeRes.calculateOfferDiscount(subtotal);
    }

    final double pepsiAddon = (luckyReward != null && luckyReward.type == 'pepsi') ? 1.0 : 0.0;
    final double luckyDiscount = luckyReward != null ? luckyReward.calculateDiscount(subtotal) : 0.0;
    final double totalDiscount = luckyDiscount + offerDiscount;
    final double finalPayable = (subtotal + pepsiAddon - totalDiscount).clamp(0.0, double.infinity);
    final bool isBelowMinOrder = minOrderAmount > 0 && finalPayable < minOrderAmount;
    final double minRemaining = (minOrderAmount - finalPayable).clamp(0.0, double.infinity);
    final String buttonText = isRu
        ? "Оформить заказ"
        : (lang.selectedLang == 'TR' ? "Sipariş Ver" : "Sargyt et");

    final regProvForDeliver = Provider.of<RegionProvider>(context, listen: false);
    final String? effectiveUserCity = (defAddr != null && defAddr.city.trim().isNotEmpty)
        ? defAddr.city
        : regProvForDeliver.selectedGuestRegion;
    final String? effectiveUserDist = (defAddr != null && defAddr.district.trim().isNotEmpty)
        ? defAddr.district
        : regProvForDeliver.selectedGuestDistrict;

    final bool isClosed = activeRes != null && !activeRes.isOpen;
    final bool canDeliver = activeRes == null || defAddr == null || activeRes.canDeliverTo(
      userLat: defAddr.latitude,
      userLng: defAddr.longitude,
      userRegion: effectiveUserCity,
      userDistrict: effectiveUserDist,
      userAddress: defAddr.fullAddress,
    );
    final bool canProceed = !isBelowMinOrder && !isClosed && canDeliver;
    final String displayButtonText = isClosed
        ? (isRu ? "Магазин закрыт" : (lang.selectedLang == 'TR' ? "Market Kapalı" : "Market ýapyk"))
        : (!canDeliver
            ? (isRu ? "Вне зоны доставки" : "Eltip berme zolagyndan daşarda")
            : buttonText);

    final bool isInsideTab = !Navigator.of(context).canPop();
    final mq = MediaQuery.of(context);
    // On Android / iOS, the physical navigation bar height is in viewPadding.bottom or padding.bottom
    final double systemBottom = [
      mq.padding.bottom,
      mq.viewPadding.bottom,
    ].reduce(math.max);

    // If inside tab, MainScreen's bottom bar is underneath, so use clean base padding (12dp).
    // If full screen (pushed), we must sit well above the Android 3-button bar / gesture bar / iOS home bar.
    // If systemBottom is reported (e.g. ~48dp on Android 3-button, 24dp on gesture, 34dp on iOS), add 16dp above it.
    // If systemBottom is 0 on an Android ROM where insets aren't propagated, guarantee at least 36dp.
    final double bottomPad = isInsideTab
        ? 14.0
        : (systemBottom > 0 ? (systemBottom + 26.0) : 48.0);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          top: BorderSide(color: Color(0xFFE5E7EB), width: 1.0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(18, 10, 18, bottomPad),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (pepsiAddon > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.local_drink_rounded, color: Color(0xFFE52535), size: 16),
                        const SizedBox(width: 6),
                        Text(
                          isRu ? "0.5L Pepsi (Акция)" : "0.5L Pepsi (1 TMT Kola)",
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFE52535),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      "+1.00 TMT",
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFFE52535),
                      ),
                    ),
                  ],
                ),
              ),
            if (totalDiscount > 0 || (luckyReward != null && luckyReward.type == 'free_delivery'))
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.card_giftcard_rounded, color: Color(0xFF10B981), size: 16),
                        const SizedBox(width: 6),
                        Text(
                          isRu
                              ? (luckyReward?.isPercentage == true
                                  ? "Скидка (${luckyReward?.percentageValue}%)"
                                  : "Скидка")
                              : (luckyReward?.isPercentage == true
                                  ? "Arzanladyş (${luckyReward?.percentageValue}%)"
                                  : (offerDiscount > 0 ? "Ýörite aksiýa arzanladyşy" : "Arzanladyş")),
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF10B981),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      "-${totalDiscount.toStringAsFixed(2)} TMT",
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF10B981),
                      ),
                    ),
                  ],
                ),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  lang.translate('total_price'),
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF130A2A),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    if (totalDiscount > 0) ...[
                      Text(
                        "${subtotal.toStringAsFixed(2)} TMT",
                        style: GoogleFonts.inter(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF9CA3AF),
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      "${finalPayable.toStringAsFixed(2)} TMT",
                      style: GoogleFonts.inter(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF5D3EBC),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (isClosed) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFECACA), width: 1.2),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.lock_clock_rounded, color: Color(0xFFDC2626), size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isRu
                            ? 'Этот магазин/ресторан сейчас закрыт. Заказы не принимаются.'
                            : 'Bu market/restoran häzir ýapyk. Sargyt kabul edilmeýär.',
                        style: GoogleFonts.nunito(
                          color: const Color(0xFFB91C1C),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (!canDeliver) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFECACA), width: 1.2),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.location_off_rounded, color: Color(0xFFDC2626), size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        (activeRes.isMarket)
                            ? (isRu
                                ? 'Магазин не доставляет по вашему адресу.'
                                : 'Bu marketiň saýlanan salga eltip berme hyzmaty ýok.')
                            : (isRu
                                ? 'Ресторан не доставляет по вашему адресу.'
                                : 'Bu restoranyň saýlanan salga eltip berme hyzmaty ýok.'),
                        style: GoogleFonts.nunito(
                          color: const Color(0xFFB91C1C),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (isBelowMinOrder) ...[
              const SizedBox(height: 6),
              InkWell(
                onTap: () => showMinOrderInfoDialog(
                  context: context,
                  minOrderAmount: minOrderAmount,
                  subtotal: finalPayable,
                  originalSubtotal: subtotal,
                  remainingAmount: minRemaining,
                  totalSaved: totalDiscount,
                  lang: lang,
                  onAddItems: () => context.read<NavigationProvider>().switchToHomeNormal(),
                ),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded, color: Color(0xFFD97706), size: 16),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          lang.get('min_order_warning')
                              .replaceAll('{min}', minOrderAmount.toStringAsFixed(0))
                              .replaceAll('{rem}', minRemaining.toStringAsFixed(2)),
                          style: GoogleFonts.inter(color: const Color(0xFF92400E), fontSize: 11.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: canProceed
                    ? () async {
                        final auth = Provider.of<app_auth.AuthProvider>(context, listen: false);
                        if (!auth.isLoggedIn) {
                          final loggedIn = await Navigator.of(context, rootNavigator: true).push<bool>(
                            MaterialPageRoute(
                              builder: (context) => const RegisterPage(isFromCheckout: true),
                            ),
                          );
                          if (loggedIn != true || !context.mounted) {
                            return;
                          }
                        }
                        if (context.mounted) {
                          Navigator.of(context, rootNavigator: true).push(
                            MaterialPageRoute(builder: (context) => const CheckoutPage()),
                          );
                        }
                      }
                    : (isBelowMinOrder && !isClosed && canDeliver
                        ? () => showMinOrderInfoDialog(
                              context: context,
                              minOrderAmount: minOrderAmount,
                              subtotal: finalPayable,
                              originalSubtotal: subtotal,
                              remainingAmount: minRemaining,
                              totalSaved: totalDiscount,
                              lang: lang,
                              onAddItems: () => context.read<NavigationProvider>().switchToHomeNormal(),
                            )
                        : null),
                style: ElevatedButton.styleFrom(
                  backgroundColor: (canProceed || (isBelowMinOrder && !isClosed && canDeliver))
                      ? const Color(0xFFFFD500)
                      : Colors.grey.shade300,
                  disabledBackgroundColor: Colors.grey.shade300,
                  foregroundColor: const Color(0xFF130A2A),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          displayButtonText,
                          maxLines: 1,
                          softWrap: false,
                          style: GoogleFonts.nunito(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: (canProceed || (isBelowMinOrder && !isClosed && canDeliver))
                                ? const Color(0xFF130A2A)
                                : Colors.grey.shade600,
                          ),
                        ),
                      ),
                    ),
                    if (canProceed || (isBelowMinOrder && !isClosed && canDeliver)) ...[
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 20,
                        color: Color(0xFF130A2A),
                      ),
                    ],
                  ],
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

