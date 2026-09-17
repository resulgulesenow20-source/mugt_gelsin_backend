import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mugut_gelsin/presentation/common/cards/food_card.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/pages/home/widgets/review_section.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/cart_provider.dart';
import 'package:mugut_gelsin/pages/cart/cart_page.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/services/api_service.dart';
import 'package:mugut_gelsin/providers/address_provider.dart';
import 'package:mugut_gelsin/utils/distance_helper.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart';
import 'package:mugut_gelsin/providers/region_provider.dart';
import 'package:mugut_gelsin/pages/restaurant/all_reviews_page.dart';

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
                  updated = updated.copyWith(
                    menu: updated.menu.isNotEmpty ? updated.menu : widget.restaurant.menu,
                    deliveryDistricts: updated.deliveryDistricts.isNotEmpty ? updated.deliveryDistricts : widget.restaurant.deliveryDistricts,
                    deliveryZones: updated.deliveryZones.isNotEmpty ? updated.deliveryZones : widget.restaurant.deliveryZones,
                    latitude: updated.latitude ?? widget.restaurant.latitude,
                    longitude: updated.longitude ?? widget.restaurant.longitude,
                    city: (updated.city.isNotEmpty && updated.city != 'Aşgabat') ? updated.city : widget.restaurant.city,
                    address: updated.address.isNotEmpty ? updated.address : widget.restaurant.address,
                  );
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
                updated = updated.copyWith(
                  menu: updated.menu.isNotEmpty ? updated.menu : widget.restaurant.menu,
                  deliveryDistricts: updated.deliveryDistricts.isNotEmpty ? updated.deliveryDistricts : widget.restaurant.deliveryDistricts,
                  deliveryZones: updated.deliveryZones.isNotEmpty ? updated.deliveryZones : widget.restaurant.deliveryZones,
                  latitude: updated.latitude ?? widget.restaurant.latitude,
                  longitude: updated.longitude ?? widget.restaurant.longitude,
                  city: (updated.city.isNotEmpty && updated.city != 'Aşgabat') ? updated.city : widget.restaurant.city,
                  address: updated.address.isNotEmpty ? updated.address : widget.restaurant.address,
                );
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
                        color: AppColors.error.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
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

                      // Etrap / Mahalle / Şäher belirleme
                      String mahalle = '';
                      final addr = _currentRestaurant.address.trim();
                      final cty = _currentRestaurant.city.trim();

                      if (addr.isNotEmpty && !addr.toLowerCase().contains('bölge')) {
                        mahalle = addr;
                      } else if (cty.isNotEmpty) {
                        mahalle = cty;
                      } else if (currentDistrict != null && currentDistrict.isNotEmpty) {
                        mahalle = currentDistrict;
                      } else if (currentRegion != null && currentRegion.isNotEmpty) {
                        mahalle = currentRegion;
                      } else if (activeZone != null && activeZone.name.isNotEmpty && !activeZone.name.contains('...')) {
                        mahalle = activeZone.name;
                      }

                      // Temizleme: Eğer "balkanabat şaheri" ise "Balkanabat" yap
                      final mahalleLower = mahalle.toLowerCase();
                      if (mahalleLower.contains('balkanabat')) {
                        mahalle = 'Balkanabat';
                      } else if (mahalleLower.contains('turkmenbasy') || mahalleLower.contains('turkmenbasi')) {
                        mahalle = 'Türkmenbaşy';
                      } else if (mahalleLower.contains('serdar')) {
                        mahalle = 'Serdar';
                      } else if (mahalleLower.contains('bereket')) {
                        mahalle = 'Bereket';
                      } else if (mahalleLower.contains('etrek')) {
                        mahalle = 'Etrek';
                      } else if (mahalleLower.contains('magtymguly')) {
                        mahalle = 'Magtymguly';
                      } else if (mahalleLower.contains('balkan')) {
                        mahalle = 'Balkan';
                      } else if (mahalleLower.contains('asgabat') || mahalleLower.contains('askabat')) {
                        final isBalkan = (currentRegion != null && currentRegion.toLowerCase().contains('balkan')) ||
                            (_currentRestaurant.longitude != null && _currentRestaurant.longitude! < 57.0) ||
                            (_currentRestaurant.deliveryZones.any((z) => z.name.toLowerCase().contains('balkan')));
                        if (isBalkan) {
                          mahalle = currentDistrict?.isNotEmpty == true ? currentDistrict! : 'Balkan';
                        } else {
                          mahalle = 'Aşgabat';
                        }
                      }

                      String distanceStr = "0.7 km";
                      final fallbackUserCoords = DistanceHelper.getCityCoordinates(currentDistrict ?? currentRegion);
                      final uLat = userLat ?? fallbackUserCoords.$1;
                      final uLng = userLng ?? fallbackUserCoords.$2;

                      final resLat = _currentRestaurant.latitude ?? DistanceHelper.getCityCoordinates(_currentRestaurant.city.isNotEmpty ? _currentRestaurant.city : _currentRestaurant.address).$1;
                      final resLng = _currentRestaurant.longitude ?? DistanceHelper.getCityCoordinates(_currentRestaurant.city.isNotEmpty ? _currentRestaurant.city : _currentRestaurant.address).$2;

                      final dist = DistanceHelper.calculateShopDistance(
                        uLat,
                        uLng,
                        resLat,
                        resLng,
                        shopId: _currentRestaurant.docId ?? _currentRestaurant.id,
                      );
                      distanceStr = DistanceHelper.formatDistance(dist);

                      final hoursStr = "${_currentRestaurant.openingTime ?? '09:00'} - ${_currentRestaurant.closingTime ?? '23:00'}";
                      final categoryStr = _currentRestaurant.category.isNotEmpty 
                          ? _currentRestaurant.category 
                          : (langProvider.selectedLang == 'RU' ? "Еда" : "Tagamlar");
                      final ratingStr = _currentRestaurant.rating.isNotEmpty ? _currentRestaurant.rating : "4.8";

                      return Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: const Color(0xFFF3F4F6), width: 1.2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.03),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Top Row: Purple/Yellow Rating Box on Left + Title, Mahalle & Meta on Right
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  // Left Rating Box (Mugt Gelsin Mor & Altın Sarı)
                                  InkWell(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => AllReviewsPage(
                                            restaurantId: _currentRestaurant.id,
                                            docId: _currentRestaurant.docId,
                                            restaurantName: _currentRestaurant.name,
                                          ),
                                        ),
                                      );
                                    },
                                    borderRadius: BorderRadius.circular(16),
                                    child: Container(
                                      width: 52,
                                      height: 52,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [Color(0xFF5D3EBC), Color(0xFF4527A0)],
                                        ),
                                        borderRadius: BorderRadius.circular(16),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFF5D3EBC).withValues(alpha: 0.25),
                                            blurRadius: 6,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              const Icon(Icons.star_rounded, color: Color(0xFFFFB800), size: 16),
                                              const SizedBox(width: 2),
                                              Text(
                                                ratingStr,
                                                style: const TextStyle(
                                                  fontFamily: 'Inter',
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w900,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 1),
                                          Text(
                                            "(50+)",
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w700,
                                              color: const Color(0xFFFFB800).withValues(alpha: 0.9),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),

                                  // Right: Title + Mahalle + Meta Row
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        // 1. Line: Restaurant Name & (Mahalle)
                                        Row(
                                          children: [
                                            Expanded(
                                              child: RichText(
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                text: TextSpan(
                                                  children: [
                                                    TextSpan(
                                                      text: _currentRestaurant.name,
                                                      style: const TextStyle(
                                                        fontFamily: 'Inter',
                                                        fontSize: 16.5,
                                                        fontWeight: FontWeight.w900,
                                                        color: Color(0xFF1E0A45),
                                                        letterSpacing: -0.3,
                                                      ),
                                                    ),
                                                    if (mahalle.isNotEmpty && !_currentRestaurant.name.toLowerCase().contains(mahalle.toLowerCase()))
                                                      TextSpan(
                                                        text: " ($mahalle)",
                                                        style: const TextStyle(
                                                          fontFamily: 'Inter',
                                                          fontSize: 13,
                                                          fontWeight: FontWeight.w700,
                                                          color: Color(0xFF5D3EBC),
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            const Icon(Icons.verified_rounded, color: Color(0xFF3B82F6), size: 16),
                                          ],
                                        ),
                                        const SizedBox(height: 4),

                                        // 2. Line: km • Opening-Closing Hours • Category • Info
                                        Row(
                                          children: [
                                            Text(
                                              distanceStr,
                                              style: const TextStyle(
                                                fontFamily: 'Inter',
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                                color: Color(0xFF1E0A45),
                                              ),
                                            ),
                                            const Padding(
                                              padding: EdgeInsets.symmetric(horizontal: 5),
                                              child: Text("•", style: TextStyle(color: Color(0xFFD1D5DB), fontSize: 12, fontWeight: FontWeight.w900)),
                                            ),
                                            Text(
                                              hoursStr,
                                              style: const TextStyle(
                                                fontFamily: 'Inter',
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF4B5563),
                                              ),
                                            ),
                                            const Padding(
                                              padding: EdgeInsets.symmetric(horizontal: 5),
                                              child: Text("•", style: TextStyle(color: Color(0xFFD1D5DB), fontSize: 12, fontWeight: FontWeight.w900)),
                                            ),
                                            Expanded(
                                              child: Text(
                                                categoryStr,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontFamily: 'Inter',
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w500,
                                                  color: Color(0xFF6B7280),
                                                ),
                                              ),
                                            ),
                                            const Icon(Icons.info_outline_rounded, size: 15, color: Color(0xFF5D3EBC)),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 12),
                              const Divider(height: 1, color: Color(0xFFF3F4F6)),
                              const SizedBox(height: 10),

                              // Bottom Row: Compact Delivery Time, Min Order, Free Delivery Pill
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.access_time_rounded, size: 14, color: Color(0xFF5D3EBC)),
                                      const SizedBox(width: 4),
                                      Text(
                                        displayDeliveryTime,
                                        style: const TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF1E0A45),
                                        ),
                                      ),
                                      const Padding(
                                        padding: EdgeInsets.symmetric(horizontal: 6),
                                        child: Text("•", style: TextStyle(color: Color(0xFFD1D5DB), fontSize: 12, fontWeight: FontWeight.w900)),
                                      ),
                                      Text(
                                        "${langProvider.selectedLang == 'RU' ? 'Мин.' : 'Min.'} ${displayMinOrder.toStringAsFixed(0)} TMT",
                                        style: const TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF4B5563),
                                        ),
                                      ),
                                    ],
                                  ),

                                  // Golden Amber Free Delivery Badge
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFB800).withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: const Color(0xFFFFB800).withValues(alpha: 0.5),
                                        width: 0.8,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.delivery_dining_rounded, size: 14, color: Color(0xFFD97706)),
                                        const SizedBox(width: 4),
                                        Text(
                                          langProvider.selectedLang == 'RU' ? "Беспл. доставка" : "Mugt eltip bermek",
                                          style: const TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF92400E),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 8),

                              // Payment & Review Link Row
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF9FAFB),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: const Color(0xFFF3F4F6)),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.payments_rounded, size: 14, color: Color(0xFF10B981)),
                                        const SizedBox(width: 6),
                                        Text(
                                          langProvider.selectedLang == 'RU' ? "Оплата наличными или картой" : "Gapyda nagyt ýa-da karta töleg",
                                          style: const TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF374151),
                                          ),
                                        ),
                                      ],
                                    ),
                                    InkWell(
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => AllReviewsPage(
                                              restaurantId: _currentRestaurant.id,
                                              docId: _currentRestaurant.docId,
                                              restaurantName: _currentRestaurant.name,
                                            ),
                                          ),
                                        );
                                      },
                                      child: Text(
                                        langProvider.selectedLang == 'RU' ? "Комментарии ›" : "Komentariýa ›",
                                        style: const TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF5D3EBC),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),

                  // Review Section
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                    child: ReviewSection(
                      restaurantId: _currentRestaurant.id,
                      docId: _currentRestaurant.docId,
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
                      String displayDeliveryTime = activeZone != null && activeZone.deliveryTime.isNotEmpty
                          ? activeZone.deliveryTime 
                          : (_currentRestaurant.deliveryTime.isNotEmpty ? _currentRestaurant.deliveryTime : "30–45 dk");
                      if (!displayDeliveryTime.contains("dk") && !displayDeliveryTime.contains("min") && !displayDeliveryTime.contains("мин")) {
                        displayDeliveryTime = "$displayDeliveryTime dk";
                      }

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
                            displayDeliveryTime,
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

    final allTitle = langProvider.selectedLang == 'RU' ? 'Все' : 'Ählisi';

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFE5E7EB), width: 1.0),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            _buildCategoryTab(
              isSelected: _selectedCategoryKey == 'all',
              label: allTitle,
              onTap: () => setState(() => _selectedCategoryKey = 'all'),
            ),
            ...availableCategories.map((cat) {
              final isSelected = _selectedCategoryKey == cat.key;
              return _buildCategoryTab(
                isSelected: isSelected,
                label: cat.getTitle(langProvider.selectedLang),
                onTap: () => setState(() => _selectedCategoryKey = cat.key),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryTab({
    required bool isSelected,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: IntrinsicWidth(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 8, left: 4, right: 4),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? const Color(0xFF5D3EBC) : const Color(0xFF8E8E93),
                  ),
                ),
              ),
              Container(
                height: 2.5,
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF5D3EBC) : Colors.transparent,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategorySectionHeader(String title, int count, LanguageProvider langProvider) {
    final unit = langProvider.selectedLang == 'RU'
        ? (count == 1 ? 'блюдо' : 'блюд')
        : 'tagam';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: Text(
        "$title ($count $unit)",
        style: const TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w800,
          fontSize: 15,
          color: Color(0xFF1E0A45),
          letterSpacing: -0.3,
        ),
      ),
    );
  }

  Widget _buildMenuList(
    BuildContext context,
    LanguageProvider langProvider,
    List<MenuCategoryDef> availableCategories,
    Map<String, List<Food>> groupedFoods,
    double displayMinOrder,
    String displayDeliveryTime,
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
                langProvider.selectedLang == 'RU'
                    ? 'Меню пока пусто'
                    : 'Menýu heniz goşulmadyk',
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
      final selectedCat = availableCategories.firstWhere(
        (c) => c.key == _selectedCategoryKey,
        orElse: () => MenuCategoryDef(
          key: _selectedCategoryKey,
          emoji: '',
          icon: Icons.restaurant,
          titleTm: _selectedCategoryKey,
          titleRu: _selectedCategoryKey,
          titleTr: _selectedCategoryKey,
        ),
      );
      final catTitle = selectedCat.getTitle(langProvider.selectedLang);

      if (foods.isEmpty) {
        return Padding(
          padding: const EdgeInsets.all(32.0),
          child: Center(
            child: Text(
              langProvider.selectedLang == 'RU'
                  ? 'В этой категории нет блюд'
                  : 'Bu kategoriýada tagam ýok',
              style: TextStyle(fontFamily: 'Inter', color: Colors.grey.shade500),
            ),
          ),
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCategorySectionHeader(
            catTitle,
            foods.length,
            langProvider,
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
                deliveryTime: displayDeliveryTime,
              );
            },
          ),
        ],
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
              cat.getTitle(langProvider.selectedLang),
              foods.length,
              langProvider,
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
                  deliveryTime: displayDeliveryTime,
                );
              },
            ),
          ],
        );
      }).toList(),
    );
  }
}
