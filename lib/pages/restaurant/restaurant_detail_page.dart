import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/presentation/common/cards/food_card.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/pages/home/widgets/review_section.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/cart_provider.dart';
import 'package:mugut_gelsin/pages/cart/cart_page.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/services/api_service.dart';
import 'package:mugut_gelsin/providers/address_provider.dart';
import 'package:mugut_gelsin/utils/distance_calculator.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart';
import 'package:mugut_gelsin/providers/region_provider.dart';

class MenuCategoryDef {
  final String key;
  final String emoji;
  final IconData icon;
  final String titleTm;
  final String titleRu;
  final String titleTr;

  const MenuCategoryDef({
    required this.key,
    required this.emoji,
    required this.icon,
    required this.titleTm,
    required this.titleRu,
    required this.titleTr,
  });

  String getTitle(String langCode) {
    if (langCode == 'TM') return titleTm;
    if (langCode == 'RU') return titleRu;
    return titleTr;
  }
}

const List<MenuCategoryDef> kMenuCategories = [
  MenuCategoryDef(
    key: 'pizza',
    emoji: '🍕',
    icon: Icons.local_pizza_rounded,
    titleTm: 'Pizzalar',
    titleRu: 'Пицца',
    titleTr: 'Pizzalar',
  ),
  MenuCategoryDef(
    key: 'doner',
    emoji: '🥙',
    icon: Icons.kebab_dining_rounded,
    titleTm: 'Dönerler & Dürümler',
    titleRu: 'Донер и Шаурма',
    titleTr: 'Döner & Dürüm',
  ),
  MenuCategoryDef(
    key: 'burger',
    emoji: '🍔',
    icon: Icons.lunch_dining_rounded,
    titleTm: 'Burgerler & Fast food',
    titleRu: 'Бургеры и Фастфуд',
    titleTr: 'Burgerler & Fast Food',
  ),
  MenuCategoryDef(
    key: 'soup',
    emoji: '🍲',
    icon: Icons.soup_kitchen_rounded,
    titleTm: 'Çorbalar',
    titleRu: 'Супы',
    titleTr: 'Çorbalar',
  ),
  MenuCategoryDef(
    key: 'main',
    emoji: '🥩',
    icon: Icons.dinner_dining_rounded,
    titleTm: 'Esasy tagamlar & Naharlar',
    titleRu: 'Основные блюда',
    titleTr: 'Ana Yemekler',
  ),
  MenuCategoryDef(
    key: 'salad',
    emoji: '🥗',
    icon: Icons.eco_rounded,
    titleTm: 'Salatlar',
    titleRu: 'Салаты',
    titleTr: 'Salatalar',
  ),
  MenuCategoryDef(
    key: 'dessert',
    emoji: '🍰',
    icon: Icons.cake_rounded,
    titleTm: 'Desertler & Süýjülikler',
    titleRu: 'Десерты и Сладости',
    titleTr: 'Tatlılar & Pastalar',
  ),
  MenuCategoryDef(
    key: 'other',
    emoji: '🍽️',
    icon: Icons.restaurant_rounded,
    titleTm: 'Başga tagamlar',
    titleRu: 'Другие блюда',
    titleTr: 'Diğer Yemekler',
  ),
  MenuCategoryDef(
    key: 'drinks',
    emoji: '🥤',
    icon: Icons.local_drink_rounded,
    titleTm: 'Içgiler',
    titleRu: 'Напитки',
    titleTr: 'İçecekler',
  ),
];

String detectFoodCategory(Food food) {
  final explicitCat = food.category.trim().toLowerCase();
  final name = food.name.toLowerCase();
  final desc = food.description.toLowerCase();
  final text = "$explicitCat $name $desc";

  // 1. Drinks / Içgiler (Checked first so drinks are never classified as meals)
  if (explicitCat.contains('içgi') ||
      explicitCat.contains('içecek') ||
      explicitCat.contains('drink') ||
      explicitCat.contains('напит') ||
      explicitCat.contains('beverage') ||
      text.contains('pepsi') ||
      text.contains('coca') ||
      text.contains('cola') ||
      text.contains('fanta') ||
      text.contains('sprite') ||
      text.contains('fuse tea') ||
      text.contains('fusetea') ||
      text.contains('lipton') ||
      text.contains('red bull') ||
      text.contains('redbull') ||
      text.contains('ayran') ||
      text.contains('aýran') ||
      text.contains('suw') ||
      text.contains(' su ') ||
      text.startsWith('su ') ||
      text.contains('şire') ||
      text.contains('sok') ||
      text.contains('limonad') ||
      text.contains('meyve suyu') ||
      text.contains('kompot') ||
      text.contains('çay') ||
      text.contains('kofe') ||
      text.contains('kahve') ||
      text.contains('coffee') ||
      text.contains('latte') ||
      text.contains('cappuccino') ||
      text.contains('espresso') ||
      text.contains('borjomi') ||
      text.contains('1 lt') ||
      text.contains('1.5 lt') ||
      text.contains('0.5 lt') ||
      text.contains('0.33') ||
      text.contains('2 lt') ||
      text.contains('gazly') ||
      text.contains('gazsyz') ||
      text.contains('soda')) {
    return 'drinks';
  }

  // 2. Pizza
  if (explicitCat.contains('pizza') ||
      explicitCat.contains('пицц') ||
      text.contains('pizza') ||
      text.contains('margarita') ||
      text.contains('peperoni') ||
      text.contains('pepperoni') ||
      text.contains('mazzero') ||
      text.contains('calzone')) {
    return 'pizza';
  }

  // 3. Döner / Dürüm / Şawarma
  if (explicitCat.contains('döner') ||
      explicitCat.contains('doner') ||
      explicitCat.contains('dürüm') ||
      explicitCat.contains('durum') ||
      explicitCat.contains('шаурм') ||
      explicitCat.contains('донер') ||
      text.contains('döner') ||
      text.contains('doner') ||
      text.contains('dürüm') ||
      text.contains('durum') ||
      text.contains('şawarma') ||
      text.contains('shawarma') ||
      text.contains('iskender') ||
      text.contains('lawaş') ||
      text.contains('lavash') ||
      text.contains('tombik')) {
    return 'doner';
  }

  // 4. Burger / Fast food / Sandviç
  if (explicitCat.contains('burger') ||
      explicitCat.contains('бургер') ||
      explicitCat.contains('sandvi') ||
      explicitCat.contains('sandwi') ||
      text.contains('burger') ||
      text.contains('hamburger') ||
      text.contains('cheeseburger') ||
      text.contains('çizburger') ||
      text.contains('whopper') ||
      text.contains('sandviç') ||
      text.contains('sandwich') ||
      text.contains('sandwiç') ||
      text.contains('tost') ||
      text.contains('hot dog') ||
      text.contains('hotdog') ||
      text.contains('nuggets') ||
      text.contains('naggets')) {
    return 'burger';
  }

  // 5. Soup / Çorbalar
  if (explicitCat.contains('çorba') ||
      explicitCat.contains('corba') ||
      explicitCat.contains('soup') ||
      explicitCat.contains('суп') ||
      text.contains('çorba') ||
      text.contains('corba') ||
      text.contains('merjimek') ||
      text.contains('mercimek') ||
      text.contains('ezogelin') ||
      text.contains('kelle paça') ||
      text.contains('kelle paca') ||
      text.contains('un aşy') ||
      text.contains('dograma') ||
      text.contains('toý çorba') ||
      text.contains('sup') ||
      text.contains('lagman')) {
    return 'soup';
  }

  // 6. Salad / Salatlar
  if (explicitCat.contains('salat') ||
      explicitCat.contains('салат') ||
      text.contains('salat') ||
      text.contains('salata') ||
      text.contains('sezar') ||
      text.contains('caesar') ||
      text.contains('çoban') ||
      text.contains('akpamyk') ||
      text.contains('vinegret') ||
      text.contains('oliviye') ||
      text.contains('zeytun') ||
      text.contains('gavurdağı')) {
    return 'salad';
  }

  // 7. Dessert / Süýjülikler / Tatlılar
  if (explicitCat.contains('desert') ||
      explicitCat.contains('tatlı') ||
      explicitCat.contains('tatli') ||
      explicitCat.contains('десерт') ||
      explicitCat.contains('süýji') ||
      text.contains('desert') ||
      text.contains('tatlı') ||
      text.contains('tatli') ||
      text.contains('süýji') ||
      text.contains('süýjülik') ||
      text.contains('tort') ||
      text.contains('pasta') ||
      text.contains('künefe') ||
      text.contains('kunefe') ||
      text.contains('baklava') ||
      text.contains('dondurma') ||
      text.contains('cheesecake') ||
      text.contains('puding') ||
      text.contains('waffle') ||
      text.contains('keks') ||
      text.contains('donut')) {
    return 'dessert';
  }

  // 8. Main Meals / Esasy tagamlar
  if (explicitCat.contains('nahar') ||
      explicitCat.contains('tagam') ||
      explicitCat.contains('yemek') ||
      explicitCat.contains('kebap') ||
      explicitCat.contains('kebab') ||
      text.contains('kebap') ||
      text.contains('kebab') ||
      text.contains('şiş') ||
      text.contains('lülä') ||
      text.contains('pilaw') ||
      text.contains('palow') ||
      text.contains('aş') ||
      text.contains('etli') ||
      text.contains('towuk') ||
      text.contains('tavuk') ||
      text.contains('pirzola') ||
      text.contains('köfte') ||
      text.contains('biftek') ||
      text.contains('manti') ||
      text.contains('mantı') ||
      text.contains('somsa') ||
      text.contains('gutap') ||
      text.contains('fitçi') ||
      text.contains('steak') ||
      text.contains('grill')) {
    return 'main';
  }

  return 'other';
}

class RestaurantDetailPage extends StatefulWidget {
  final Restaurant restaurant;
  const RestaurantDetailPage({super.key, required this.restaurant});

  @override
  State<RestaurantDetailPage> createState() => _RestaurantDetailPageState();
}

class _RestaurantDetailPageState extends State<RestaurantDetailPage> {
  late Restaurant _currentRestaurant;
  StreamSubscription? _restaurantSub;
  String _selectedCategoryKey = 'all';

  String _getHoursLabel(String langCode) {
    switch (langCode) {
      case 'TM':
        return 'Iş sagatlary';
      case 'RU':
        return 'Часы работы';
      default:
        return 'Çalışma Saatleri';
    }
  }

  @override
  void initState() {
    super.initState();
    _currentRestaurant = widget.restaurant;
    _listenToRestaurant();
  }

  @override
  void dispose() {
    _restaurantSub?.cancel();
    super.dispose();
  }

  void _listenToRestaurant() {
    _restaurantSub?.cancel();
    
    final docId = _currentRestaurant.docId;
    if (docId != null && docId.isNotEmpty) {
      _restaurantSub = FirebaseFirestore.instance
          .collection('Dukkanlar')
          .doc(docId)
          .snapshots()
          .listen((docSnap) {
            if (docSnap.exists) {
              final data = docSnap.data();
              if (data != null && mounted) {
                setState(() {
                  var updated = ApiService().mapFirestoreToRestaurant(data, docSnap.id);
                  if (updated.menu.isEmpty && widget.restaurant.menu.isNotEmpty) {
                    updated = Restaurant(
                      id: updated.id,
                      docId: updated.docId,
                      name: updated.name,
                      imageUrl: updated.imageUrl,
                      rating: updated.rating,
                      deliveryTime: updated.deliveryTime,
                      category: updated.category,
                      minOrderAmount: updated.minOrderAmount,
                      isFavorite: updated.isFavorite,
                      isOpen: updated.isOpen,
                      openingTime: updated.openingTime,
                      closingTime: updated.closingTime,
                      menu: widget.restaurant.menu,
                    );
                  }
                  _currentRestaurant = updated;
                });
              }
            }
          }, onError: (e) {
            debugPrint("Error listening to restaurant detail doc: $e");
          });
    } else {
      _restaurantSub = FirebaseFirestore.instance
          .collection('Dukkanlar')
          .where('id', isEqualTo: _currentRestaurant.id)
          .snapshots()
          .listen((snapshot) {
            if (snapshot.docs.isNotEmpty) {
              final doc = snapshot.docs.first;
              final data = doc.data();
              if (!mounted) return;
              setState(() {
                var updated = ApiService().mapFirestoreToRestaurant(data, doc.id);
                if (updated.menu.isEmpty && widget.restaurant.menu.isNotEmpty) {
                  updated = Restaurant(
                    id: updated.id,
                    docId: updated.docId,
                    name: updated.name,
                    imageUrl: updated.imageUrl,
                    rating: updated.rating,
                    deliveryTime: updated.deliveryTime,
                    category: updated.category,
                    minOrderAmount: updated.minOrderAmount,
                    isFavorite: updated.isFavorite,
                    isOpen: updated.isOpen,
                    openingTime: updated.openingTime,
                    closingTime: updated.closingTime,
                    menu: widget.restaurant.menu,
                  );
                }
                _currentRestaurant = updated;
              });
            }
          }, onError: (e) {
            debugPrint("Error listening to restaurant detail query: $e");
          });
    }
  }

  // Resim yükleme ve hata yönetimi fonksiyonu
  Widget _buildSmartImage(String url, {double? width, double? height}) {
    final cleanUrl = url.trim();
    if (cleanUrl.startsWith('http')) {
      return Image.network(
        cleanUrl,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            _errorWidget("Görsel Yüklenemedi"),
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return const Center(child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2B0F6B)));
        },
      );
    } else {
      return Image.asset(
        cleanUrl,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _errorWidget("DOSYA YOK"),
      );
    }
  }

  Widget _errorWidget(String message) {
    return Container(
      color: Colors.grey[200],
      width: double.infinity,
      height: 100,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 30),
          Text(
            message,
            style: const TextStyle(color: Colors.red, fontSize: 10),
          ),
        ],
      ),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    final langProvider = context.watch<LanguageProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // Header Image with Back Button and Actions
          SliverAppBar(
            expandedHeight: 290,
            pinned: true,
            elevation: 0,
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF1E0A45),
            leading: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1E0A45), size: 18),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.shopping_cart_outlined, color: Color(0xFF1E0A45), size: 21),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const CartPage()),
                          );
                        },
                      ),
                      Positioned(
                        right: 2,
                        top: 2,
                        child: Container(
                          padding: const EdgeInsets.all(3.5),
                          decoration: const BoxDecoration(
                            color: Color(0xFFF59E0B), // Golden orange badge
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
                          child: Text(
                            context.watch<CartProvider>().items.length.toString(),
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: _buildSmartImage(
                _currentRestaurant.imageUrl,
                width: double.infinity,
                height: double.infinity,
              ),
            ),
          ),

          // Restaurant Info & Menu
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFFFBFBFD),
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!_currentRestaurant.isOpen)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.error.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.error.withOpacity(0.2)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline_rounded, color: AppColors.error),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              "${langProvider.get('shop_closed_warning')}${(_currentRestaurant.openingTime != null && _currentRestaurant.closingTime != null) ? " (${_getHoursLabel(langProvider.selectedLang)}: ${_currentRestaurant.openingTime} - ${_currentRestaurant.closingTime})" : ""}",
                              style: const TextStyle(
                                color: AppColors.error,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Info Section
                  Builder(
                    builder: (context) {
                      final addressProvider = context.watch<AddressProvider>();
                      final userLat = addressProvider.defaultAddress?.latitude;
                      final userLng = addressProvider.defaultAddress?.longitude;
                      
                      final authProvider = context.watch<AuthProvider>();
                      final regionProvider = context.watch<RegionProvider>();
                      String? currentRegion;
                      String? currentDistrict;
                      if (authProvider.isLoggedIn && addressProvider.defaultAddress != null) {
                        currentRegion = addressProvider.defaultAddress!.city;
                        currentDistrict = addressProvider.defaultAddress!.district;
                      } else {
                        currentRegion = regionProvider.selectedGuestRegion;
                      }
                      
                      final activeZone = _currentRestaurant.getActiveZone(userLat, userLng, userRegion: currentRegion, userDistrict: currentDistrict);
                      double displayMinOrder = activeZone != null ? activeZone.minOrder : _currentRestaurant.minOrderAmount;
                      String displayDeliveryTime = activeZone != null && activeZone.deliveryTime.isNotEmpty
                          ? activeZone.deliveryTime 
                          : (_currentRestaurant.deliveryTime.isNotEmpty ? _currentRestaurant.deliveryTime : "30–45 dk");
                      if (!displayDeliveryTime.contains("dk") && !displayDeliveryTime.contains("min")) {
                        displayDeliveryTime = "$displayDeliveryTime dk";
                      }

                      String displayAddress = _currentRestaurant.address;
                      if (displayAddress.isEmpty) displayAddress = _currentRestaurant.city;
                      if (displayAddress.isEmpty) displayAddress = "Aşgabat";

                      return Padding(
                        padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Top Row: Restaurant Name & Location on left, Min Order & Rating on right
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Left Column: Name & Location
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _currentRestaurant.name,
                                        style: const TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 24,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF1E0A45),
                                          letterSpacing: -0.5,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          const Icon(Icons.location_on_rounded, color: Color(0xFF5D24C6), size: 18),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              displayAddress,
                                              style: const TextStyle(
                                                fontFamily: 'Inter',
                                                color: Color(0xFF4B5563),
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),

                                // Right Column: Two Vertical Cards (Min. sargyt & Puan)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Min. sargyt Card
                                    Container(
                                      width: 82,
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(color: const Color(0xFFF3F4F6), width: 1.2),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.02),
                                            blurRadius: 8,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.shopping_bag_outlined, color: Color(0xFFF59E0B), size: 18),
                                          const SizedBox(height: 3),
                                          const Text(
                                            "Min. sargyt",
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 10,
                                              color: Color(0xFF6B7280),
                                              fontWeight: FontWeight.w600,
                                            ),
                                            maxLines: 1,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            "${displayMinOrder.toStringAsFixed(0)} TMT",
                                            style: const TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w900,
                                              color: Color(0xFF1E0A45),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),

                                    // Puan / Rating Card
                                    Container(
                                      width: 72,
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(color: const Color(0xFFF3F4F6), width: 1.2),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.02),
                                            blurRadius: 8,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 20),
                                          const SizedBox(height: 3),
                                          const Text(
                                            "Puan",
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 10,
                                              color: Color(0xFF6B7280),
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            _currentRestaurant.rating.isNotEmpty ? _currentRestaurant.rating : "4.5",
                                            style: const TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w900,
                                              color: Color(0xFF1E0A45),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Two Middle Cards: Eltip berme wagty & Iş wagty
                            Row(
                              children: [
                                // Delivery Time Card
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(color: const Color(0xFFF3F4F6), width: 1.2),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.02),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 38,
                                          height: 38,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFEDE9FE),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.access_time_rounded, color: Color(0xFF5D24C6), size: 20),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                "Eltip berme wagty",
                                                style: TextStyle(
                                                  fontFamily: 'Inter',
                                                  fontSize: 11,
                                                  color: Color(0xFF6B7280),
                                                  fontWeight: FontWeight.w600,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                displayDeliveryTime,
                                                style: const TextStyle(
                                                  fontFamily: 'Inter',
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w900,
                                                  color: Color(0xFF1E0A45),
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),

                                // Working Hours Card
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(color: const Color(0xFFF3F4F6), width: 1.2),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.02),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 38,
                                          height: 38,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFEDE9FE),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.access_time_rounded, color: Color(0xFF5D24C6), size: 20),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                "Iş wagty",
                                                style: TextStyle(
                                                  fontFamily: 'Inter',
                                                  fontSize: 11,
                                                  color: Color(0xFF6B7280),
                                                  fontWeight: FontWeight.w600,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                "${_currentRestaurant.openingTime ?? '09:00'} – ${_currentRestaurant.closingTime ?? '23:00'}",
                                                style: const TextStyle(
                                                  fontFamily: 'Inter',
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w900,
                                                  color: Color(0xFF1E0A45),
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // Payment Badge ("Gapyda nagt töleg")
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0FDF4),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: const Color(0xFFDCFCE7), width: 1),
                              ),
                              child: Row(
                                children: const [
                                  Icon(Icons.payments_rounded, color: Color(0xFF16A34A), size: 22),
                                  SizedBox(width: 10),
                                  Text(
                                    "Gapyda nagt töleg",
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      color: Color(0xFF15803D),
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),

                  // Review Section
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 4, 18, 16),
                    child: ReviewSection(
                      restaurantId: _currentRestaurant.id,
                      docId: _currentRestaurant.docId,
                    ),
                  ),

                  // Menu Section Title
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          langProvider.selectedLang == 'TM'
                              ? 'Menýu'
                              : (langProvider.selectedLang == 'RU' ? 'Меню' : 'Menü'),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w900,
                            fontSize: 21,
                            color: Color(0xFF1E0A45),
                            letterSpacing: -0.5,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEDE9FE),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            "${_currentRestaurant.menu.length} ${langProvider.selectedLang == 'TM' ? 'tagam' : (langProvider.selectedLang == 'RU' ? 'блюд' : 'ürün')}",
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF5D24C6),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Menu List with Dynamic Categories
                  Builder(
                    builder: (context) {
                      final addressProvider = context.watch<AddressProvider>();
                      final userLat = addressProvider.defaultAddress?.latitude;
                      final userLng = addressProvider.defaultAddress?.longitude;
                      
                      final authProvider = context.watch<AuthProvider>();
                      final regionProvider = context.watch<RegionProvider>();
                      String? currentRegion;
                      String? currentDistrict;
                      if (authProvider.isLoggedIn && addressProvider.defaultAddress != null) {
                        currentRegion = addressProvider.defaultAddress!.city;
                        currentDistrict = addressProvider.defaultAddress!.district;
                      } else {
                        currentRegion = regionProvider.selectedGuestRegion;
                      }
                      
                      final activeZone = _currentRestaurant.getActiveZone(userLat, userLng, userRegion: currentRegion, userDistrict: currentDistrict);
                      double displayMinOrder = activeZone != null ? activeZone.minOrder : _currentRestaurant.minOrderAmount;

                      // Group foods by category
                      final Map<String, List<Food>> groupedFoods = {};
                      for (var cat in kMenuCategories) {
                        groupedFoods[cat.key] = [];
                      }

                      for (var food in _currentRestaurant.menu) {
                        final catKey = detectFoodCategory(food);
                        if (!groupedFoods.containsKey(catKey)) {
                          groupedFoods[catKey] = [];
                        }
                        groupedFoods[catKey]!.add(food);
                      }

                      // Ordered list of available categories
                      final availableCategories = kMenuCategories
                          .where((c) => (groupedFoods[c.key]?.isNotEmpty ?? false))
                          .toList();

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Horizontal Category Bar
                          _buildCategorySelector(langProvider, availableCategories, groupedFoods),
                          
                          // Menu List
                          _buildMenuList(
                            context,
                            langProvider,
                            availableCategories,
                            groupedFoods,
                            displayMinOrder,
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategorySelector(
    LanguageProvider langProvider,
    List<MenuCategoryDef> availableCategories,
    Map<String, List<Food>> groupedFoods,
  ) {
    if (availableCategories.isEmpty) return const SizedBox.shrink();

    final allTitle = langProvider.selectedLang == 'TM'
        ? 'Ählisi'
        : (langProvider.selectedLang == 'RU' ? 'Все' : 'Tümü');

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        itemCount: availableCategories.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          if (index == 0) {
            final isSelected = _selectedCategoryKey == 'all';
            return _buildCategoryChip(
              isSelected: isSelected,
              label: allTitle,
              count: _currentRestaurant.menu.length,
              emoji: '🌟',
              onTap: () => setState(() => _selectedCategoryKey = 'all'),
            );
          }

          final cat = availableCategories[index - 1];
          final isSelected = _selectedCategoryKey == cat.key;
          final count = groupedFoods[cat.key]?.length ?? 0;

          return _buildCategoryChip(
            isSelected: isSelected,
            label: cat.getTitle(langProvider.selectedLang),
            count: count,
            emoji: cat.emoji,
            onTap: () => setState(() => _selectedCategoryKey = cat.key),
          );
        },
      ),
    );
  }

  Widget _buildCategoryChip({
    required bool isSelected,
    required String label,
    required int count,
    required String emoji,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF2B0F6B) : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: isSelected ? const Color(0xFF2B0F6B) : const Color(0xFFE5E7EB),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: isSelected
                    ? const Color(0xFF2B0F6B).withValues(alpha: 0.25)
                    : Colors.black.withValues(alpha: 0.02),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 14)),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? Colors.white : const Color(0xFF1E0A45),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.22)
                      : const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  "$count",
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: isSelected ? Colors.white : const Color(0xFF6B7280),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategorySectionHeader(String emoji, String title, int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFFEDE9FE),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(emoji, style: const TextStyle(fontSize: 16)),
          ),
          const SizedBox(width: 10),
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w900,
              fontSize: 17,
              color: Color(0xFF1E0A45),
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              "$count",
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: Color(0xFF6B7280),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuList(
    BuildContext context,
    LanguageProvider langProvider,
    List<MenuCategoryDef> availableCategories,
    Map<String, List<Food>> groupedFoods,
    double displayMinOrder,
  ) {
    if (_currentRestaurant.menu.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(32.0),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.restaurant_rounded, size: 48, color: Colors.grey.shade300),
              const SizedBox(height: 12),
              Text(
                langProvider.selectedLang == 'TM'
                    ? 'Menýu heniz goşulmadyk'
                    : (langProvider.selectedLang == 'RU' ? 'Меню пока пусто' : 'Henüz menü eklenmemiş'),
                style: TextStyle(
                  fontFamily: 'Inter',
                  color: Colors.grey.shade500,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_selectedCategoryKey != 'all') {
      final foods = groupedFoods[_selectedCategoryKey] ?? [];
      if (foods.isEmpty) {
        return Padding(
          padding: const EdgeInsets.all(32.0),
          child: Center(
            child: Text(
              langProvider.selectedLang == 'TM'
                  ? 'Bu kategoriýada tagam ýok'
                  : 'Bu kategoride ürün bulunamadı',
              style: TextStyle(fontFamily: 'Inter', color: Colors.grey.shade500),
            ),
          ),
        );
      }
      return ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        itemCount: foods.length,
        itemBuilder: (context, index) {
          final food = foods[index];
          return FoodCard(
            food: food,
            restaurantId: _currentRestaurant.id,
            restaurantName: _currentRestaurant.name,
            minOrderAmount: displayMinOrder,
            deliveryFee: 0.0,
            restaurantIsOpen: _currentRestaurant.isOpen,
          );
        },
      );
    }

    // "All" view -> Sections with headers, Drinks always at bottom
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: availableCategories.map((cat) {
        final foods = groupedFoods[cat.key] ?? [];
        if (foods.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCategorySectionHeader(
              cat.emoji,
              cat.getTitle(langProvider.selectedLang),
              foods.length,
            ),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              itemCount: foods.length,
              itemBuilder: (context, index) {
                final food = foods[index];
                return FoodCard(
                  food: food,
                  restaurantId: _currentRestaurant.id,
                  restaurantName: _currentRestaurant.name,
                  minOrderAmount: displayMinOrder,
                  deliveryFee: 0.0,
                  restaurantIsOpen: _currentRestaurant.isOpen,
                );
              },
            ),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildInfoChip(IconData icon, String label, Color iconColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 16),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.black87,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
