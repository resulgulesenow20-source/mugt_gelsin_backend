import 'dart:async';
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
import 'package:mugut_gelsin/providers/auth_provider.dart' as app_auth;
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/pages/cart/widgets/animated_cart_mascot.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/services/api_service.dart';
import 'package:mugut_gelsin/utils/dummy_data.dart';
import 'package:mugut_gelsin/presentation/common/cards/compact_food_card.dart';
import 'package:mugut_gelsin/services/analytics_service.dart';


class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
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

  @override
  void initState() {
    super.initState();
    AnalyticsService.trackScreen("Sepetim", detail: "Sepetindeki ürünleri inceliyor");
    _loadRestaurants();
    _listenToMenuFoods();
  }

  @override
  void dispose() {
    _menuSub?.cancel();
    super.dispose();
  }

  void _listenToMenuFoods() {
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
    try {
      final apiService = ApiService();
      final restaurants = await apiService.fetchRestaurants();
      final resList = restaurants.isNotEmpty ? restaurants : dummyRestaurants;

      if (mounted) {
        setState(() {
          _allRestaurants = resList;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _allRestaurants = dummyRestaurants;
        });
      }
    }
  }

  List<FoodWithRestaurant> _getSameRestaurantSuggestions(String? currentResId, String? currentResName, List<dynamic> cartItems) {
    final inCartNames = cartItems.map((e) => e.food.name.toString().toLowerCase().trim()).toSet();
    final inCartIds = cartItems.map((e) => e.food.id.toString()).toSet();

    final Set<String> targetStoreIds = {};
    if (currentResId != null && currentResId.isNotEmpty) {
      targetStoreIds.add(currentResId);
      targetStoreIds.add(currentResId.replaceAll('+', ''));
    }

    final isMarket = (currentResName != null && currentResName.toLowerCase().contains('market')) ||
        (currentResId != null && (currentResId.contains('64527845') || currentResId.contains('64550001') || currentResId.contains('market')));
    if (isMarket) {
      targetStoreIds.addAll(['+99364527845', '64527845', 'mugut_1590', '+99364550001', 'gelsin_market']);
    }

    final List<FoodWithRestaurant> availableFoods = [];
    final Set<String> addedNames = {};

    // 1. O dükkana / markete ait Firestore'dan gelen gerçek ürünler
    if (_firestoreMenuFoods.isNotEmpty) {
      for (var item in _firestoreMenuFoods) {
        final sId = item.restaurantId;
        final bool matchesStore = targetStoreIds.isEmpty ||
            targetStoreIds.contains(sId) ||
            targetStoreIds.contains(sId.replaceAll('+', ''));

        if (matchesStore) {
          final nameLower = item.food.name.toLowerCase().trim();
          if (!inCartNames.contains(nameLower) && !inCartIds.contains(item.food.id) && !addedNames.contains(nameLower)) {
            addedNames.add(nameLower);
            availableFoods.add(FoodWithRestaurant(
              food: item.food,
              restaurantId: currentResId ?? sId,
              restaurantName: currentResName ?? (item.restaurantName.isNotEmpty ? item.restaurantName : 'Gelsin Market'),
            ));
          }
        }
      }
    }

    // 2. Restoran menüsünden gelen ürünler
    Restaurant? restaurant;
    if (currentResId != null && currentResId.isNotEmpty) {
      try {
        restaurant = _allRestaurants.firstWhere((r) => r.id == currentResId || r.docId == currentResId);
      } catch (_) {}
    }
    if (restaurant == null && currentResName != null && currentResName.isNotEmpty) {
      try {
        restaurant = _allRestaurants.firstWhere((r) => r.name.toLowerCase() == currentResName.toLowerCase());
      } catch (_) {}
    }

    if (restaurant != null && restaurant.menu.isNotEmpty) {
      for (var food in restaurant.menu) {
        final nameLower = food.name.toLowerCase().trim();
        if (!inCartNames.contains(nameLower) && !inCartIds.contains(food.id) && !addedNames.contains(nameLower)) {
          addedNames.add(nameLower);
          availableFoods.add(FoodWithRestaurant(
            food: food,
            restaurantId: currentResId ?? restaurant.id,
            restaurantName: currentResName ?? restaurant.name,
          ));
        }
      }
    }

    // 3. Eğer 4'ten az ürün varsa fallback ürünlerle zenginleştir
    if (availableFoods.length < 4) {
      final fallbackList = isMarket ? _fallbackMarketFoods : _fallbackRestaurantFoods;
      for (var fallback in fallbackList) {
        final nameLower = fallback.name.toLowerCase().trim();
        if (!inCartNames.contains(nameLower) && !inCartIds.contains(fallback.id) && !addedNames.contains(nameLower)) {
          addedNames.add(nameLower);
          availableFoods.add(FoodWithRestaurant(
            food: fallback,
            restaurantId: currentResId ?? (isMarket ? '+99364527845' : 'restaurant'),
            restaurantName: currentResName ?? (isMarket ? 'Gelsin Market' : 'Restoran'),
          ));
        }
      }
    }

    // Ucuzdan pahalıya doğru sırala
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

    Restaurant? activeRes;
    try {
      activeRes = _allRestaurants.firstWhere(
        (r) => r.id == cartProvider.restaurantId || r.docId == cartProvider.restaurantId,
      );
    } catch (_) {}
    if (activeRes == null && cartProvider.restaurantName != null) {
      try {
        activeRes = _allRestaurants.firstWhere(
          (r) => r.name.toLowerCase() == cartProvider.restaurantName!.toLowerCase(),
        );
      } catch (_) {}
    }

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

    return Scaffold(
      backgroundColor: const Color(0xFF531ABF),
      bottomNavigationBar: cartItems.isEmpty
          ? null
          : _buildOrderSummary(context, cartProvider, langProvider, activeReward, isRu),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        child: Column(
          children: [
            // 1. Üst Buzlu Hissi Veren Orijinal Gelsin Mor Başlık Alanı
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF531ABF),
                    Color(0xFF3B1488),
                    Color(0xFF240954),
                  ],
                  stops: [0.0, 0.55, 1.0],
                ),
              ),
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
                        // Ortalanmış Sarı gelsin Logosu
                        Center(
                          child: Text(
                            "gelsin",
                            style: GoogleFonts.nunito(
                              color: const Color(0xFFFFD500),
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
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
                            const SizedBox(height: 10),
                            Center(
                              child: Text(
                                langProvider.translate('nav_cart'),
                                style: const TextStyle(
                                  fontFamily: 'Nunito',
                                  color: Color(0xFF130A2A),
                                  fontWeight: FontWeight.w900,
                                  fontSize: 20,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),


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
                                  key: Key(item.food.name),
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

                            // 1.6. Cüzdan Kupon Puanı Bilgisi
                            if (walletBalance > 0)
                              _buildWalletBanner(walletBalance, langProvider),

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

                            const SizedBox(height: 24),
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
                          color: Colors.white,
                          child: const Icon(Icons.restaurant_menu, color: Color(0xFFCBD5E1), size: 28),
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
                          color: Colors.white,
                          child: const Icon(Icons.restaurant_menu, color: Color(0xFFCBD5E1), size: 28),
                        ),
                      )
                : Container(
                    width: 78,
                    height: 78,
                    color: const Color(0xFFF3F2F8),
                    child: const Icon(Icons.restaurant_menu, color: Color(0xFF2B0F6B), size: 28),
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
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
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
                        const AnimatedCartMascot(size: 240),
                        const SizedBox(height: 28),
                        Text(
                          lang.translate('empty_cart_msg'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontFamily: 'Nunito', fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF5D3EBC)),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          lang.translate('empty_cart_desc'),
                          textAlign: TextAlign.center,
                          style: TextStyle(fontFamily: 'Nunito', color: Colors.grey.shade600, fontSize: 14, height: 1.5, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  // 2. Aşak getirilen "Sargyt etmäge başla" düwmesi
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                      child: SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: () {
                            if (Navigator.of(context).canPop()) {
                              Navigator.of(context).popUntil((route) => route.isFirst);
                            }
                            context.read<NavigationProvider>().switchToHomeWithAllProducts();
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
                    ),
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
                        isRu ? "ПОДАРОК" : "MUGT SOWGAT",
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
                          "0.00 TMT",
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

  Widget _buildWalletBanner(double walletBalance, LanguageProvider lang) {
    return Container(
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
              lang.selectedLang == 'RU'
                  ? "У вас есть ${walletBalance.toStringAsFixed(2)} TMT баллов! Примените их при оформлении."
                  : "Sizde ${walletBalance.toStringAsFixed(2)} TMT kupon puany bar! Sargytda ulanyp arzanladyş alyň.",
              style: GoogleFonts.inter(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF130A2A),
              ),
            ),
          ),
        ],
      ),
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
    final double minOrderAmount = cart.minOrderAmount;
    final bool isBelowMinOrder = subtotal < minOrderAmount;

    Restaurant? activeRes;
    try {
      activeRes = _allRestaurants.firstWhere(
        (r) => r.id == cart.restaurantId || r.docId == cart.restaurantId,
      );
    } catch (_) {}
    if (activeRes == null && cart.restaurantName != null) {
      try {
        activeRes = _allRestaurants.firstWhere(
          (r) => r.name.toLowerCase() == cart.restaurantName!.toLowerCase(),
        );
      } catch (_) {}
    }

    double offerDiscount = 0.0;
    if (activeRes != null) {
      offerDiscount = activeRes.calculateOfferDiscount(subtotal);
    }

    final double luckyDiscount = luckyReward?.discountAmount ?? 0.0;
    final double totalDiscount = luckyDiscount + offerDiscount;
    final double finalPayable = (subtotal - totalDiscount).clamp(0.0, double.infinity);
    final String buttonText = isRu
        ? "Оформить заказ"
        : (lang.selectedLang == 'TR' ? "Sipariş Ver" : "Sargyt et");

    final bool isClosed = activeRes != null && !activeRes.isOpen;
    final bool canProceed = !isBelowMinOrder && !isClosed;
    final String displayButtonText = isClosed
        ? (isRu ? "Магазин закрыт" : (lang.selectedLang == 'TR' ? "Market Kapalı" : "Market ýapyk"))
        : buttonText;

    final double safeBottom = MediaQuery.of(context).padding.bottom;
    final double bottomPad = safeBottom > 0 ? (safeBottom * 0.8).clamp(14.0, 28.0) : 14.0;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          top: BorderSide(color: Color(0xFFE5E7EB), width: 1.0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(18, 10, 18, bottomPad),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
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
                          isRu ? "Скидка" : (offerDiscount > 0 ? "Ýörite aksiýa arzanladyşy" : "Arzanladyş"),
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
            if (isBelowMinOrder) ...[
              const SizedBox(height: 6),
              Container(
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
                            .replaceAll('{rem}', (minOrderAmount - subtotal).toStringAsFixed(2)),
                        style: GoogleFonts.inter(color: const Color(0xFF92400E), fontSize: 11.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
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
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFD500),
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
                    Text(
                      displayButtonText,
                      style: GoogleFonts.nunito(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: canProceed ? const Color(0xFF130A2A) : Colors.grey.shade600,
                      ),
                    ),
                    if (canProceed) ...[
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

