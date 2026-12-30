import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/providers/cart_provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/address_provider.dart';
import 'package:mugut_gelsin/providers/region_provider.dart';
import 'package:mugut_gelsin/services/api_service.dart';
import 'package:mugut_gelsin/widgets/cart_dialogs.dart';
import 'package:mugut_gelsin/pages/cart/cart_page.dart';
import 'package:mugut_gelsin/pages/restaurant/food_detail_page.dart';
import 'package:mugut_gelsin/utils/distance_helper.dart';

class MarketCategoryItem {
  final String id;
  final String emoji;
  final String assetPath;
  final String nameTm;
  final String nameRu;
  final String nameTr;
  final Color bgColor;
  final Color iconBgColor;
  final Color accentColor;
  final List<String> keywords;

  const MarketCategoryItem({
    required this.id,
    required this.emoji,
    required this.assetPath,
    required this.nameTm,
    required this.nameRu,
    required this.nameTr,
    required this.bgColor,
    required this.iconBgColor,
    required this.accentColor,
    required this.keywords,
  });
}

class GelsinMarketPage extends StatefulWidget {
  final Restaurant? initialMarket;
  const GelsinMarketPage({super.key, this.initialMarket});

  @override
  State<GelsinMarketPage> createState() => _GelsinMarketPageState();
}

class _GelsinMarketPageState extends State<GelsinMarketPage> {
  static const Set<String> defaultKnownMarketIds = {
    '+99364527845',
    'mugut_1590',
    '+99364550001',
    'gelsin_market',
  };

  Restaurant? _market;
  List<Food> _products = [];
  bool _isLoading = true;
  String? _selectedCategory; // null = Ähli kategoriýalar syny (kategoriýalar sahypasy ilki çykar)
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _featuredScrollController = ScrollController();
  Timer? _featuredAutoTimer;
  bool _userTouchingFeatured = false;
  StreamSubscription? _menuSub;
  StreamSubscription? _shopSub;
  final Set<String> _marketShopIds = Set.from(defaultKnownMarketIds);

  static const List<MarketCategoryItem> _marketCategories = [
    MarketCategoryItem(
      id: 'Miwe & Gök önüm',
      emoji: '🍎',
      assetPath: 'assets/images/market_categories/mkt_01_fruits.png',
      nameTm: 'Miwe & Gök önüm',
      nameRu: 'Овощи и фрукты',
      nameTr: 'Meyve & Sebze',
      bgColor: Color(0xFFFEF2F2),
      iconBgColor: Color(0xFFFEE2E2),
      accentColor: Color(0xFFDC2626),
      keywords: ['miwe', 'gök', 'gok', 'sebze', 'meyve', 'pomidor', 'pamidor', 'hyýar', 'hiyar', 'käşir', 'kasir', 'alma', 'banan', 'pyrtykal', 'üzüm', 'kartoşka', 'sogan', 'limon', 'garpyz', 'gawun', 'badamjan', 'burç', 'yeşillik'],
    ),
    MarketCategoryItem(
      id: 'Süýt & Ertirlik',
      emoji: '🥛',
      assetPath: 'assets/images/market_categories/mkt_02_dairy.png',
      nameTm: 'Süýt & Ertirlik',
      nameRu: 'Молочка и завтрак',
      nameTr: 'Süt & Kahvaltılık',
      bgColor: Color(0xFFEFF6FF),
      iconBgColor: Color(0xFFDBEAFE),
      accentColor: Color(0xFF2563EB),
      keywords: ['süýt', 'sut', 'ertirlik', 'peýnir', 'peynir', 'mesge', 'gaýmak', 'gaymak', 'ýumurtga', 'yumurtga', 'dorog', 'tvorog', 'aýran', 'ayran', 'ýogurt', 'yogurt', 'kefir'],
    ),
    MarketCategoryItem(
      id: 'Çörek & Unaş',
      emoji: '🍞',
      assetPath: 'assets/images/market_categories/mkt_03_bakery.png',
      nameTm: 'Çörek & Unaş',
      nameRu: 'Хлеб и выпечка',
      nameTr: 'Ekmek & Fırın',
      bgColor: Color(0xFFFFFBEB),
      iconBgColor: Color(0xFFFEF3C7),
      accentColor: Color(0xFFD97706),
      keywords: ['çörek', 'corek', 'ekmek', 'unaş', 'unas', 'tamdyr', 'bäşbarmak', 'lavash', 'lawas', 'bulka', 'pirožki', 'somsa', 'börek', 'un'],
    ),
    MarketCategoryItem(
      id: 'Içgiler & Suw',
      emoji: '🥤',
      assetPath: 'assets/images/market_categories/mkt_04_drinks.png',
      nameTm: 'Içgiler & Suw',
      nameRu: 'Напитки и вода',
      nameTr: 'İçecek & Su',
      bgColor: Color(0xFFECFEFF),
      iconBgColor: Color(0xFFCFFAFE),
      accentColor: Color(0xFF0891B2),
      keywords: ['içgi', 'icgi', 'suw', 'su', 'kola', 'cola', 'fanta', 'sprite', 'pepsi', 'sok', 'şire', 'sire', 'çay', 'cay', 'kofe', 'energetik', 'akdaş', 'arçalyk'],
    ),
    MarketCategoryItem(
      id: 'Süýjülik',
      emoji: '🥨',
      assetPath: 'assets/images/market_categories/mkt_05_sweets.png',
      nameTm: 'Süýjülik & Çipsi',
      nameRu: 'Сладости и снеки',
      nameTr: 'Atıştırmalık & Tatlı',
      bgColor: Color(0xFFFDF4FF),
      iconBgColor: Color(0xFFF5D0FE),
      accentColor: Color(0xFFC026D3),
      keywords: ['süýji', 'suyji', 'süýjülik', 'şokolad', 'sokolad', 'çipsi', 'cips', 'biskwit', 'pecenye', 'waflik', 'konfet', 'kakadylan', 'hoňk'],
    ),
    MarketCategoryItem(
      id: 'Ýaglar & Konserwa',
      emoji: '🥫',
      assetPath: 'assets/images/market_categories/mkt_06_oils.png',
      nameTm: 'Ýaglar & Konserwa',
      nameRu: 'Бакалея и масла',
      nameTr: 'Yağ & Konserve',
      bgColor: Color(0xFFFFF7ED),
      iconBgColor: Color(0xFFFFEDD5),
      accentColor: Color(0xFFEA580C),
      keywords: ['ýag', 'yag', 'maslo', 'konserwa', 'balyk', 'tomat', 'makarna', 'makaron', 'tüwi', 'tuwi', 'greçka', 'nohut', 'merjimek', 'duz', 'şeker'],
    ),
    MarketCategoryItem(
      id: 'Et & Towuk',
      emoji: '🥩',
      assetPath: 'assets/images/market_categories/mkt_07_meat.png',
      nameTm: 'Et & Towuk',
      nameRu: 'Мясо и птица',
      nameTr: 'Et & Tavuk',
      bgColor: Color(0xFFFEF2F2),
      iconBgColor: Color(0xFFFEE2E2),
      accentColor: Color(0xFFB91C1C),
      keywords: ['et', 'towuk', 'tavuk', 'şaşlyk', 'saslyk', 'farş', 'fars', 'sosiska', 'kolbasa'],
    ),
    MarketCategoryItem(
      id: 'Arassalaýyş',
      emoji: '🧼',
      assetPath: 'assets/images/market_categories/mkt_08_cleaning.png',
      nameTm: 'Arassalaýyş & Idek',
      nameRu: 'Бытовая химия',
      nameTr: 'Temizlik & Bakım',
      bgColor: Color(0xFFF0FDF4),
      iconBgColor: Color(0xFFDCFCE7),
      accentColor: Color(0xFF16A34A),
      keywords: ['arassalaýyş', 'sabyn', 'sampun', 'şampun', 'poroşok', 'gel', 'pakedi', 'salfetka', 'tualet', 'derman', 'himiýa'],
    ),
    MarketCategoryItem(
      id: 'Çaga önümleri',
      emoji: '👶',
      assetPath: 'assets/images/market_categories/mkt_09_baby.png',
      nameTm: 'Çaga önümleri',
      nameRu: 'Детские товары',
      nameTr: 'Bebek Ürünleri',
      bgColor: Color(0xFFFDF2F8),
      iconBgColor: Color(0xFFFCE7F3),
      accentColor: Color(0xFFDB2777),
      keywords: ['çaga', 'caga', 'pampers', 'podguznik', 'çaga iýmiti', 'emzik', 'bütilka'],
    ),
    MarketCategoryItem(
      id: 'Öý haýwanlary',
      emoji: '🐱',
      assetPath: 'assets/images/market_categories/mkt_10_pet.png',
      nameTm: 'Öý haýwanlary',
      nameRu: 'Зоотовары',
      nameTr: 'Evcil Hayvan',
      bgColor: Color(0xFFF5F3FF),
      iconBgColor: Color(0xFFEDE9FE),
      accentColor: Color(0xFF6D28D9),
      keywords: ['pişik', 'pisik', 'it', 'iým', 'korm', 'wiskas', 'pedigree'],
    ),
    MarketCategoryItem(
      id: 'Doňdurma',
      emoji: '🍦',
      assetPath: 'assets/images/market_categories/mkt_11_icecream.png',
      nameTm: 'Doňdurma & Buz',
      nameRu: 'Мороженое и лёд',
      nameTr: 'Dondurma & Buz',
      bgColor: Color(0xFFF0F9FF),
      iconBgColor: Color(0xFFE0F2FE),
      accentColor: Color(0xFF0284C7),
      keywords: ['doňdurma', 'dondurma', 'eskimo', 'plombir', 'buz', 'morozhenoe'],
    ),
    MarketCategoryItem(
      id: 'Çay & Kofe',
      emoji: '☕',
      assetPath: 'assets/images/market_categories/mkt_12_teacoffee.png',
      nameTm: 'Çay & Kofe',
      nameRu: 'Чай и кофе',
      nameTr: 'Çay & Kahve',
      bgColor: Color(0xFFECFDF5),
      iconBgColor: Color(0xFFD1FAE5),
      accentColor: Color(0xFF059669),
      keywords: ['çay', 'cay', 'kofe', 'kofe däne', 'nescafe', 'jakobs', 'greenfield', 'lipton', 'türk kofe', 'kapuçino'],
    ),
    MarketCategoryItem(
      id: 'Däne & Bakalýa',
      emoji: '🌾',
      assetPath: 'assets/images/market_categories/mkt_13_grains.png',
      nameTm: 'Däne & Bakalýa',
      nameRu: 'Крупы и бакалея',
      nameTr: 'Bakliyat & Tahıl',
      bgColor: Color(0xFFF7FEE7),
      iconBgColor: Color(0xFFECFCCB),
      accentColor: Color(0xFF65A30D),
      keywords: ['tüwi', 'tuwi', 'pirinç', 'greçka', 'makaron', 'pasta', 'nohut', 'merjimek', 'bulgur', 'fasulýa', 'un', 'şeker'],
    ),
    MarketCategoryItem(
      id: 'Şahsy Idek',
      emoji: '💄',
      assetPath: 'assets/images/market_categories/mkt_14_personalcare.png',
      nameTm: 'Şahsy Idek',
      nameRu: 'Уход и косметика',
      nameTr: 'Kişisel Bakım',
      bgColor: Color(0xFFFDF2F8),
      iconBgColor: Color(0xFFFCE7F3),
      accentColor: Color(0xFFBE185D),
      keywords: ['krem', 'diş', 'şampun', 'balzam', 'dezodorant', 'sabyn', 'duş geli', 'antiseptik', 'losýon'],
    ),
    MarketCategoryItem(
      id: 'Öý & Aşhana',
      emoji: '🍽️',
      assetPath: 'assets/images/market_categories/mkt_15_kitchen.png',
      nameTm: 'Öý & Aşhana',
      nameRu: 'Дом и посуда',
      nameTr: 'Ev & Mutfak',
      bgColor: Color(0xFFF1F5F9),
      iconBgColor: Color(0xFFE2E8F0),
      accentColor: Color(0xFF334155),
      keywords: ['tabak', 'çemçe', 'çäşka', 'pyçak', 'folga', 'kagyz', 'gubka', 'gap-gaç', 'aşhana', 'termos'],
    ),
    MarketCategoryItem(
      id: 'Konselýariýa',
      emoji: '✏️',
      assetPath: 'assets/images/market_categories/mkt_16_stationery.png',
      nameTm: 'Konselýariýa',
      nameRu: 'Канцтовары',
      nameTr: 'Kırtasiye',
      bgColor: Color(0xFFEFF6FF),
      iconBgColor: Color(0xFFDBEAFE),
      accentColor: Color(0xFF1D4ED8),
      keywords: ['ruçka', 'depder', 'kagyz', 'galam', 'pozguç', 'skotç', 'ofis', 'fayl', 'düwme'],
    ),
    MarketCategoryItem(
      id: 'Souslar & Baharlar',
      emoji: '🧂',
      assetPath: 'assets/images/market_categories/mkt_17_sauces.png',
      nameTm: 'Souslar & Baharlar',
      nameRu: 'Соусы и специи',
      nameTr: 'Sos & Baharat',
      bgColor: Color(0xFFFEF2F2),
      iconBgColor: Color(0xFFFEE2E2),
      accentColor: Color(0xFFE11D48),
      keywords: ['sous', 'sos', 'keçup', 'ketchup', 'maýonez', 'mayonez', 'gorçisa', 'burç', 'bahar', 'duz', 'priprawa', 'sirke'],
    ),
    MarketCategoryItem(
      id: 'Taýyn & Pelmen',
      emoji: '🥟',
      assetPath: 'assets/images/categories/cat_manty_cutout.png',
      nameTm: 'Taýyn & Pelmen',
      nameRu: 'Пельмени и заморозка',
      nameTr: 'Mantı & Dondurulmuş',
      bgColor: Color(0xFFF0F9FF),
      iconBgColor: Color(0xFFE0F2FE),
      accentColor: Color(0xFF0369A1),
      keywords: ['pelmen', 'manty', 'börek', 'naggets', 'fri', 'kolbasa', 'kotlet', 'doňdurylan', 'ýarym taýyn'],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _market = widget.initialMarket;
    _initMarketData();
    _startFeaturedAutoSlide();
  }

  void _startFeaturedAutoSlide() {
    _featuredAutoTimer?.cancel();
    _featuredAutoTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || _userTouchingFeatured || !_featuredScrollController.hasClients) return;
      final maxScroll = _featuredScrollController.position.maxScrollExtent;
      if (maxScroll <= 0) return;
      final nextOffset = _featuredScrollController.offset + 150.0;
      if (nextOffset >= maxScroll - 8) {
        _featuredScrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeOutCubic,
        );
      } else {
        _featuredScrollController.animateTo(
          nextOffset,
          duration: const Duration(milliseconds: 550),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _featuredAutoTimer?.cancel();
    _featuredScrollController.dispose();
    _menuSub?.cancel();
    _shopSub?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initMarketData() async {
    // 1. Dükkan bilgilerini ve Market ID'lerini Firestore'dan dinamik çek
    try {
      final initialDocId = widget.initialMarket?.docId;
      if (initialDocId != null && initialDocId.isNotEmpty) {
        _shopSub = FirebaseFirestore.instance
            .collection('Dukkanlar')
            .doc(initialDocId)
            .snapshots()
            .listen((doc) {
          if (!doc.exists || doc.data() == null) return;
          final data = doc.data()!;
          final phone = (data['phone'] ?? '').toString();
          final mugutId = (data['mugut_id'] ?? data['id'] ?? '').toString();
          _marketShopIds.add(doc.id);
          if (phone.isNotEmpty) _marketShopIds.add(phone);
          if (mugutId.isNotEmpty) _marketShopIds.add(mugutId);

          final mapped = ApiService().mapFirestoreToRestaurant(data, doc.id);
          if (mounted) {
            setState(() {
              _market = mapped.deliveryZones.isEmpty &&
                      widget.initialMarket!.deliveryZones.isNotEmpty
                  ? mapped.copyWith(
                      deliveryZones: widget.initialMarket!.deliveryZones)
                  : mapped;
            });
          }
        });
      } else {
        _shopSub = FirebaseFirestore.instance
            .collection('Dukkanlar')
            .where('businessType', isEqualTo: 'market')
            .snapshots()
            .listen((snap) {
          for (var doc in snap.docs) {
            final data = doc.data();
            final bType = (data['businessType'] ?? '').toString().toLowerCase();
            final cType = (data['cuisineType'] ?? '').toString().toLowerCase();
            final name =
                (data['restaurantName'] ?? data['name'] ?? '').toString().toLowerCase();
            final phone = (data['phone'] ?? '').toString();
            final mugutId = (data['mugut_id'] ?? data['id'] ?? '').toString();

            final isMkt = bType == 'market' ||
                cType.contains('market') ||
                name.contains('market') ||
                defaultKnownMarketIds.contains(doc.id) ||
                defaultKnownMarketIds.contains(phone) ||
                defaultKnownMarketIds.contains(mugutId);

            if (isMkt) {
              _marketShopIds.add(doc.id);
              if (phone.isNotEmpty) _marketShopIds.add(phone);
              if (mugutId.isNotEmpty) _marketShopIds.add(mugutId);

              if (widget.initialMarket != null) {
                if (doc.id == widget.initialMarket!.id ||
                    doc.id == widget.initialMarket!.docId ||
                    (phone.isNotEmpty && phone == widget.initialMarket!.phone) ||
                    (mugutId.isNotEmpty && mugutId == widget.initialMarket!.mugutId)) {
                  final mapped = ApiService().mapFirestoreToRestaurant(data, doc.id);
                  if (mounted) {
                    setState(() {
                      _market = mapped.deliveryZones.isEmpty &&
                              widget.initialMarket!.deliveryZones.isNotEmpty
                          ? mapped.copyWith(
                              deliveryZones: widget.initialMarket!.deliveryZones)
                          : mapped;
                    });
                  }
                }
              } else {
                final hasOffer = data['specialOfferActive'] == true;
                final isKnownPrimary = defaultKnownMarketIds.contains(doc.id) ||
                    defaultKnownMarketIds.contains(phone) ||
                    defaultKnownMarketIds.contains(mugutId);

                if (_market == null ||
                    _market!.name.isEmpty ||
                    hasOffer ||
                    (isKnownPrimary && !_market!.specialOfferActive)) {
                  final mapped = ApiService().mapFirestoreToRestaurant(data, doc.id);
                  if (mounted) {
                    setState(() {
                      _market = mapped;
                    });
                  }
                }
              }
            }
          }
        });
      }
    } catch (e) {
      debugPrint('Market shop listener error: $e');
    }

    _market ??= Restaurant(
      id: '+99364527845',
      docId: '+99364527845',
      name: 'Gelsin Market',
      imageUrl: 'https://images.unsplash.com/photo-1542838132-92c53300491e?w=800',
      rating: '5.0',
      deliveryTime: '15-20 min',
      category: 'Market',
      minOrderAmount: 30.0,
      deliveryFee: 5.0,
      isOpen: true,
      menu: [],
      businessType: 'market',
    );

    // 2. Firestore Menuler koleksiyonunu dinle (Seçilen Markete Ait Gerçek Ürünler)
    try {
      final Set<String> targetStoreIds = {};
      if (_market != null) {
        targetStoreIds.add(_market!.id);
        targetStoreIds.add(_market!.id.replaceAll('+', ''));
        if (_market!.docId != null && _market!.docId!.isNotEmpty) {
          targetStoreIds.add(_market!.docId!);
          targetStoreIds.add(_market!.docId!.replaceAll('+', ''));
        }
        if (_market!.id.contains('64527845') || _market!.docId?.contains('64527845') == true) {
          targetStoreIds.add('+99364527845');
          targetStoreIds.add('mugut_1590');
        }
        if (_market!.id.contains('64550001') || _market!.docId?.contains('64550001') == true) {
          targetStoreIds.add('+99364550001');
          targetStoreIds.add('gelsin_market');
        }
      } else {
        targetStoreIds.addAll(_marketShopIds);
      }

      final storeIdList =
          targetStoreIds.where((e) => e.isNotEmpty).take(30).toList();
      _menuSub = (storeIdList.isNotEmpty
              ? FirebaseFirestore.instance
                  .collection('Menuler')
                  .where('shop_id', whereIn: storeIdList)
                  .snapshots()
              : FirebaseFirestore.instance
                  .collection('Menuler')
                  .where('deleted', isEqualTo: false)
                  .snapshots())
          .listen((snapshot) {
        final List<Food> firestoreFoods = [];
        for (var doc in snapshot.docs) {
          final data = doc.data();
          if (data['deleted'] == true) continue;
          final String shopId = data['shop_id']?.toString() ?? '';

          final bool isThisMarketItem = targetStoreIds.contains(shopId);

          if (isThisMarketItem) {
            double parsedPrice = 0.0;
            if (data['price'] != null) {
              parsedPrice = double.tryParse(data['price'].toString()) ?? 0.0;
            } else if (data['Fiyat'] != null) {
              parsedPrice = double.tryParse(data['Fiyat'].toString()) ?? 0.0;
            }

            final String img = data['image_url'] ??
                data['imageUrl'] ??
                data['Resim'] ??
                '';

            final bool isAvail = data['isAvailable'] != false &&
                data['inStock'] != false &&
                data['status']?.toString().toLowerCase() != 'closed';

            firestoreFoods.add(Food(
              id: doc.id,
              name: data['name'] ?? data['İsim'] ?? 'Market Önümi',
              description: data['description'] ?? data['Açıklama'] ?? '',
              price: parsedPrice,
              imageUrl: img,
              isCampaign: data['isCampaign'] == true || data['is_campaign'] == true,
              oldPrice: double.tryParse(data['oldPrice']?.toString() ?? data['old_price']?.toString() ?? ''),
              isDailyOffer: data['isDailyOffer'] == true,
              isFeatured: data['isFeatured'] == true || data['is_featured'] == true,
              isGelsinExclusive: data['isGelsinExclusive'] == true || data['is_gelsin_exclusive'] == true || data['dineGelsinde'] == true,
              exclusiveApproved: data['exclusiveApproved'] == true || data['exclusive_approved'] == true,
              category: data['category']?.toString() ?? data['kategori']?.toString() ?? 'Beýlekiler',
              isAvailable: isAvail,
              inStock: isAvail,
              stock: int.tryParse(data['stock']?.toString() ?? '') ?? (isAvail ? 1 : 0),
            ));
          }
        }

        if (mounted) {
          setState(() {
            _products = firestoreFoods;
            _isLoading = false;
          });
        }
      }, onError: (e) {
        debugPrint('Market menuler error: $e');
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  bool _productMatchesCategory(Food food, MarketCategoryItem cat) {
    final catIdLower = cat.id.toLowerCase().trim();
    final foodCatLower = food.category.toLowerCase().trim();
    final foodNameLower = food.name.toLowerCase().trim();
    final foodDescLower = food.description.toLowerCase().trim();

    if (foodCatLower.isNotEmpty &&
        (foodCatLower.contains(catIdLower) || catIdLower.contains(foodCatLower))) {
      return true;
    }

    for (final kw in cat.keywords) {
      if (foodCatLower.contains(kw) ||
          foodNameLower.contains(kw) ||
          foodDescLower.contains(kw)) {
        return true;
      }
    }
    return false;
  }

  int _getCategoryProductCount(MarketCategoryItem cat) {
    return _products.where((food) => _productMatchesCategory(food, cat)).length;
  }

  List<Food> get _filteredProducts {
    return _products.where((item) {
      if (_selectedCategory != null && _selectedCategory != 'all') {
        final matchCat = _marketCategories.where((c) => c.id == _selectedCategory).firstOrNull;
        if (matchCat != null) {
          if (!_productMatchesCategory(item, matchCat)) {
            return false;
          }
        } else {
          final catNorm = _selectedCategory!.toLowerCase().trim();
          final itemCatNorm = item.category.toLowerCase().trim();
          if (!itemCatNorm.contains(catNorm) && !catNorm.contains(itemCatNorm)) {
            return false;
          }
        }
      }
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.toLowerCase().trim();
        final nameMatches = item.name.toLowerCase().contains(q);
        final descMatches = item.description.toLowerCase().contains(q);
        final catMatches = item.category.toLowerCase().contains(q);
        if (!nameMatches && !descMatches && !catMatches) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  void _handleAddToCart(Food food) {
    HapticFeedback.lightImpact();
    final cart = context.read<CartProvider>();
    final targetRes = _market!;

    // 🔒 Market ýapyk bolsa sargyt kabul edilmeýär
    if (!targetRes.isOpen) {
      final lang = context.read<LanguageProvider>();
      final isRu = lang.selectedLang == 'RU';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.lock_clock_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isRu
                      ? 'Этот маркет сейчас закрыт. Заказы не принимаются.'
                      : 'Bu market häzir ýapyk. Sargyt kabul edilmeýär.',
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    final addressProvider = context.read<AddressProvider>();
    final regionProvider = context.read<RegionProvider>();
    final defAddr = addressProvider.defaultAddress;
    final uLat = defAddr?.latitude;
    final uLng = defAddr?.longitude;
    final uReg = defAddr?.city ?? regionProvider.selectedGuestRegion;
    final uDist = defAddr?.district ?? regionProvider.selectedGuestDistrict;

    final activeZone = targetRes.getActiveZone(uLat, uLng, userRegion: uReg, userDistrict: uDist) 
        ?? (targetRes.deliveryZones.isNotEmpty ? targetRes.deliveryZones.first : null);

    final double effectiveMinOrder = (activeZone != null && activeZone.minOrder > 0)
        ? activeZone.minOrder
        : (targetRes.minOrderAmount > 0 ? targetRes.minOrderAmount : 0.0);

    final double effectiveDeliveryFee = (activeZone != null && activeZone.fee > 0)
        ? activeZone.fee
        : targetRes.deliveryFee;

    if (!cart.canAddToCart(targetRes.id)) {
      CartDialogs.showDifferentRestaurantDialog(
        context: context,
        food: food,
        restaurantId: targetRes.id,
        restaurantName: targetRes.name,
        minOrderAmount: effectiveMinOrder,
        deliveryFee: effectiveDeliveryFee,
      );
      return;
    }

    cart.addToCart(
      food,
      restaurantId: targetRes.id,
      restaurantName: targetRes.name,
      minOrderAmount: effectiveMinOrder,
      deliveryFee: effectiveDeliveryFee,
    );
  }

  void _handleRemoveFromCart(Food food) {
    HapticFeedback.lightImpact();
    final cart = context.read<CartProvider>();
    final match = cart.items.firstWhere(
      (item) => item.food.id == food.id,
      orElse: () => CartItem(food: food, quantity: 0),
    );
    if (match.quantity > 0) {
      cart.removeFromCart(match);
    }
  }

  int _getItemCartQuantity(String foodId, CartProvider cart) {
    for (var item in cart.items) {
      if (item.food.id == foodId) {
        return item.quantity;
      }
    }
    return 0;
  }

  Widget _buildProductImageWidget(String imageUrl) {
    if (imageUrl.isEmpty) {
      return Container(
        color: const Color(0xFFF5F3FF),
        child: const Center(
          child: Icon(Icons.shopping_basket_rounded, color: Color(0xFFC4B5FD), size: 38),
        ),
      );
    }

    if (imageUrl.startsWith('assets/')) {
      return Image.asset(
        imageUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, _, _) => Container(
          color: const Color(0xFFF5F3FF),
          child: const Center(
            child: Icon(Icons.shopping_basket_rounded, color: Color(0xFFC4B5FD), size: 38),
          ),
        ),
      );
    }

    if (kIsWeb) {
      return Image.network(
        imageUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            color: const Color(0xFFF5F3FF),
            child: const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D3EBC)),
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return CachedNetworkImage(
            imageUrl: imageUrl,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            errorWidget: (_, _, _) => Container(
              color: const Color(0xFFF5F3FF),
              child: const Center(
                child: Icon(Icons.shopping_basket_rounded, color: Color(0xFFC4B5FD), size: 38),
              ),
            ),
          );
        },
      );
    }

    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      placeholder: (context, url) => Container(
        color: const Color(0xFFF5F3FF),
        child: const Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D3EBC)),
          ),
        ),
      ),
      errorWidget: (context, url, error) => Container(
        color: const Color(0xFFF5F3FF),
        child: const Center(
          child: Icon(Icons.shopping_basket_rounded, color: Color(0xFFC4B5FD), size: 38),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final lang = context.watch<LanguageProvider>();
    final addressProvider = context.watch<AddressProvider>();
    final regionProvider = context.watch<RegionProvider>();

    final userAddress = addressProvider.defaultAddress?.district.isNotEmpty == true
        ? addressProvider.defaultAddress!.district
        : (addressProvider.defaultAddress?.city.isNotEmpty == true
            ? addressProvider.defaultAddress!.city
            : (regionProvider.selectedGuestDistrict ?? regionProvider.selectedGuestRegion ?? 'Balkanabat'));

    final filteredList = _filteredProducts;
    final bool isThisMarketCart = cart.restaurantId != null &&
        (_marketShopIds.contains(cart.restaurantId) ||
            cart.restaurantId == _market?.id ||
            cart.restaurantName?.toLowerCase().contains('market') == true);

    return PopScope(
      canPop: _selectedCategory == null && _searchQuery.isEmpty,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_searchQuery.isNotEmpty) {
          _searchController.clear();
          setState(() => _searchQuery = '');
          return;
        }
        if (_selectedCategory != null) {
          setState(() => _selectedCategory = null);
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        child: Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          body: Column(
            children: [
              // 🌟 1. MARKET APP BAR (Canlı Gelsin Moru)
              _buildAppBar(context, userAddress, cart),

              // 🔍 2. SEARCH BAR
              _buildSearchBar(),

              // ⚠️ MARKET ÝAPYK DUÝDURYŞ BANNERI
              if (_market != null && !_market!.isOpen)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFFECACA), width: 1.2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.red.withValues(alpha: 0.06),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.lock_clock_rounded, size: 20, color: Color(0xFFDC2626)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          lang.selectedLang == 'RU'
                              ? 'Этот маркет сейчас закрыт. Заказы временно не принимаются.'
                              : 'Bu market häzir ýapyk. Sargyt kabul edilmeýär.',
                          style: GoogleFonts.nunito(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFFB91C1C),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // 🚀 3. BODY (Categories First, or Category Products)
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: Color(0xFF5D3EBC)),
                      )
                    : CustomScrollView(
                        physics: const BouncingScrollPhysics(),
                        slivers: [
                          // 🌟 Dükkan Aksiýasy (Özel Teklif Bannerı)
                          SliverToBoxAdapter(
                            child: _buildMarketSpecialOfferCard(lang),
                          ),

                          // YAGDAÝ 1: Gözleg işjeň bolsa (Ähli harytlaryň arasyndan gözleýär)
                          if (_searchQuery.isNotEmpty) ...[
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                                child: Row(
                                  children: [
                                    const Icon(Icons.search_rounded, size: 18, color: Color(0xFF5D3EBC)),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Gözleg: "$_searchQuery"',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.nunito(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: const Color(0xFF1E1B4B),
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEDE9FE),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        '${filteredList.length} haryt',
                                        style: GoogleFonts.nunito(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: const Color(0xFF5D3EBC),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            _buildProductsSliver(filteredList, cart),
                          ]
                          // YAGDAÝ 2: Kategoriýa saýlanmadyk -> Marketiň öňe çykaran harytlary + Kategoriýalar
                          else if (_selectedCategory == null) ...[
                            SliverToBoxAdapter(
                              child: _buildFeaturedProductsSlider(context, lang, cart),
                            ),

                            // Kategoriýalar Bölüm Sözbaşysy
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEDE9FE),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Icon(Icons.grid_view_rounded, size: 16, color: Color(0xFF531ABF)),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        lang.isRu ? 'Категории' : 'Kategoriýalar',
                                        style: GoogleFonts.nunito(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w800,
                                          color: const Color(0xFF1E1B4B),
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF5F3FF),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: const Color(0xFFE9D5FF)),
                                      ),
                                      child: Text(
                                        lang.isRu
                                            ? '${_marketCategories.length} отделов'
                                            : '${_marketCategories.length} bölüm',
                                        style: GoogleFonts.nunito(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: const Color(0xFF531ABF),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // 3-Sütünli Gelişdirilen Kategoriýalar Setkasy
                            _buildCategoriesGrid(context, lang),
                          ]
                          // YAGDAÝ 3: Kategoriýa saýlanan -> ŞOL KATEGORIÝANYŇ HARYTLARY GÖRKEZILÝÄR
                          else ...[
                            // Yza Kategoriýalara Gaýtmak we Bölüm Ady
                            SliverToBoxAdapter(
                              child: _buildCategoryNavigationHeader(lang, filteredList.length),
                            ),

                            // Çalt geçiş üçin Kategoriýalar Hatary
                            SliverToBoxAdapter(
                              child: _buildCategoriesRow(lang),
                            ),

                            // Harytlar Setkasy
                            _buildProductsSliver(filteredList, cart),
                          ],
                        ],
                      ),
              ),
            ],
          ),

          // 🛒 4. BOTTOM FLOATING CART BAR (Canlı Gelsin Moru)
          bottomNavigationBar: (cart.items.isNotEmpty && isThisMarketCart)
              ? _buildFloatingCartBar(context, cart)
              : null,
        ),
      ),
    );
  }

  Widget _buildMarketSpecialOfferCard(LanguageProvider lang) {
    if (_market == null || !_market!.specialOfferActive || (_market!.specialOfferText?.trim().isEmpty ?? true)) {
      return const SizedBox.shrink();
    }
    final isRu = lang.isRu;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.4)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.local_fire_department_rounded, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        isRu ? 'СПЕЦИАЛЬНОЕ ПРЕДЛОЖЕНИЕ' : 'ÝÖRITE AKSIÝA',
                        style: GoogleFonts.nunito(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF92400E),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        _market!.name,
                        style: GoogleFonts.nunito(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFFB45309),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _market!.specialOfferText!,
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF78350F),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context, String userAddress, CartProvider cart) {
    final topPadding = MediaQuery.of(context).padding.top;

    final addressProvider = Provider.of<AddressProvider>(context, listen: false);
    final defaultAddress = addressProvider.defaultAddress;
    final regionProvider = Provider.of<RegionProvider>(context, listen: false);
    final userRegionOrCity = defaultAddress?.district.isNotEmpty == true
        ? defaultAddress!.district
        : (defaultAddress?.city.isNotEmpty == true
            ? defaultAddress!.city
            : (regionProvider.selectedGuestDistrict ?? regionProvider.selectedGuestRegion ?? 'Balkanabat'));

    final (double, double) userCoords;
    if (defaultAddress != null && defaultAddress.latitude != null && defaultAddress.longitude != null) {
      userCoords = (defaultAddress.latitude!, defaultAddress.longitude!);
    } else {
      userCoords = DistanceHelper.getCityCoordinates(userRegionOrCity);
    }

    final marketCoords = _market?.latitude != null && _market?.longitude != null
        ? (_market!.latitude!, _market!.longitude!)
        : DistanceHelper.getCityCoordinates(_market?.city.isNotEmpty == true ? _market!.city : (_market?.address ?? ''));

    final double dist = DistanceHelper.calculateShopDistance(
      userCoords.$1,
      userCoords.$2,
      marketCoords.$1,
      marketCoords.$2,
      shopId: _market?.docId ?? _market?.id ?? '',
    );
    final String distanceStr = DistanceHelper.formatDistance(dist);
    final double ratingVal = double.tryParse(_market?.rating ?? '4.9') ?? 4.9;
    final String ratingStr = ratingVal.toStringAsFixed(1);
    final int reviews = (_market?.reviewCount != null && _market!.reviewCount > 0)
        ? _market!.reviewCount
        : (((_market?.id ?? '').hashCode.abs() % 40) + 25);

    return Container(
      width: double.infinity,
      color: const Color(0xFF531ABF), // Altı düz, pil alanı ile kesintisiz aynı mor
      padding: EdgeInsets.fromLTRB(16, topPadding + 8, 16, 14),
      child: Row(
        children: [
          // Back button
          InkWell(
            onTap: () {
              if (_searchQuery.isNotEmpty) {
                _searchController.clear();
                setState(() => _searchQuery = '');
                return;
              }
              if (_selectedCategory != null) {
                setState(() => _selectedCategory = null);
                return;
              }
              Navigator.pop(context);
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: Colors.white),
            ),
          ),
          const SizedBox(width: 12),

          // Logo & Subtitle
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Builder(
                  builder: (context) {
                    final rawName = (_market?.name ?? '').trim();
                    final displayName = rawName.isNotEmpty ? rawName : 'gelsin market';
                    final words = displayName.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
                    final String whitePart;
                    final String yellowPart;
                    if (words.length >= 2) {
                      whitePart = words.sublist(0, words.length - 1).join(' ');
                      yellowPart = words.last;
                    } else if (words.length == 1) {
                      whitePart = words.first;
                      yellowPart = words.first.toLowerCase().contains('market') ? '' : 'market';
                    } else {
                      whitePart = 'gelsin';
                      yellowPart = 'market';
                    }

                    return FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            whitePart,
                            style: GoogleFonts.nunito(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: -0.5,
                            ),
                          ),
                          if (yellowPart.isNotEmpty) ...[
                            const SizedBox(width: 5),
                            Text(
                              yellowPart,
                              style: GoogleFonts.nunito(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: const Color(0xFFFFD500),
                                letterSpacing: -0.5,
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 3),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.location_on_rounded, size: 14, color: Colors.white),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        _market?.address.isNotEmpty == true ? _market!.address : userAddress,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.nunito(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: 0.95),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                // ⭐ Puan, 📍 KM Mesafe ve ⏱️ Teslimat Süresi Rozetleri
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ⭐ Rating
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.20),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star_rounded, size: 12, color: Color(0xFFFFD500)),
                          const SizedBox(width: 2.5),
                          Text(
                            ratingStr,
                            style: GoogleFonts.nunito(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '($reviews)',
                            style: GoogleFonts.nunito(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    // 📍 KM Mesafe
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.20),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.location_on_rounded, size: 11, color: Color(0xFFFFD500)),
                          const SizedBox(width: 2),
                          Text(
                            distanceStr,
                            style: GoogleFonts.nunito(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    // ⏱️ Teslimat Süresi
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.20),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.access_time_rounded, size: 11, color: Color(0xFFFFD500)),
                          const SizedBox(width: 2),
                          Text(
                            _market?.deliveryTime.isNotEmpty == true ? _market!.deliveryTime : '15-20 min',
                            style: GoogleFonts.nunito(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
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

          // Cart icon button (matching translucent container)
          Stack(
            clipBehavior: Clip.none,
            children: [
              InkWell(
                onTap: () {
                  Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute(builder: (_) => const CartPage()),
                  );
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.shopping_bag_outlined, size: 24, color: Colors.white),
                ),
              ),
              if (cart.items.isNotEmpty)
                Positioned(
                  top: -4,
                  right: -4,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Color(0xFFFFD500),
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                    child: Text(
                      '${cart.items.fold(0, (total, i) => total + i.quantity)}',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF1E1B4B),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: const Color(0xFFE2E8F0).withValues(alpha: 0.8)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF5D3EBC).withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.03),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (val) {
            setState(() {
              _searchQuery = val;
            });
          },
          style: GoogleFonts.nunito(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF0F172A),
          ),
          decoration: InputDecoration(
            hintText: 'Marketden haryt gözle...',
            hintStyle: GoogleFonts.nunito(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF475569),
            ),
            prefixIcon: const Icon(Icons.search_rounded, size: 22, color: Color(0xFF5D3EBC)),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18, color: Color(0xFF64748B)),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = '';
                      });
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
      ),
    );
  }


  Widget _buildCategoriesGrid(BuildContext context, LanguageProvider lang) {
    final screenWidth = MediaQuery.of(context).size.width;
    final int crossAxisCount = screenWidth > 900 ? 6 : (screenWidth > 600 ? 4 : 3);

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 34),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 0.86,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final cat = _marketCategories[index];
            final count = _getCategoryProductCount(cat);
            return _buildCategoryGridCard(context, cat, count, lang);
          },
          childCount: _marketCategories.length,
        ),
      ),
    );
  }

  Widget _buildCategoryGridCard(BuildContext context, MarketCategoryItem cat, int count, LanguageProvider lang) {
    final label = lang.isRu ? cat.nameRu : cat.nameTm;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() {
            _selectedCategory = cat.id;
          });
        },
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.white,
                cat.bgColor,
                cat.iconBgColor.withValues(alpha: 0.78),
              ],
              stops: const [0.0, 0.55, 1.0],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: cat.accentColor.withValues(alpha: 0.18),
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: cat.accentColor.withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              // Soft pastel circular glow behind 3D artwork
              Positioned(
                right: -12,
                bottom: -14,
                child: Container(
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.55),
                  ),
                ),
              ),
              // Bold 2-line title anchored top-left
              Padding(
                padding: EdgeInsets.fromLTRB(9, 9, count > 0 ? 28 : 9, 0),
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF160D35),
                    height: 1.12,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              // Count badge top-right
              if (count > 0)
                Positioned(
                  top: 7,
                  right: 7,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 2),
                    decoration: BoxDecoration(
                      color: cat.accentColor,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: cat.accentColor.withValues(alpha: 0.30),
                          blurRadius: 4,
                          offset: const Offset(0, 1.5),
                        ),
                      ],
                    ),
                    constraints: const BoxConstraints(minWidth: 18),
                    child: Text(
                      '$count',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              // Crisp 3D illustration floating at bottom-right/center
              Positioned(
                left: 8,
                right: 6,
                bottom: 5,
                top: 38,
                child: Image.asset(
                  cat.assetPath,
                  fit: BoxFit.contain,
                  alignment: Alignment.bottomCenter,
                  errorBuilder: (_, _, _) => Center(
                    child: Text(
                      cat.emoji,
                      style: const TextStyle(fontSize: 40),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryNavigationHeader(LanguageProvider lang, int count) {
    final currentCat = _marketCategories.where((c) => c.id == _selectedCategory).firstOrNull;
    final label = currentCat != null
        ? (lang.isRu ? currentCat.nameRu : currentCat.nameTm)
        : (_selectedCategory ?? '');
    final emoji = currentCat?.emoji ?? '📦';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              setState(() => _selectedCategory = null);
            },
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFEDE9FE),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF5D3EBC).withValues(alpha: 0.2)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.arrow_back_rounded, size: 15, color: Color(0xFF5D3EBC)),
                  const SizedBox(width: 4),
                  Text(
                    'Kategoriýalar',
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF5D3EBC),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (currentCat != null)
                  Image.asset(
                    currentCat.assetPath,
                    width: 24,
                    height: 24,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => Text(emoji, style: const TextStyle(fontSize: 18)),
                  )
                else
                  Text(emoji, style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.nunito(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF1E1B4B),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFEDE9FE),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$count haryt',
              style: GoogleFonts.nunito(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF5D3EBC),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoriesRow(LanguageProvider lang) {
    return Container(
      height: 44,
      margin: const EdgeInsets.only(bottom: 6),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        physics: const BouncingScrollPhysics(),
        itemCount: _marketCategories.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          if (index == 0) {
            final isAllSelected = _selectedCategory == null;
            return InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _selectedCategory = null);
              },
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: isAllSelected ? const Color(0xFF5D3EBC) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isAllSelected ? const Color(0xFF5D3EBC) : const Color(0xFFE2E8F0),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.grid_view_rounded,
                      size: 14,
                      color: isAllSelected ? Colors.white : const Color(0xFF5D3EBC),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Ähli Kategoriýalar',
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        fontWeight: isAllSelected ? FontWeight.w800 : FontWeight.w700,
                        color: isAllSelected ? Colors.white : const Color(0xFF5D3EBC),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final cat = _marketCategories[index - 1];
          final isSelected = _selectedCategory == cat.id;
          final label = lang.isRu ? cat.nameRu : cat.nameTm;

          return InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                _selectedCategory = cat.id;
              });
            },
            borderRadius: BorderRadius.circular(20),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF5D3EBC) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? const Color(0xFF5D3EBC) : const Color(0xFFE2E8F0),
                  width: 1.2,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: const Color(0xFF5D3EBC).withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(cat.emoji, style: const TextStyle(fontSize: 13)),
                  const SizedBox(width: 5),
                  Text(
                    label,
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: isSelected ? Colors.white : const Color(0xFF334155),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProductsSliver(List<Food> filteredList, CartProvider cart) {
    if (filteredList.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 24),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: Color(0xFFEDE9FE),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.storefront_rounded,
                  size: 52,
                  color: Color(0xFF5D3EBC),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _products.isEmpty
                    ? 'Marketde heniz haryt ýok'
                    : 'Bu kategoriýada haryt tapylmady',
                style: GoogleFonts.nunito(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF1E1B4B),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _products.isEmpty
                    ? 'Gelsin Market panelinden goşulan harytlar bu ýerde göni görkeziler.'
                    : 'Başga kategoriýa saýlap ýa-da gözleg sözüňizi üýtgedip görüň.',
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  color: const Color(0xFF64748B),
                ),
              ),
              if (_selectedCategory != null) ...[
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() => _selectedCategory = null);
                  },
                  icon: const Icon(Icons.arrow_back_rounded, size: 16),
                  label: const Text('Kategoriýalara dolan'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5D3EBC),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final screenWidth = MediaQuery.of(context).size.width;
    final int crossAxisCount = screenWidth > 900 ? 6 : (screenWidth > 600 ? 4 : 3);
    final bool isThisCart = cart.items.isNotEmpty &&
        cart.restaurantId != null &&
        (_marketShopIds.contains(cart.restaurantId) || cart.restaurantId == _market?.id);

    return SliverPadding(
      padding: EdgeInsets.fromLTRB(10, 4, 10, isThisCart ? 90 : 24),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 8,
          mainAxisSpacing: 10,
          childAspectRatio: 0.65,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final food = filteredList[index];
            final qty = _getItemCartQuantity(food.id, cart);
            return _buildProductCard(context, food, qty);
          },
          childCount: filteredList.length,
        ),
      ),
    );
  }

  Widget _buildProductCard(BuildContext context, Food food, int quantity) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => FoodDetailPage(
              food: food,
              restaurantId: _market?.id ?? '+99364527845',
              restaurantName: _market?.name ?? 'Gelsin Market',
              minOrderAmount: _market?.minOrderAmount ?? 30.0,
              deliveryFee: _market?.deliveryFee ?? 5.0,
              restaurantIsOpen: _market?.isOpen ?? true,
              deliveryTime: _market?.deliveryTime ?? '15-20 min',
            ),
          ),
        );
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFF1F5F9)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Surat + Arzanladyş belligi
            AspectRatio(
              aspectRatio: 1.05,
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                    child: Container(
                      width: double.infinity,
                      height: double.infinity,
                      color: const Color(0xFFF8FAFC),
                      child: _buildProductImageWidget(food.imageUrl),
                    ),
                  ),

                  // Arzanladyş belligi
                  if (food.oldPrice != null && food.oldPrice! > food.price)
                    Positioned(
                      top: 5,
                      left: 5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '-${(((food.oldPrice! - food.price) / food.oldPrice!) * 100).round()}%',
                          style: GoogleFonts.nunito(
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // 2. Maglumatlar we Baha / Düwme
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Haryt Ady
                    Text(
                      food.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.nunito(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0F172A),
                        height: 1.15,
                      ),
                    ),

                    // Baha we Goş / Sany / Ýapyk Düwmesi
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        // Baha
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (food.oldPrice != null && food.oldPrice! > food.price)
                                Text(
                                  '${food.oldPrice!.toStringAsFixed(food.oldPrice! % 1 == 0 ? 0 : 2)} m',
                                  style: GoogleFonts.nunito(
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF94A3B8),
                                    decoration: TextDecoration.lineThrough,
                                  ),
                                ),
                              Text(
                                '${food.price.toStringAsFixed(food.price % 1 == 0 ? 0 : 2)} TMT',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.nunito(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w900,
                                  color: const Color(0xFF5D3EBC),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Düwme
                        if (_market != null && !_market!.isOpen)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: const Color(0xFFFECACA), width: 0.8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.lock_outline_rounded, size: 10, color: Color(0xFFDC2626)),
                                const SizedBox(width: 2),
                                Text(
                                  'Ýapyk',
                                  style: GoogleFonts.nunito(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFFDC2626),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else if (quantity == 0)
                          InkWell(
                            onTap: () => _handleAddToCart(food),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              height: 30,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEDE9FE),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFF5D3EBC).withValues(alpha: 0.3)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.add_rounded, size: 15, color: Color(0xFF5D3EBC)),
                                  const SizedBox(width: 2),
                                  Text(
                                    'Goş',
                                    style: GoogleFonts.nunito(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF5D3EBC),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          Container(
                            height: 30,
                            decoration: BoxDecoration(
                              color: const Color(0xFF5D3EBC),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                InkWell(
                                  onTap: () => _handleRemoveFromCart(food),
                                  borderRadius: const BorderRadius.horizontal(left: Radius.circular(8)),
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 7, vertical: 6),
                                    child: Icon(Icons.remove_rounded, size: 15, color: Colors.white),
                                  ),
                                ),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(minWidth: 14),
                                  child: Text(
                                    '$quantity',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.nunito(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                InkWell(
                                  onTap: () => _handleAddToCart(food),
                                  borderRadius: const BorderRadius.horizontal(right: Radius.circular(8)),
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 7, vertical: 6),
                                    child: Icon(Icons.add_rounded, size: 15, color: Colors.white),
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
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingCartBar(BuildContext context, CartProvider cart) {
    final totalCount = cart.items.fold(0, (total, i) => total + i.quantity);
    final totalPrice = cart.totalPrice;

    final mq = MediaQuery.of(context);
    final double systemBottom = [
      mq.padding.bottom,
      mq.viewPadding.bottom,
    ].fold<double>(0.0, (prev, elem) => elem > prev ? elem : prev);
    final double bottomPad = systemBottom > 0 ? (systemBottom + 26.0) : 46.0;

    return Container(
      padding: EdgeInsets.fromLTRB(16, 10, 16, bottomPad),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        bottom: false,
        child: InkWell(
          onTap: () {
            Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute(builder: (_) => const CartPage()),
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF5D3EBC), Color(0xFF4C1D95)],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF5D3EBC).withValues(alpha: 0.4),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD500),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$totalCount haryt',
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF2B0F6B),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${totalPrice.toStringAsFixed(2)} TMT',
                  style: GoogleFonts.nunito(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    Text(
                      'Sargyt et',
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_forward_rounded, size: 18, color: Color(0xFFFFD500)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Food> _getFeaturedProducts(bool isRu) {
    final available = _products.where((p) => p.isAvailable && p.inStock && p.stock > 0).toList();

    // If partner explicitly marked products to highlight ("Öňe çykar"), show those first & exclusively.
    final partnerFeatured = available.where((p) => p.isFeatured).toList();
    if (partnerFeatured.isNotEmpty) {
      return partnerFeatured.take(20).toList();
    }

    final highlighted = available
        .where((p) =>
            p.isDailyOffer ||
            p.isGelsinExclusive ||
            p.isCampaign ||
            (p.oldPrice != null && p.oldPrice! > p.price))
        .toList();

    final others = available.where((p) => !highlighted.contains(p)).toList()
      ..sort((a, b) => (b.imageUrl.isNotEmpty ? 1 : 0).compareTo(a.imageUrl.isNotEmpty ? 1 : 0));

    final List<Food> result = [...highlighted, ...others];

    // Preview market products when market has fewer than 6 highlighted/catalog items
    if (result.length < 6) {
      final samples = <Food>[
        Food(
          id: 'mkt_sample_tomato',
          name: isRu ? 'Свежие помидоры (1 кг)' : 'Täze Pomidor (1 kg)',
          description: isRu ? 'Отборные тепличные помидоры' : 'Saýlama ýerli pomidor',
          price: 16.0,
          oldPrice: 22.0,
          imageUrl: 'assets/images/sample_tomato.jpg',
          isDailyOffer: true,
          isCampaign: true,
          category: 'Miwe & Gök önüm',
        ),
        Food(
          id: 'mkt_sample_milk',
          name: isRu ? 'Свежее молоко 1L' : 'Gündelik Süýt (1 L)',
          description: isRu ? 'Натуральное молоко 3.2%' : 'Tebigy süýt 3.2%',
          price: 18.0,
          oldPrice: 24.0,
          imageUrl: 'https://images.unsplash.com/photo-1563636619-e9143da7973b?w=500&auto=format&fit=crop',
          isDailyOffer: true,
          isCampaign: true,
          category: 'Süýt & Ertirlik',
        ),
        Food(
          id: 'mkt_sample_apple',
          name: isRu ? 'Красное яблоко (1 кг)' : 'Gyzyl Alma (1 kg)',
          description: isRu ? 'Сочные сладкие яблоки' : 'Şireli täze alma',
          price: 19.0,
          oldPrice: 25.0,
          imageUrl: 'https://images.unsplash.com/photo-1560806887-1e4cd0b6cbd6?w=500&auto=format&fit=crop',
          isDailyOffer: true,
          isCampaign: true,
          category: 'Miwe & Gök önüm',
        ),
        Food(
          id: 'mkt_sample_bread',
          name: isRu ? 'Тамдырный чурек' : 'Gyzgyn Tamdyr Çörek',
          description: isRu ? 'Свежая выпечка' : 'Täze bişirilen çörek',
          price: 8.0,
          imageUrl: 'https://images.unsplash.com/photo-1509440159596-0249088772ff?w=500&auto=format&fit=crop',
          isDailyOffer: true,
          category: 'Çörek & Unaş',
        ),
        Food(
          id: 'mkt_sample_banana',
          name: isRu ? 'Спелые бананы (1 кг)' : 'Sary Banan (1 kg)',
          description: isRu ? 'Свежий привоз' : 'Täze gelen banan',
          price: 24.0,
          oldPrice: 30.0,
          imageUrl: 'https://images.unsplash.com/photo-1571771894821-ce9b6c11b08e?w=500&auto=format&fit=crop',
          isDailyOffer: true,
          isCampaign: true,
          category: 'Miwe & Gök önüm',
        ),
        Food(
          id: 'mkt_sample_juice',
          name: isRu ? 'Натуральный сок (1 L)' : 'Tebigy Şire (1 L)',
          description: isRu ? 'Апельсиновый нектар' : 'Pyrtykal şiresi',
          price: 22.0,
          imageUrl: 'https://images.unsplash.com/photo-1600271886742-f049cd451bba?w=500&auto=format&fit=crop',
          isDailyOffer: true,
          category: 'Içgiler & Suw',
        ),
      ];
      for (final s in samples) {
        if (result.length >= 6) break;
        if (!result.any((e) => e.id == s.id)) {
          result.add(s);
        }
      }
    }

    return result.take(10).toList();
  }

  Widget _buildFeaturedProductsSlider(BuildContext context, LanguageProvider lang, CartProvider cart) {
    final isRu = lang.isRu;
    final featured = _getFeaturedProducts(isRu);
    if (featured.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE9FE),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.auto_awesome_rounded, size: 16, color: Color(0xFF531ABF)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isRu ? 'Выбор маркета' : 'Öňe çykarylan harytlar',
                  style: GoogleFonts.nunito(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF1E1B4B),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3E8FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isRu ? 'Листай' : 'Sürüşdir',
                      style: GoogleFonts.nunito(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF531ABF),
                      ),
                    ),
                    const SizedBox(width: 3),
                    const Icon(Icons.arrow_forward_rounded, size: 13, color: Color(0xFF531ABF)),
                  ],
                ),
              ),
            ],
          ),
        ),
        Listener(
          onPointerDown: (_) => _userTouchingFeatured = true,
          onPointerUp: (_) => _userTouchingFeatured = false,
          onPointerCancel: (_) => _userTouchingFeatured = false,
          child: SizedBox(
            height: 204,
            child: ListView.builder(
              controller: _featuredScrollController,
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: featured.length,
              itemBuilder: (ctx, idx) {
                final food = featured[idx];
                final qty = _getItemCartQuantity(food.id, cart);
                return _buildFeaturedProductCard(context, food, qty, isRu);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFeaturedProductCard(BuildContext context, Food food, int quantity, bool isRu) {
    final bool hasDiscount = food.oldPrice != null && food.oldPrice! > food.price;
    final int discountPct = hasDiscount
        ? (((food.oldPrice! - food.price) / food.oldPrice!) * 100).round()
        : 0;

    return Container(
      width: 152,
      margin: const EdgeInsets.only(right: 10, bottom: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E1B4B).withValues(alpha: 0.045),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => FoodDetailPage(
                food: food,
                restaurantId: _market?.id ?? '+99364527845',
                restaurantName: _market?.name ?? 'Gelsin Market',
                minOrderAmount: _market?.minOrderAmount ?? 30.0,
                deliveryFee: _market?.deliveryFee ?? 5.0,
                restaurantIsOpen: _market?.isOpen ?? true,
                deliveryTime: _market?.deliveryTime ?? '15-20 min',
              ),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 96,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _buildProductImageWidget(food.imageUrl),
                  if (hasDiscount)
                    Positioned(
                      top: 0,
                      left: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: const BoxDecoration(
                          color: Color(0xFFFFD400),
                          borderRadius: BorderRadius.only(bottomRight: Radius.circular(10)),
                        ),
                        child: Text(
                          '-%$discountPct',
                          style: GoogleFonts.nunito(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFF1E0A4E),
                          ),
                        ),
                      ),
                    )
                  else
                    Positioned(
                      top: 0,
                      left: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: const BoxDecoration(
                          color: Color(0xFF531ABF),
                          borderRadius: BorderRadius.only(bottomRight: Radius.circular(10)),
                        ),
                        child: Text(
                          isRu ? 'Хит' : 'Saýlanan',
                          style: GoogleFonts.nunito(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      food.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.nunito(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                        height: 1.15,
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (hasDiscount)
                                Text(
                                  '${food.oldPrice!.toStringAsFixed(food.oldPrice! % 1 == 0 ? 0 : 2)} TMT',
                                  style: GoogleFonts.nunito(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF94A3B8),
                                    decoration: TextDecoration.lineThrough,
                                    height: 1.0,
                                  ),
                                ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  '${food.price.toStringAsFixed(food.price % 1 == 0 ? 0 : 2)} TMT',
                                  maxLines: 1,
                                  style: GoogleFonts.nunito(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    color: const Color(0xFF531ABF),
                                    height: 1.1,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                        if (_market != null && !_market!.isOpen)
                          const Icon(Icons.lock_outline_rounded, size: 16, color: Color(0xFFDC2626))
                        else if (quantity == 0)
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () => _handleAddToCart(food),
                              borderRadius: BorderRadius.circular(9),
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF531ABF),
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: const Icon(Icons.add_rounded, size: 19, color: Colors.white),
                              ),
                            ),
                          )
                        else
                          Container(
                            height: 32,
                            decoration: BoxDecoration(
                              color: const Color(0xFF531ABF),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                InkWell(
                                  onTap: () => _handleRemoveFromCart(food),
                                  borderRadius: const BorderRadius.horizontal(left: Radius.circular(9)),
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 8.5, vertical: 7),
                                    child: Icon(Icons.remove_rounded, size: 16, color: Colors.white),
                                  ),
                                ),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(minWidth: 16),
                                  child: Text(
                                    '$quantity',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.nunito(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                InkWell(
                                  onTap: () => _handleAddToCart(food),
                                  borderRadius: const BorderRadius.horizontal(right: Radius.circular(9)),
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 8.5, vertical: 7),
                                    child: Icon(Icons.add_rounded, size: 16, color: Colors.white),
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
            ),
          ],
        ),
      ),
    );
  }
}
