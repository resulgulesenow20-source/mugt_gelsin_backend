import 'dart:async';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mugut_gelsin/presentation/common/cards/food_card.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/pages/home/widgets/review_section.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/cart_provider.dart';
import 'package:mugut_gelsin/core/utils/app_navigator.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/services/api_service.dart';
import 'package:mugut_gelsin/providers/address_provider.dart';
import 'package:mugut_gelsin/utils/distance_helper.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart';
import 'package:mugut_gelsin/providers/region_provider.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:mugut_gelsin/pages/restaurant/all_reviews_page.dart';
import 'package:mugut_gelsin/services/analytics_service.dart';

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
  // Market Categories (Only displayed when items exist in these categories)
  MenuCategoryDef(
    key: 'market_fruit',
    emoji: '🍎',
    icon: Icons.eco_rounded,
    titleTm: 'Miwe & Gök önüm',
    titleRu: 'Фрукты и овощи',
    titleTr: 'Meyve & Sebze',
  ),
  MenuCategoryDef(
    key: 'market_dairy',
    emoji: '🥛',
    icon: Icons.egg_alt_rounded,
    titleTm: 'Süýt & Ertirlik',
    titleRu: 'Молочка и завтрак',
    titleTr: 'Süt & Kahvaltılık',
  ),
  MenuCategoryDef(
    key: 'market_bakery',
    emoji: '🍞',
    icon: Icons.bakery_dining_rounded,
    titleTm: 'Çörek & Unaş',
    titleRu: 'Хлеб и выпечка',
    titleTr: 'Ekmek & Fırın',
  ),
  MenuCategoryDef(
    key: 'market_snacks',
    emoji: '🥨',
    icon: Icons.cookie_rounded,
    titleTm: 'Süýjülikler & Çipsi',
    titleRu: 'Сладости и снеки',
    titleTr: 'Atıştırmalık & Çips',
  ),
  MenuCategoryDef(
    key: 'market_pantry',
    emoji: '🥫',
    icon: Icons.soup_kitchen_rounded,
    titleTm: 'Ýaglar & Konserwa',
    titleRu: 'Масла и консервы',
    titleTr: 'Temel Gıda & Yağ',
  ),
  MenuCategoryDef(
    key: 'market_cleaning',
    emoji: '🧼',
    icon: Icons.cleaning_services_rounded,
    titleTm: 'Arassalaýyş & Gidiyena',
    titleRu: 'Уборка и гигиена',
    titleTr: 'Temizlik & Hijyen',
  ),
  MenuCategoryDef(
    key: 'market_baby',
    emoji: '👶',
    icon: Icons.child_care_rounded,
    titleTm: 'Çaga önümleri',
    titleRu: 'Товары для детей',
    titleTr: 'Bebek Bakım',
  ),
  MenuCategoryDef(
    key: 'market_pet',
    emoji: '🐱',
    icon: Icons.pets_rounded,
    titleTm: 'Öý haýwanlary',
    titleRu: 'Зоотовары',
    titleTr: 'Evcil Hayvan',
  ),
];

String detectFoodCategory(Food food) {
  final explicitCat = food.category.trim().toLowerCase();
  final name = food.name.toLowerCase();
  final desc = food.description.toLowerCase();
  final text = "$explicitCat $name $desc";

  // Market Specific Checks First
  if (explicitCat.contains('miwe') || explicitCat.contains('gök') || explicitCat.contains('frukt') || explicitCat.contains('owo')) {
    return 'market_fruit';
  }
  if (explicitCat.contains('süýt') || explicitCat.contains('ertirlik') || explicitCat.contains('molok')) {
    return 'market_dairy';
  }
  if (explicitCat.contains('çörek') || explicitCat.contains('unaş') || explicitCat.contains('hleb') || explicitCat.contains('fırın')) {
    return 'market_bakery';
  }
  if (explicitCat.contains('çipsi') || explicitCat.contains('çerez') || (explicitCat.contains('süýjü') && explicitCat.contains('çipsi'))) {
    return 'market_snacks';
  }
  if (explicitCat.contains('ýag') || explicitCat.contains('konserwa') || explicitCat.contains('masl')) {
    return 'market_pantry';
  }
  if (explicitCat.contains('arassa') || explicitCat.contains('gidiyena') || explicitCat.contains('ubor')) {
    return 'market_cleaning';
  }
  if (explicitCat.contains('çaga') || explicitCat.contains('bebek') || explicitCat.contains('det')) {
    return 'market_baby';
  }
  if (explicitCat.contains('haýwan') || explicitCat.contains('pet') || explicitCat.contains('zoo')) {
    return 'market_pet';
  }

  // 1. Drinks / Içgiler (Checked next so drinks are never classified as meals)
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
  StreamSubscription? _menuSub;
  StreamSubscription? _reviewsSub;
  int _liveReviewCount = 0;
  double _liveAverageRating = 0.0;
  bool _hasLiveReviews = false;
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
    _listenToReviews();
    AnalyticsService.trackRestaurantVisit(_currentRestaurant);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<NavigationProvider>().setIsInsideRestaurant(true);
      }
    });
  }

  @override
  void dispose() {
    _restaurantSub?.cancel();
    _menuSub?.cancel();
    _reviewsSub?.cancel();
    try {
      context.read<NavigationProvider>().setIsInsideRestaurant(false);
    } catch (_) {}
    AnalyticsService.trackScreen("Ana Sayfa", detail: "Menüden ayrıldı, ana sayfaya döndü");
    super.dispose();
  }

  void _listenToReviews() {
    _reviewsSub?.cancel();
    final List<String> validIds = [
      _currentRestaurant.id,
      if (_currentRestaurant.docId != null && _currentRestaurant.docId!.isNotEmpty) _currentRestaurant.docId!,
    ].where((id) => id.trim().isNotEmpty).toSet().toList();

    if (validIds.isEmpty) return;

    _reviewsSub = FirebaseFirestore.instance
        .collection('Yorumlar')
        .where(
          Filter.or(
            Filter('shopId', whereIn: validIds),
            Filter('shop_id', whereIn: validIds),
            Filter('restaurantId', whereIn: validIds),
          ),
        )
        .snapshots()
        .listen((snapshot) {
          if (!mounted) return;
          if (snapshot.docs.isNotEmpty) {
            double total = 0.0;
            int count = 0;
            for (var d in snapshot.docs) {
              final r = (d.data()['rating'] as num?)?.toDouble();
              if (r != null && r > 0) {
                total += r;
                count++;
              }
            }
            setState(() {
              _hasLiveReviews = true;
              _liveReviewCount = snapshot.docs.length;
              _liveAverageRating = count > 0 ? (total / count) : 0.0;
            });
          } else {
            setState(() {
              _hasLiveReviews = true;
              _liveReviewCount = 0;
              _liveAverageRating = 0.0;
            });
          }
        }, onError: (e) {
          debugPrint("Error listening to restaurant reviews: $e");
        });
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
                    menu: _currentRestaurant.menu.isNotEmpty ? _currentRestaurant.menu : (updated.menu.isNotEmpty ? updated.menu : widget.restaurant.menu),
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
                  menu: _currentRestaurant.menu.isNotEmpty ? _currentRestaurant.menu : (updated.menu.isNotEmpty ? updated.menu : widget.restaurant.menu),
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

    // Menuler koleksiyonunu da canlı dinle (Ürün kapatıldığında / stok bittiğinde / yeni ürün eklendiğinde anında güncellensin)
    final candidateIds = <String>{
      if (docId != null && docId.isNotEmpty) docId,
      if (_currentRestaurant.id.isNotEmpty) _currentRestaurant.id,
      if (_currentRestaurant.phone != null && _currentRestaurant.phone!.isNotEmpty) _currentRestaurant.phone!,
      if (_currentRestaurant.mugutId != null && _currentRestaurant.mugutId!.isNotEmpty) _currentRestaurant.mugutId!,
    };
    _menuSub?.cancel();
    final idList = candidateIds.where((e) => e.isNotEmpty).take(5).toList();
    if (idList.isEmpty) return;
    _menuSub = FirebaseFirestore.instance
        .collection('Menuler')
        .where(Filter.or(
          Filter('shop_id', whereIn: idList),
          Filter('shopId', whereIn: idList),
          Filter('restaurantId', whereIn: idList),
          Filter('phone', whereIn: idList),
          Filter('doc_id', whereIn: idList),
        ))
        .snapshots()
        .listen((snapshot) {
      if (!mounted) return;
      final matchingDocs = snapshot.docs.where((d) {
        final data = d.data();
        if (data['deleted'] == true) return false;
        final sId = (data['shop_id'] ?? data['shopId'] ?? data['restaurantId'] ?? data['phone'] ?? data['doc_id'] ?? '').toString();
        final pId = (data['phone'] ?? '').toString();
        final dId = (data['doc_id'] ?? '').toString();
        final rId = (data['restaurantId'] ?? '').toString();
        return candidateIds.contains(sId) || candidateIds.contains(pId) || candidateIds.contains(dId) || candidateIds.contains(rId);
      }).toList();

      if (matchingDocs.isNotEmpty) {
        final updatedMenu = matchingDocs.map((doc) {
          final data = doc.data();
          data['id'] = doc.id;
          final bool isAvail = data['isAvailable'] != false &&
              data['inStock'] != false &&
              (data['stock'] == null || (num.tryParse(data['stock'].toString()) ?? 1) > 0) &&
              (data['status'] ?? '').toString().toLowerCase().trim() != 'closed' &&
              (data['status'] ?? '').toString().toLowerCase().trim() != 'kapali' &&
              (data['status'] ?? '').toString().toLowerCase().trim() != 'kapalı' &&
              (data['status'] ?? '').toString().toLowerCase().trim() != 'yapyk';
          final int pStock = (data['stock'] as num?)?.toInt() ?? (int.tryParse(data['stock']?.toString() ?? '') ?? (isAvail ? 1 : 0));
          return Food(
            id: doc.id,
            name: (data['name'] ?? data['İsim'] ?? '').toString(),
            description: (data['description'] ?? data['Açıklama'] ?? '').toString(),
            price: (data['price'] as num?)?.toDouble() ?? (double.tryParse(data['Fiyat']?.toString() ?? '') ?? 0.0),
            imageUrl: (data['image_url'] ?? data['imageUrl'] ?? data['Resim'] ?? '').toString(),
            isCampaign: data['isCampaign'] == true || data['is_campaign'] == true,
            oldPrice: (data['oldPrice'] as num?)?.toDouble(),
            isDailyOffer: data['isDailyOffer'] == true,
            isGelsinExclusive: data['isGelsinExclusive'] == true || data['is_gelsin_exclusive'] == true || data['dineGelsinde'] == true,
            exclusiveApproved: data['exclusiveApproved'] == true || data['exclusive_approved'] == true || data['exclusiveStatus'] == 'approved',
            category: (data['category'] ?? data['kategori'] ?? data['Kategori'] ?? '').toString(),
            isAvailable: isAvail,
            inStock: isAvail,
            stock: pStock,
          );
        }).toList();

        setState(() {
          _currentRestaurant = _currentRestaurant.copyWith(menu: updatedMenu);
        });
      }
    }, onError: (e) {
      debugPrint("Error listening to Menuler for restaurant detail: $e");
    });
  }

  // Resim yükleme ve hata yönetimi fonksiyonu
  Widget _buildSmartImage(String url, {double? width, double? height}) {
    final cleanUrl = url.trim();
    if (cleanUrl.startsWith('http')) {
      if (kIsWeb) {
        return Image.network(
          cleanUrl,
          width: width,
          height: height,
          fit: BoxFit.cover,
          cacheWidth: 500,
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return Container(
              color: Colors.white,
              child: const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D3EBC)),
                ),
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) => Container(
            color: Colors.white,
            child: const Center(
              child: Icon(Icons.restaurant_rounded, color: Color(0xFFCBD5E1), size: 48),
            ),
          ),
        );
      }
      final cacheW = (width != null && width.isFinite) ? (width * 2).toInt().clamp(200, 1000) : 800;
      return CachedNetworkImage(
        imageUrl: cleanUrl,
        width: width,
        height: height,
        fit: BoxFit.cover,
        memCacheWidth: cacheW,
        placeholder: (context, url) => Container(
          color: Colors.white,
          child: const Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D3EBC)),
            ),
          ),
        ),
        errorWidget: (context, url, error) => Container(
          color: Colors.white,
          child: const Center(
            child: Icon(Icons.restaurant_rounded, color: Color(0xFFCBD5E1), size: 48),
          ),
        ),
      );
    } else if (cleanUrl.startsWith('assets/')) {
      return Image.asset(
        cleanUrl,
        width: width,
        height: height,
        fit: BoxFit.cover,
        cacheWidth: kIsWeb ? null : 800,
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFFF8FAFC),
          child: const Center(
            child: Icon(Icons.storefront_rounded, color: Color(0xFFCBD5E1), size: 48),
          ),
        ),
      );
    } else {
      return Container(
        width: width,
        height: height,
        color: const Color(0xFFF8FAFC),
        child: const Center(
          child: Icon(Icons.storefront_rounded, color: Color(0xFFCBD5E1), size: 48),
        ),
      );
    }
  }

  Widget _errorWidget(String message) {
    return Container(
      color: Colors.white,
      width: double.infinity,
      height: 100,
      child: const Center(
        child: Icon(Icons.restaurant_rounded, color: Color(0xFFCBD5E1), size: 40),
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
            expandedHeight: 175,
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
                        onPressed: () => AppNavigator.openCart(context),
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
                color: Colors.white,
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
                      final double effectiveFee = _currentRestaurant.getEffectiveDeliveryFee(userLat, userLng, userRegion: currentRegion, userDistrict: currentDistrict);
                      double displayMinOrder = activeZone != null ? activeZone.minOrder : _currentRestaurant.minOrderAmount;
                      String displayDeliveryTime = Restaurant.formatDeliveryTime(
                          activeZone != null && activeZone.deliveryTime.isNotEmpty
                              ? activeZone.deliveryTime 
                              : _currentRestaurant.deliveryTime,
                          langProvider.selectedLang);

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
                      final double effectiveRating = _hasLiveReviews
                          ? _liveAverageRating
                          : (double.tryParse(_currentRestaurant.rating) ?? 0.0);
                      final int effectiveReviewCount = _hasLiveReviews
                          ? _liveReviewCount
                          : _currentRestaurant.reviewCount;
                      final ratingStr = effectiveRating > 0
                          ? effectiveRating.toStringAsFixed(1)
                          : (_currentRestaurant.rating.isNotEmpty && _currentRestaurant.rating != "0" && _currentRestaurant.rating != "0.0" ? _currentRestaurant.rating : "0");

                      final bool canDeliver = _currentRestaurant.canDeliverTo(
                        userLat: userLat,
                        userLng: userLng,
                        userRegion: currentRegion,
                        userDistrict: currentDistrict,
                        userAddress: addressProvider.defaultAddress?.fullAddress,
                      );

                      return Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 1. Restaurant Name & Verified Badge
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: RichText(
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    text: TextSpan(
                                      children: [
                                        TextSpan(
                                          text: _currentRestaurant.name,
                                          style: const TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 22,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF1E0A45),
                                            letterSpacing: -0.4,
                                          ),
                                        ),
                                        if (mahalle.isNotEmpty && !_currentRestaurant.name.toLowerCase().contains(mahalle.toLowerCase()))
                                          TextSpan(
                                            text: " ($mahalle)",
                                            style: const TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 16,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF5D3EBC),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(Icons.verified_rounded, color: Color(0xFF3B82F6), size: 22),
                              ],
                            ),
                            if (!canDeliver) ...[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF2F2),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: const Color(0xFFFCA5A5)),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.location_off_rounded, color: Color(0xFFDC2626), size: 18),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        langProvider.selectedLang == 'RU'
                                            ? 'Ресторан не доставляет по вашему адресу'
                                            : 'Bu restoranyň saýlanan salga eltip berme hyzmaty ýok',
                                        style: GoogleFonts.nunito(
                                          color: const Color(0xFFB91C1C),
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),

                            // 2. Rating & Open/Close Status Row
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                // Rating Badge (Clickable to reviews) - Clean & Borderless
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
                                  borderRadius: BorderRadius.circular(20),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 18),
                                        const SizedBox(width: 4),
                                        Text(
                                          ratingStr,
                                          style: const TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 13,
                                            fontWeight: FontWeight.w900,
                                            color: Color(0xFF1F2937),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          "($effectiveReviewCount ${langProvider.selectedLang == 'RU' ? 'отзывов' : (langProvider.selectedLang == 'TR' ? 'değ.' : 'syn')})",
                                          style: const TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                        const SizedBox(width: 2),
                                        const Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFF94A3B8)),
                                      ],
                                    ),
                                  ),
                                ),

                                // Open/Closed Status - Clean & Borderless
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: _currentRestaurant.isOpen
                                              ? const Color(0xFF16A34A)
                                              : const Color(0xFFDC2626),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        _currentRestaurant.isOpen
                                            ? "${langProvider.selectedLang == 'RU' ? 'Открыто' : (langProvider.selectedLang == 'TR' ? 'Açık' : 'Açyk')} $hoursStr"
                                            : (langProvider.selectedLang == 'RU' ? 'Закрыто' : (langProvider.selectedLang == 'TR' ? 'Kapalı' : 'Ýapyk')),
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: _currentRestaurant.isOpen
                                              ? const Color(0xFF15803D)
                                              : const Color(0xFFDC2626),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 6),

                            // 4. Three Explanatory Cards (Tappable with TM / RU / TR / EN explanation sheet)
                            Builder(
                              builder: (context) {
                                final lang = langProvider.selectedLang;
                                final bool isRu = lang == 'RU';
                                final bool isTr = lang == 'TR';
                                final bool isEn = lang == 'EN';

                                final String timeLabel = isRu
                                    ? 'Среднее время'
                                    : (isTr ? 'Ortalama süre' : (isEn ? 'Avg. time' : 'Ortaça wagt'));
                                final String timeTitle = isRu
                                    ? 'Среднее время доставки'
                                    : (isTr
                                        ? 'Ortalama teslimat süresi'
                                        : (isEn ? 'Average delivery time' : 'Ortaça eltip berme wagty'));
                                final String timeDesc = isRu
                                    ? 'Среднее время приготовления заказа и доставки на ваш адрес: $displayDeliveryTime. Оно может немного меняться в зависимости от загруженности кухни и дорожной обстановки.'
                                    : (isTr
                                        ? 'Siparişinizin hazırlanıp adresinize ulaştırılana kadar geçen ortalama süre: $displayDeliveryTime. Hazırlık, mutfak yoğunluğu ve yol durumuna göre biraz değişebilir.'
                                        : (isEn
                                            ? 'Average preparation and delivery time to your address: $displayDeliveryTime. It may vary slightly depending on kitchen load and traffic.'
                                            : 'Sargydyňyz taýynlanyp, salgyňyza gowşurylýança geçýän ortaça wagt: $displayDeliveryTime. Taýynlyk, aşhananyň ýüklenişi we ýol ýagdaýyna görä biraz üýtgäp biler.'));

                                final bool isFreeDelivery = effectiveFee <= 0.0;
                                final String feeVal = isFreeDelivery ? '0 TMT' : '${effectiveFee.toStringAsFixed(0)} TMT';
                                final String feeLabel = isFreeDelivery
                                    ? (isRu ? 'Беспл. доставка' : (isTr ? 'Ücretsiz teslimat' : (isEn ? 'Free delivery' : 'Mugt eltip bermek')))
                                    : (isRu ? 'Доставка' : (isTr ? 'Teslimat' : (isEn ? 'Delivery' : 'Eltip bermek')));
                                final String feeTitle = isRu
                                    ? 'Стоимость доставки'
                                    : (isTr ? 'Teslimat ücreti' : (isEn ? 'Delivery fee' : 'Eltip bermek tölegi'));
                                final String feeDesc = isFreeDelivery
                                    ? (isRu
                                        ? 'Для выбранного вами адреса доставка из этого магазина бесплатная (0 TMT).'
                                        : (isTr
                                            ? 'Seçtiğiniz adres için bu mağazadan teslimat ücretsizdir (0 TMT).'
                                            : (isEn
                                                ? 'Delivery from this shop to your selected address is free (0 TMT).'
                                                : 'Bu dükandan saýlan salgyňyza eltip bermek hyzmaty mugt (0 TMT).')))
                                    : (isRu
                                        ? 'Стоимость доставки по выбранному вами адресу составляет $feeVal. Курьер доставит заказ прямо до вашей двери.'
                                        : (isTr
                                            ? 'Seçtiğiniz adres için teslimat ücreti $feeVal. Kurye siparişinizi doğrudan kapınıza getirir.'
                                            : (isEn
                                                ? 'Delivery fee for your selected address is $feeVal. The courier delivers straight to your door.'
                                                : 'Saýlan salgyňyz üçin eltip berme tölegi $feeVal. Kuryer sargydyňyzy göni gapyňyza çenli getirýär.')));

                                final bool noMinOrder = displayMinOrder <= 0.0;
                                final String minVal = noMinOrder
                                    ? (isRu ? 'Нет' : (isTr ? 'Yok' : (isEn ? 'None' : 'Ýok')))
                                    : '${displayMinOrder.toStringAsFixed(0)} TMT';
                                final String minLabel = noMinOrder
                                    ? (isRu ? 'Без ограничений' : (isTr ? 'Sınırlama yok' : (isEn ? 'No minimum' : 'Çäklendirme ýok')))
                                    : (isRu ? 'Мин. заказ' : (isTr ? 'Min. sipariş' : (isEn ? 'Min. order' : 'Min. sargyt')));
                                final String minTitle = isRu
                                    ? 'Минимальная сумма заказа'
                                    : (isTr ? 'Minimum sipariş tutarı' : (isEn ? 'Minimum order amount' : 'Iň az sargyt möçberi'));
                                final String minDesc = noMinOrder
                                    ? (isRu
                                        ? 'В этом магазине нет минимального ограничения — вы можете оформить заказ на любую сумму.'
                                        : (isTr
                                            ? 'Bu mağazada minimum sipariş sınırı yoktur — istediğiniz tutarda sipariş verebilirsiniz.'
                                            : (isEn
                                                ? 'There is no minimum order limit in this shop — you can order any amount.'
                                                : 'Bu dükanda iň az sargyt çägi ýok — islän möçberiňizde sargyt edip bilersiňiz.')))
                                    : (isRu
                                        ? 'Чтобы оформить заказ в этом магазине, сумма вашей корзины должна составлять не менее $minVal.'
                                        : (isTr
                                            ? 'Bu mağazadan sipariş verebilmek için sepet tutarınızın en az $minVal olması gerekir.'
                                            : (isEn
                                                ? 'To place an order from this shop, your cart total must be at least $minVal.'
                                                : 'Bu dükandan sargyt berip bilmek üçin sebediňiziň jemi azyndan $minVal bolmaly.')));

                                return Row(
                                  children: [
                                    Expanded(
                                      child: _buildExplanatoryStatCard(
                                        icon: Icons.access_time_rounded,
                                        value: displayDeliveryTime,
                                        label: timeLabel,
                                        onTap: () => _showStatInfoSheet(
                                          context,
                                          icon: Icons.access_time_rounded,
                                          title: timeTitle,
                                          valueText: displayDeliveryTime,
                                          description: timeDesc,
                                          lang: lang,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 7),
                                    Expanded(
                                      child: _buildExplanatoryStatCard(
                                        icon: Icons.delivery_dining_rounded,
                                        value: feeVal,
                                        label: feeLabel,
                                        onTap: () => _showStatInfoSheet(
                                          context,
                                          icon: Icons.delivery_dining_rounded,
                                          title: feeTitle,
                                          valueText: feeVal,
                                          description: feeDesc,
                                          lang: lang,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 7),
                                    Expanded(
                                      child: _buildExplanatoryStatCard(
                                        icon: Icons.inventory_2_outlined,
                                        value: minVal,
                                        label: minLabel,
                                        onTap: () => _showStatInfoSheet(
                                          context,
                                          icon: Icons.inventory_2_outlined,
                                          title: minTitle,
                                          valueText: minVal,
                                          description: minDesc,
                                          lang: lang,
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 6),

                            // 5. Payment & Guarantee Bar
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF7F5FC),
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(color: const Color(0xFFEDE8F8), width: 1.0),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.credit_card_rounded, size: 15, color: Color(0xFF5D3EBC)),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      langProvider.selectedLang == 'RU'
                                          ? "Оплата наличными или картой"
                                          : (langProvider.selectedLang == 'TR' ? "Nakit veya Kartla ödeme" : "Nagt ýa-da Kartly töleg"),
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF1E0A45),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Container(
                                    height: 14,
                                    width: 1,
                                    color: const Color(0xFFCBD5E1),
                                    margin: const EdgeInsets.symmetric(horizontal: 8),
                                  ),
                                  const Icon(Icons.verified_outlined, size: 14, color: Color(0xFF5D3EBC)),
                                  const SizedBox(width: 4),
                                  Text(
                                    langProvider.selectedLang == 'RU'
                                        ? "Гарантия 100%"
                                        : (langProvider.selectedLang == 'TR' ? "Gelsin Garantisi %100" : "Gelsin Kepilligi 100%"),
                                    style: const TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF1E0A45),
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
                  // Review Section (restored above special offer & menus)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
                    child: ReviewSection(
                      restaurantId: _currentRestaurant.id,
                      docId: _currentRestaurant.docId,
                      restaurantName: _currentRestaurant.name,
                    ),
                  ),

                  // Restoran Aksiýasy & Ýörite Teklip
                  _buildUnderReviewsCampaigns(langProvider),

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
                      String displayDeliveryTime = Restaurant.formatDeliveryTime(
                          activeZone != null && activeZone.deliveryTime.isNotEmpty
                              ? activeZone.deliveryTime 
                              : _currentRestaurant.deliveryTime,
                          langProvider.selectedLang);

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

                      // Her kategori içinde açık ürünler başta, tükenen/kapalı ürünler sonda yer alsın
                      for (var key in groupedFoods.keys) {
                        groupedFoods[key]!.sort((a, b) {
                          final aAvail = a.isAvailable && a.inStock;
                          final bAvail = b.isAvailable && b.inStock;
                          if (aAvail && !bAvail) return -1;
                          if (!aAvail && bAvail) return 1;
                          return 0;
                        });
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
                  Builder(
                    builder: (context) {
                      final cart = context.watch<CartProvider>();
                      final hasForThisShop = _hasCartItemsForThisRestaurant(cart);
                      return SizedBox(height: hasForThisShop ? 124 : 28);
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomCheckoutBar(context, langProvider),
    );
  }

  bool _hasCartItemsForThisRestaurant(CartProvider cart) {
    if (cart.items.isEmpty) return false;
    return cart.restaurantId == _currentRestaurant.id ||
        (_currentRestaurant.docId != null && cart.restaurantId == _currentRestaurant.docId);
  }

  Widget _buildBottomCheckoutBar(BuildContext context, LanguageProvider langProvider) {
    return Consumer<CartProvider>(
      builder: (context, cart, child) {
        if (!_hasCartItemsForThisRestaurant(cart)) {
          return const SizedBox.shrink();
        }
        final totalCount = cart.items.fold<int>(0, (acc, item) => acc + item.quantity);
        final hasItems = cart.items.isNotEmpty;
        final buttonLabel = langProvider.selectedLang == 'RU'
            ? "Оформить заказ"
            : (langProvider.selectedLang == 'TR' ? "Siparişi Tamamla" : "Sargydy tassykla");
        final totalLabel = langProvider.selectedLang == 'RU'
            ? "Итого"
            : (langProvider.selectedLang == 'TR' ? "Toplam" : "Jemi");

        final double offerDiscount = _currentRestaurant.calculateOfferDiscount(cart.totalPrice);
        final double finalBottomPrice = (cart.totalPrice - offerDiscount).clamp(0.0, double.infinity);

        final mq = MediaQuery.of(context);
        final double systemBottom = [
          mq.padding.bottom,
          mq.viewPadding.bottom,
        ].fold<double>(0.0, (prev, elem) => elem > prev ? elem : prev);
        final double bottomPad = systemBottom > 0 ? (systemBottom + 24.0) : 34.0;

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, -4),
              ),
            ],
            border: const Border(
              top: BorderSide(color: Color(0xFFF1F5F9), width: 1),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 10, 16, bottomPad),
            child: Row(
                children: [
                  // Cart Info
                  InkWell(
                    onTap: () => AppNavigator.openCart(context),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      child: Row(
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: hasItems
                                      ? const Color(0xFF5D3EBC).withValues(alpha: 0.1)
                                      : const Color(0xFFF3F4F6),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.shopping_bag_outlined,
                                  color: hasItems ? const Color(0xFF5D3EBC) : const Color(0xFF9CA3AF),
                                  size: 22,
                                ),
                              ),
                              if (totalCount > 0)
                                Positioned(
                                  top: -4,
                                  right: -4,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFD500),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: Colors.white, width: 1.5),
                                    ),
                                    constraints: const BoxConstraints(minWidth: 18),
                                    child: Text(
                                      totalCount.toString(),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF130A2A),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(width: 10),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                totalLabel,
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF6B7280),
                                ),
                              ),
                              if (offerDiscount > 0) ...[
                                Row(
                                  children: [
                                    Text(
                                      "${cart.totalPrice.toStringAsFixed(2)} TMT",
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF9CA3AF),
                                        decoration: TextDecoration.lineThrough,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF10B981).withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        "-${offerDiscount.toStringAsFixed(0)} TMT",
                                        style: const TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF059669),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              Text(
                                hasItems
                                    ? "${finalBottomPrice.toStringAsFixed(2)} TMT"
                                    : "0.00 TMT",
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: hasItems ? const Color(0xFF5D3EBC) : const Color(0xFF9CA3AF),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  // Sargydy tamamla Button
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () {
                          if (!hasItems) {
                            ScaffoldMessenger.of(context).hideCurrentSnackBar();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  langProvider.selectedLang == 'RU'
                                      ? 'Пожалуйста, сначала добавьте блюдо в корзину!'
                                      : (langProvider.selectedLang == 'TR'
                                          ? 'Lütfen önce sepete bir ürün ekleyin!'
                                          : 'Ilki bilen sebediňize tagam goşuň!'),
                                ),
                                behavior: SnackBarBehavior.floating,
                                duration: const Duration(seconds: 2),
                              ),
                            );
                            return;
                          }
                          AppNavigator.openCart(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: hasItems ? const Color(0xFFFFD500) : const Color(0xFFF3F4F6),
                          foregroundColor: hasItems ? const Color(0xFF130A2A) : const Color(0xFF9CA3AF),
                          elevation: hasItems ? 2 : 0,
                          shadowColor: hasItems ? const Color(0xFFFFD500).withValues(alpha: 0.4) : Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                buttonLabel,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.nunito(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.2,
                                  color: hasItems ? const Color(0xFF130A2A) : const Color(0xFF9CA3AF),
                                  height: 1.15,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                              color: hasItems ? const Color(0xFF130A2A) : const Color(0xFF9CA3AF),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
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
              onTap: () {
                setState(() => _selectedCategoryKey = 'all');
                AnalyticsService.trackScreen(
                  "${_currentRestaurant.name} (Tüm Menü)",
                  detail: "${_currentRestaurant.name} > Tüm menüyü inceliyor",
                  restaurantName: _currentRestaurant.name,
                  restaurantId: _currentRestaurant.id,
                );
              },
            ),
            ...availableCategories.map((cat) {
              final isSelected = _selectedCategoryKey == cat.key;
              return _buildCategoryTab(
                isSelected: isSelected,
                label: cat.getTitle(langProvider.selectedLang),
                onTap: () {
                  setState(() => _selectedCategoryKey = cat.key);
                  final catTitle = cat.getTitle(langProvider.selectedLang);
                  AnalyticsService.trackScreen(
                    "${_currentRestaurant.name} ($catTitle)",
                    detail: "${_currentRestaurant.name} > $catTitle kategorisini inceliyor",
                    restaurantName: _currentRestaurant.name,
                    restaurantId: _currentRestaurant.id,
                  );
                },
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
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                    color: isSelected ? const Color(0xFF5D3EBC) : const Color(0xFF1E293B),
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
                deliveryFee: _currentRestaurant.deliveryFee,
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
                  deliveryFee: _currentRestaurant.deliveryFee,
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

  Widget _buildUnderReviewsCampaigns(LanguageProvider langProvider) {
    final bool hasSpecialOffer = _currentRestaurant.specialOfferActive &&
        (_currentRestaurant.specialOfferText?.isNotEmpty ?? false);

    if (!hasSpecialOffer) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
      child: _buildCampaignBannerCard(
        title: langProvider.selectedLang == 'RU'
            ? 'Специальное предложение'
            : (langProvider.selectedLang == 'TR' ? 'Özel Teklif' : 'Ýörite Teklip'),
        badge: '${_currentRestaurant.parsedSpecialOfferMinAmount.toStringAsFixed(0)} TMT+',
        description: _currentRestaurant.specialOfferText!,
        icon: Icons.card_giftcard_rounded,
      ),
    );
  }

  Widget _buildCampaignBannerCard({
    required String title,
    required String badge,
    required String description,
    required IconData icon,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFE5E7EB),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFFAF5FF),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE9D5FF), width: 1),
            ),
            child: Icon(
              icon,
              color: const Color(0xFF7C3AED),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: Color(0xFF130A2A),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFE6FBF2), Color(0xFFD1FAE5)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: const Color(0xFF10B981).withValues(alpha: 0.4),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF10B981).withValues(alpha: 0.12),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.bolt_rounded, size: 11, color: Color(0xFF047857)),
                          const SizedBox(width: 2),
                          Text(
                            badge,
                            style: GoogleFonts.nunito(
                              fontWeight: FontWeight.w900,
                              fontSize: 10.5,
                              color: const Color(0xFF047857),
                              letterSpacing: -0.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                    color: Color(0xFF4B5563),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExplanatoryStatCard({
    required IconData icon,
    required String value,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: const Color(0xFFF7F5FC),
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: const Color(0xFFEDE8F8), width: 1.0),
          ),
          child: Column(
            children: [
              Icon(icon, color: const Color(0xFF5D3EBC), size: 15),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E0A45),
                ),
              ),
              const SizedBox(height: 1),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 9.5,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showStatInfoSheet(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String valueText,
    required String description,
    required String lang,
  }) {
    final String closeLabel = lang == 'RU'
        ? 'Понятно'
        : (lang == 'TR' ? 'Anladım' : (lang == 'EN' ? 'Got it' : 'Düşnükli'));

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3E8FF),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(icon, color: const Color(0xFF5D3EBC), size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: GoogleFonts.nunito(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF1E0A45),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF7F5FC),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFFEDE8F8)),
                            ),
                            child: Text(
                              valueText,
                              style: GoogleFonts.nunito(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF5D3EBC),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Text(
                    description,
                    style: GoogleFonts.nunito(
                      fontSize: 13.5,
                      height: 1.45,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF334155),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5D3EBC),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(
                    closeLabel,
                    style: GoogleFonts.nunito(fontSize: 14.5, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
