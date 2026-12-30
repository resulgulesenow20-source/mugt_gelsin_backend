import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/restaurant_model.dart';
import '../models/campaign_model.dart';
import '../models/top_category_model.dart';
import '../models/delivery_zone_model.dart';
import '../models/flash_discount_model.dart';
import '../models/ticker_announcement_model.dart';
import '../models/slim_banner_model.dart';

class ApiService {
  // --- CONFIGURATION ---
  static const bool _isLocal = false; // Yerel sunucunuz açıkken true yapabilirsiniz
  static const String _localBaseUrl = 'http://192.168.1.100:5000'; // BILGISAYARININ IP ADRESINI BURAYA YAZ (ipconfig ile bul)
  static const String _productionBaseUrl = 'https://mugut-gelsin-backend.onrender.com';
  
  static String get baseUrl => _isLocal ? _localBaseUrl : _productionBaseUrl;

  // Static in-memory cache to prevent duplicate queries on startup
  static List<Restaurant>? _cachedRestaurants;
  static DateTime? _restaurantsCacheTime;
  static Future<List<Restaurant>>? _inFlightRestaurants;

  // Shared broadcast controller for live restaurant updates across all pages
  static StreamController<List<Restaurant>>? _sharedRestaurantsController;
  static StreamSubscription? _sharedShopsSub;
  static StreamSubscription? _sharedMenuSub;
  static StreamSubscription? _sharedZoneSub;
  static Timer? _sharedCombineDebounce;
  static QuerySnapshot? _lastSharedShopSnapshot;
  static QuerySnapshot? _lastSharedMenuSnapshot;
  static QuerySnapshot? _lastSharedZoneSnapshot;

  static List<Campaign>? _cachedCampaigns;
  static DateTime? _campaignsCacheTime;
  static Future<List<Campaign>>? _inFlightCampaigns;

  static List<TopCategory>? _cachedTopCategories;
  static DateTime? _topCategoriesCacheTime;
  static Future<List<TopCategory>>? _inFlightTopCategories;

  static FlashDiscountCampaign? _cachedFlashDiscount;
  static DateTime? _flashDiscountCacheTime;

  static List<Restaurant>? get cachedRestaurants => _cachedRestaurants;
  static List<Campaign>? get cachedCampaigns => _cachedCampaigns;
  static List<TopCategory>? get cachedTopCategories => _cachedTopCategories;
  static List<TickerAnnouncement>? get cachedTickerAnnouncements => _cachedTickerAnnouncements;
  static List<SlimBannerItem>? get cachedSlimBanners => _cachedSlimBanners;
  static FlashDiscountCampaign? get cachedFlashDiscount => _cachedFlashDiscount;

  static void invalidateCache() {
    _cachedRestaurants = null;
    _restaurantsCacheTime = null;
    _inFlightRestaurants = null;
    _cachedCampaigns = null;
    _campaignsCacheTime = null;
    _inFlightCampaigns = null;
    _cachedTopCategories = null;
    _topCategoriesCacheTime = null;
    _inFlightTopCategories = null;
    _cachedFlashDiscount = null;
    _flashDiscountCacheTime = null;
  }

  Future<List<TopCategory>> fetchTopCategories({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedTopCategories != null && _topCategoriesCacheTime != null) {
      if (DateTime.now().difference(_topCategoriesCacheTime!) < const Duration(minutes: 5)) {
        return _cachedTopCategories!;
      }
    }
    if (!forceRefresh && _inFlightTopCategories != null) {
      return _inFlightTopCategories!;
    }

    final future = _fetchTopCategoriesInternal();
    _inFlightTopCategories = future;
    try {
      final res = await future;
      _cachedTopCategories = res;
      _topCategoriesCacheTime = DateTime.now();
      return res;
    } finally {
      _inFlightTopCategories = null;
    }
  }

  static String _canonicalCategoryKey(String raw) {
    final norm = raw
        .trim()
        .toLowerCase()
        .replaceAll('ö', 'o')
        .replaceAll('ü', 'u')
        .replaceAll('ş', 's')
        .replaceAll('ç', 'c')
        .replaceAll('ğ', 'g')
        .replaceAll('ý', 'y')
        .replaceAll('ä', 'a')
        .replaceAll('ň', 'n')
        .replaceAll('ž', 'z')
        .replaceAll('ı', 'i');
    if (norm.contains('doner') || norm.contains('durum')) return 'doner';
    if (norm.contains('burger')) return 'burger';
    if (norm.contains('pizza')) return 'pizza';
    if (norm.contains('suyj') || norm.contains('suji') || norm.contains('syji') || norm.contains('tatli') || norm.contains('sweet') || norm.contains('dessert')) return 'dessert';
    if (norm.contains('salat') || norm.contains('salad')) return 'salat';
    if (norm.contains('icgi') || norm.contains('icecek') || norm.contains('icejek') || norm.contains('drink')) return 'icgi';
    if (norm.contains('saslyk') || norm.contains('shashlik') || norm.contains('kebap') || norm.contains('kebab')) return 'saslyk';
    if (norm.contains('palow') || norm.contains('plov') || norm.contains('pilav')) return 'palow';
    if (norm.contains('corba') || norm.contains('soup')) return 'corba';
    if (norm.contains('somsa') || norm.contains('samsa')) return 'somsa';
    if (norm.contains('manty') || norm.contains('manti')) return 'manty';
    if (norm.contains('pide')) return 'pide';
    if (norm.contains('towuk') || norm.contains('tavuk') || norm.contains('chicken')) return 'towuk';
    if (norm.contains('fri') || norm.contains('fast')) return 'fri';
    if (norm.contains('sushi')) return 'sushi';
    if (norm.contains('tort') || norm.contains('cake')) return 'tortlar';
    if (norm.contains('ertirlik') || norm.contains('kahvalti') || norm.contains('breakfast')) return 'ertirlik';
    if (norm.contains('balyk') || norm.contains('deniz') || norm.contains('seafood') || norm.contains('fish')) return 'balyk';
    return norm;
  }

  static final List<TopCategory> _curatedDefaultCategories = [
    TopCategory(id: 'cur_doner', title: 'Döner', imageUrl: '', targetCategory: 'Döner', order: 1, isActive: true),
    TopCategory(id: 'cur_burger', title: 'Burger', imageUrl: '', targetCategory: 'Burger', order: 2, isActive: true),
    TopCategory(id: 'cur_pizza', title: 'Pizza', imageUrl: '', targetCategory: 'Pizza', order: 3, isActive: true),
    TopCategory(id: 'cur_dessert', title: 'Süýjülikler', imageUrl: '', targetCategory: 'Süýjülikler', order: 4, isActive: true),
    TopCategory(id: 'cur_salat', title: 'Salatlar', imageUrl: '', targetCategory: 'Salatlar', order: 5, isActive: true),
    TopCategory(id: 'cur_icgi', title: 'Içgiler', imageUrl: '', targetCategory: 'Içgiler', order: 6, isActive: true),
    TopCategory(id: 'cur_saslyk', title: 'Şaşlyk', imageUrl: '', targetCategory: 'Şaşlyk', order: 7, isActive: true),
    TopCategory(id: 'cur_palow', title: 'Palow', imageUrl: '', targetCategory: 'Palow', order: 8, isActive: true),
    TopCategory(id: 'cur_corba', title: 'Çorba', imageUrl: '', targetCategory: 'Çorba', order: 9, isActive: true),
    TopCategory(id: 'cur_somsa', title: 'Somsa', imageUrl: '', targetCategory: 'Somsa', order: 10, isActive: true),
    TopCategory(id: 'cur_manty', title: 'Manty', imageUrl: '', targetCategory: 'Manty', order: 11, isActive: true),
    TopCategory(id: 'cur_pide', title: 'Pide', imageUrl: '', targetCategory: 'Pide', order: 12, isActive: true),
    TopCategory(id: 'cur_towuk', title: 'Towuk', imageUrl: '', targetCategory: 'Towuk', order: 13, isActive: true),
    TopCategory(id: 'cur_fri', title: 'Fri & Fast', imageUrl: '', targetCategory: 'Fri & Fast', order: 14, isActive: true),
    TopCategory(id: 'cur_sushi', title: 'Sushi', imageUrl: '', targetCategory: 'Sushi', order: 15, isActive: true),
    TopCategory(id: 'cur_tortlar', title: 'Tortlar', imageUrl: '', targetCategory: 'Tortlar', order: 16, isActive: true),
    TopCategory(id: 'cur_ertirlik', title: 'Ertirlik', imageUrl: '', targetCategory: 'Ertirlik', order: 17, isActive: true),
    TopCategory(id: 'cur_balyk', title: 'Balyk & Deňiz', imageUrl: '', targetCategory: 'Balyk & Deňiz', order: 18, isActive: true),
  ];

  Future<List<TopCategory>> _fetchTopCategoriesInternal() async {
    List<TopCategory> list = [];
    try {
      debugPrint('ApiService: Fetching top categories...');
      final snapshot = await FirebaseFirestore.instance
          .collection('top_categories')
          .where('is_active', isEqualTo: true)
          .get();

      list = snapshot.docs.map((doc) => TopCategory.fromFirestore(doc)).toList();
      list.sort((a, b) => a.order.compareTo(b.order));
    } catch (e) {
      debugPrint('ApiService: Error fetching top categories: $e');
    }

    // Merge Firestore categories with curated categories so at least 18 rich food categories always appear
    final seen = <String>{
      for (final c in list) _canonicalCategoryKey(c.targetCategory.isNotEmpty ? c.targetCategory : c.title),
    };
    final merged = List<TopCategory>.from(list);
    for (final fallback in _curatedDefaultCategories) {
      if (merged.length >= 18) break;
      final key = _canonicalCategoryKey(fallback.targetCategory);
      if (!seen.contains(key)) {
        seen.add(key);
        merged.add(fallback);
      }
    }
    return merged;
  }

  static List<TickerAnnouncement>? _cachedTickerAnnouncements;
  static DateTime? _tickerAnnouncementsCacheTime;

  Future<List<TickerAnnouncement>> fetchTickerAnnouncements({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedTickerAnnouncements != null && _tickerAnnouncementsCacheTime != null) {
      if (DateTime.now().difference(_tickerAnnouncementsCacheTime!) < const Duration(minutes: 3)) {
        return _cachedTickerAnnouncements!;
      }
    }
    try {
      debugPrint('ApiService: Fetching ticker announcements...');
      final snapshot = await FirebaseFirestore.instance
          .collection('ticker_announcements')
          .where('is_active', isEqualTo: true)
          .get();
      
      var list = snapshot.docs.map((doc) => TickerAnnouncement.fromFirestore(doc)).toList();
      list.sort((a, b) => a.order.compareTo(b.order));
      if (list.isEmpty) {
        list = _getDefaultAnnouncements();
      }
      _cachedTickerAnnouncements = list;
      _tickerAnnouncementsCacheTime = DateTime.now();
      return list;
    } catch (e) {
      debugPrint('ApiService: Error fetching ticker announcements: $e');
      return _getDefaultAnnouncements();
    }
  }

  static List<TickerAnnouncement> _getDefaultAnnouncements() {
    return [
      TickerAnnouncement(
        id: 'default_1',
        text: 'Ilkinji sargydyňyza 25 TMT sowgat balans we mugt eltip bermek! 🎁',
        icon: '🎁',
        order: 1,
        target: 'wallet',
      ),
      TickerAnnouncement(
        id: 'default_2',
        text: 'Aşgabadyň iň çalt eltip bermek hyzmaty — tagamyňyz gyzgyn gelsin! ⚡',
        icon: '⚡',
        order: 2,
        target: 'fast_delivery',
      ),
      TickerAnnouncement(
        id: 'default_3',
        text: 'Saýlanan meşhur restoranlarda 20%-e çenli ýörite arzanladyşlar! 🍕',
        icon: '🍕',
        order: 3,
        target: 'discounts',
      ),
      TickerAnnouncement(
        id: 'default_4',
        text: 'Dostuňy gelsin-e çagyr, bilelikde bonus balans gazan! 👥',
        icon: '👥',
        order: 4,
        target: 'referral',
      ),
    ];
  }

  static List<SlimBannerItem>? _cachedSlimBanners;
  static DateTime? _slimBannersCacheTime;

  Future<List<SlimBannerItem>> fetchSlimBanners({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedSlimBanners != null && _slimBannersCacheTime != null) {
      if (DateTime.now().difference(_slimBannersCacheTime!) < const Duration(minutes: 3)) {
        return _cachedSlimBanners!;
      }
    }
    try {
      debugPrint('ApiService: Fetching slim banners...');
      final snapshot = await FirebaseFirestore.instance
          .collection('slim_banners')
          .where('is_active', isEqualTo: true)
          .get();
      
      var list = snapshot.docs.map((doc) => SlimBannerItem.fromFirestore(doc)).toList();
      list.sort((a, b) => a.order.compareTo(b.order));
      if (list.isEmpty) {
        list = _getDefaultSlimBanners();
      }
      _cachedSlimBanners = list;
      _slimBannersCacheTime = DateTime.now();
      return list;
    } catch (e) {
      debugPrint('ApiService: Error fetching slim banners: $e');
      return _getDefaultSlimBanners();
    }
  }

  static List<SlimBannerItem> _getDefaultSlimBanners() {
    return [
      SlimBannerItem(
        id: 'default_slim_1',
        subtitle: 'Ilkinji 3 sargydyňyzda jemi',
        discountTitle: '25 TMT SOWGAT',
        badgeText: '1-30 Sentýabr',
        tagTitle: 'GELSIN FIRSAT',
        couponCode: 'GELSIN25',
        foodAsset: 'assets/images/hamburger.png',
        bgStartColor: const Color(0xFF2E1065),
        bgEndColor: const Color(0xFF6D28D9),
        target: 'wallet',
        order: 1,
      ),
      SlimBannerItem(
        id: 'default_slim_2',
        subtitle: 'Aşgabat boýunça ýörite',
        discountTitle: 'MUGT ELTİP BERMEK',
        badgeText: '100% Çalt & Amatly',
        tagTitle: 'GURME LEZZET',
        couponCode: 'MUGT2026',
        foodAsset: 'assets/images/pizzade.png',
        bgStartColor: const Color(0xFF1E1B4B),
        bgEndColor: const Color(0xFF4338CA),
        target: 'wallet',
        order: 2,
      ),
    ];
  }

  Future<FlashDiscountCampaign> fetchFlashDiscount({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedFlashDiscount != null && _flashDiscountCacheTime != null) {
      if (DateTime.now().difference(_flashDiscountCacheTime!) < const Duration(minutes: 5)) {
        return _cachedFlashDiscount!;
      }
    }
    try {
      final doc = await FirebaseFirestore.instance
          .collection('flash_discounts')
          .doc('active_campaign')
          .get();
      final campaign = FlashDiscountCampaign.fromFirestore(doc);
      _cachedFlashDiscount = campaign;
      _flashDiscountCacheTime = DateTime.now();
      return campaign;
    } catch (e) {
      debugPrint('ApiService: Error fetching flash discount: $e');
      return FlashDiscountCampaign(
        isActive: true,
        title: 'TAGAMDA TIZ',
        titleTm: 'TAGAMDA TIZ',
        titleRu: 'ФЛЭШ СКИДКИ',
        titleTr: 'YEMEKTE FLAŞ',
        subtitle: 'minut içinde bu restoranlardan sargyt et, arzanladyşlary kap!',
        subtitleTm: 'minut içinde bu restoranlardan sargyt et, arzanladyşlary kap!',
        subtitleRu: 'минут закажите из этих ресторанов и получите скидку!',
        subtitleTr: 'içinde bu restoranlardan sipariş ver, indirimlerden birini kap!',
        durationMinutes: 15,
        allRestaurants: true,
        restaurantIds: const [],
        tiers: [
          FlashDiscountTier(min: 50, discount: 15),
          FlashDiscountTier(min: 100, discount: 30),
          FlashDiscountTier(min: 150, discount: 50),
          FlashDiscountTier(min: 200, discount: 70),
        ],
      );
    }
  }

  Stream<FlashDiscountCampaign> streamFlashDiscount() {
    return FirebaseFirestore.instance
        .collection('flash_discounts')
        .doc('active_campaign')
        .snapshots()
        .map((doc) => FlashDiscountCampaign.fromFirestore(doc));
  }

  Future<List<Restaurant>> fetchRestaurants({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedRestaurants != null && _restaurantsCacheTime != null) {
      if (DateTime.now().difference(_restaurantsCacheTime!) < const Duration(minutes: 5)) {
        return _cachedRestaurants!;
      }
    }
    if (!forceRefresh && _inFlightRestaurants != null) {
      return _inFlightRestaurants!;
    }

    final future = _fetchRestaurantsInternal();
    _inFlightRestaurants = future;
    try {
      final res = await future;
      _cachedRestaurants = res;
      _restaurantsCacheTime = DateTime.now();
      return res;
    } finally {
      _inFlightRestaurants = null;
    }
  }

  Future<List<Restaurant>> _fetchRestaurantsInternal() async {
    try {
      debugPrint('ApiService: Fetching restaurants and menus from Firestore...');
      
      Future<QuerySnapshot> fetchCol(String name, {Query Function(CollectionReference)? queryBuilder}) async {
        try {
          final ref = FirebaseFirestore.instance.collection(name);
          final q = queryBuilder != null ? queryBuilder(ref) : ref;
          return await q.get();
        } catch (e) {
          debugPrint('$name serverdan çekilemedi, cache deneniyor: $e');
          final ref = FirebaseFirestore.instance.collection(name);
          final q = queryBuilder != null ? queryBuilder(ref) : ref;
          try {
            return await q.get(const GetOptions(source: Source.cache));
          } catch (_) {
            return await ref.limit(0).get();
          }
        }
      }

      final snapshots = await Future.wait([
        fetchCol('Dukkanlar'),
        fetchCol('Menuler', queryBuilder: (ref) => ref.where('deleted', isEqualTo: false)),
        fetchCol('Bolgeler'),
        fetchCol('Yorumlar'),
      ]);

      final shopSnapshot = snapshots[0];
      final menuSnapshot = snapshots[1];
      final zoneSnapshot = snapshots[2];
      final reviewSnapshot = snapshots[3];

      // Menüleri shop_id'ye göre grupla
      Map<String, List<Map<String, dynamic>>> menuMap = {};
      for (var doc in menuSnapshot.docs) {
        var data = doc.data() as Map<String, dynamic>;
        String shopId = data['shop_id']?.toString() ?? '';
        if (shopId.isNotEmpty) {
          data['id'] = doc.id; // Ürün ID'si
          if (!menuMap.containsKey(shopId)) {
            menuMap[shopId] = [];
          }
          menuMap[shopId]!.add(data);
        }
      }

      // Bölgeleri shop_id'ye göre grupla
      Map<String, List<Map<String, dynamic>>> zoneMap = {};
      for (var doc in zoneSnapshot.docs) {
        var data = doc.data() as Map<String, dynamic>;
        String shopId = data['shop_id']?.toString() ?? '';
        if (shopId.isNotEmpty) {
          data['id'] = doc.id; // Bölge ID'si
          if (!zoneMap.containsKey(shopId)) {
            zoneMap[shopId] = [];
          }
          zoneMap[shopId]!.add(data);
        }
      }


      Map<String, List<double>> reviewRatingsMap = {};
      for (var doc in reviewSnapshot.docs) {
        var rdata = doc.data() as Map<String, dynamic>;
        double r = (rdata['rating'] as num?)?.toDouble() ?? 0.0;
        if (r > 0) {
          for (var key in [rdata['shopId'], rdata['shop_id'], rdata['restaurantId']]) {
            if (key != null) {
              String k = key.toString().trim();
              if (k.isNotEmpty) {
                reviewRatingsMap.putIfAbsent(k, () => []).add(r);
              }
            }
          }
        }
      }
      
      if (shopSnapshot.docs.isNotEmpty) {
        debugPrint('ApiService: ${shopSnapshot.docs.length} restaurants found.');
        final finalRestaurants = shopSnapshot.docs.where((doc) {
           var data = doc.data() as Map<String, dynamic>;
           if (data['deleted'] == true) return false;
           final bType = (data['businessType'] ?? '').toString().toLowerCase();
           final cType = (data['cuisineType'] ?? '').toString().toLowerCase();
           final name = (data['restaurantName'] ?? data['name'] ?? data['İsim'] ?? '').toString().toLowerCase().trim();
           final isTaxi = data['isTaxi'] == true || bType == 'taxi' || bType == 'taksi' || cType.contains('taxi') || cType.contains('taksi') || name.contains('taxi') || name.contains('taksi');
           if (isTaxi) return false;
           final isWater = data['isWater'] == true ||
               bType == 'su' ||
               bType == 'water' ||
               bType == 'gelsin_su' ||
               cType == 'su' ||
               cType == 'water' ||
               cType == 'suw' ||
               name.contains('gelsin su') ||
               name.contains('su paýlaýyş') ||
               name.contains('suw paýlaýjy') ||
               doc.id == '+99364550003' ||
               doc.id == 'store_gelsin_su_official' ||
               doc.id == 'gelsin_su';
           if (isWater) return false;
           if (bType == 'market' || bType == 'bakkal') return false;
           if (cType.contains('market') || cType.contains('bakkal')) return false;
           if (name.contains('market') || name.contains('bakkal')) return false;
           if (doc.id == '+99364527845' || doc.id == '+99364550001' || doc.id == '+99364550002' || doc.id == '+99364550003' || doc.id == 'gelsin_market' || doc.id == 'gelsin_taxi' || doc.id == 'gelsin_su') return false;

           // Hatalı / Bilinmeyen / Boş / Test restoranları engelle ve Firestore'da sil:
           if (name.isEmpty ||
               name == 'bilinmeyen restoran' ||
               name.contains('bilinmeyen') ||
               name.contains('unknown') ||
               name == 'restoran' ||
               doc.id.toLowerCase().contains('unknown') ||
               doc.id.toLowerCase().contains('bilinmeyen') ||
               doc.id.toLowerCase().contains('test')) {
             try {
               FirebaseFirestore.instance.collection('Dukkanlar').doc(doc.id).update({'deleted': true});
             } catch (_) {}
             return false;
           }
           return true;
        }).map((doc) {
           var rawData = doc.data() as Map<String, dynamic>;
           var data = Map<String, dynamic>.from(rawData);
           String phone = data['phone']?.toString() ?? '';
           String mugutId = data['mugut_id']?.toString() ?? doc.id;
           
           // Web paneli hem phone hem mugut_id ile menü kaydedebiliyor
           List<Map<String, dynamic>> shopMenus = [];
           if (menuMap.containsKey(phone) && phone.isNotEmpty) shopMenus.addAll(menuMap[phone]!);
           if (menuMap.containsKey(mugutId) && mugutId != phone && mugutId.isNotEmpty) shopMenus.addAll(menuMap[mugutId]!);
           if (menuMap.containsKey(doc.id) && doc.id != mugutId && doc.id != phone) shopMenus.addAll(menuMap[doc.id]!);
           
           List<dynamic> existingList = [];
           if (data['menu'] is List) {
             existingList = List.from(data['menu']);
           } else if (data['Menü'] is List) {
             existingList = List.from(data['Menü']);
           }
           existingList.addAll(shopMenus);
           data['menu'] = existingList;

           // Bölgeleri ekle
           List<Map<String, dynamic>> shopZones = [];
           if (zoneMap.containsKey(phone) && phone.isNotEmpty) shopZones.addAll(zoneMap[phone]!);
           if (zoneMap.containsKey(mugutId) && mugutId != phone && mugutId.isNotEmpty) shopZones.addAll(zoneMap[mugutId]!);
           if (zoneMap.containsKey(doc.id) && doc.id != mugutId && doc.id != phone) shopZones.addAll(zoneMap[doc.id]!);
           data['deliveryZones'] = shopZones;

           // Yorumlardan ortalama puan ve değerlendirme sayısını hesapla
           List<double> shopRatings = [];
           if (reviewRatingsMap.containsKey(phone) && phone.isNotEmpty) shopRatings.addAll(reviewRatingsMap[phone]!);
           if (reviewRatingsMap.containsKey(mugutId) && mugutId != phone && mugutId.isNotEmpty) shopRatings.addAll(reviewRatingsMap[mugutId]!);
           if (reviewRatingsMap.containsKey(doc.id) && doc.id != mugutId && doc.id != phone) shopRatings.addAll(reviewRatingsMap[doc.id]!);

           if (shopRatings.isNotEmpty) {
             double avg = shopRatings.reduce((a, b) => a + b) / shopRatings.length;
             data['rating'] = avg.toStringAsFixed(1);
             data['reviewCount'] = shopRatings.length;
           } else {
             data['rating'] = '0.0';
             data['reviewCount'] = 0;
           }

           return mapFirestoreToRestaurant(data, doc.id);
        }).toList();

        // Tekrarlanan restoranları temizle (aynı telefon / docId kayıtlarını tekilleştir, farklı restoranları isim aynı olsa bile koru)
        final Map<String, Restaurant> uniqueRestaurants = {};
        for (var res in finalRestaurants) {
          final phoneDigits = (res.phone ?? '').replaceAll(RegExp(r'[^0-9]'), '');
          final key = phoneDigits.length >= 8
              ? 'phone_${phoneDigits.substring(phoneDigits.length - 8)}'
              : 'doc_${res.docId ?? res.id}';
          if (!uniqueRestaurants.containsKey(key)) {
            uniqueRestaurants[key] = res;
          } else {
            final bool mergedIsOpen = uniqueRestaurants[key]!.isOpen && res.isOpen;
            final existingDocId = uniqueRestaurants[key]!.docId ?? uniqueRestaurants[key]!.id;
            final currentDocId = res.docId ?? res.id;
            if (existingDocId.startsWith('mugut_') && !currentDocId.startsWith('mugut_')) {
              uniqueRestaurants[key] = res.copyWith(isOpen: mergedIsOpen);
            } else {
              uniqueRestaurants[key] = uniqueRestaurants[key]!.copyWith(isOpen: mergedIsOpen);
            }
          }
        }
        final deduplicatedRestaurants = uniqueRestaurants.values.toList();

        // Açık olan restoranlar önce, kapalı olanlar en altta
        deduplicatedRestaurants.sort((a, b) {
          if (a.isOpen && !b.isOpen) return -1;
          if (!a.isOpen && b.isOpen) return 1;
          return 0;
        });
        return deduplicatedRestaurants;
      }
    } catch (e) {
      debugPrint('ApiService: fetchRestaurants Firestore error: $e');
    }
    return [];
  }

  Stream<List<Restaurant>> getRestaurantsStream() {
    final controller = _ensureSharedRestaurantsController();
    return Stream<List<Restaurant>>.multi((sink) {
      if (_cachedRestaurants != null && _cachedRestaurants!.isNotEmpty) {
        sink.add(_cachedRestaurants!);
      }
      final sub = controller.stream.listen(
        sink.add,
        onError: sink.addError,
        onDone: sink.close,
      );
      sink.onCancel = sub.cancel;
    }, isBroadcast: true);
  }

  StreamController<List<Restaurant>> _ensureSharedRestaurantsController() {
    if (_sharedRestaurantsController != null &&
        !_sharedRestaurantsController!.isClosed) {
      return _sharedRestaurantsController!;
    }

    late StreamController<List<Restaurant>> controller;

    void updateCombined() {
      if (controller.isClosed) return;
      final lastShopSnapshot = _lastSharedShopSnapshot;
      final lastMenuSnapshot = _lastSharedMenuSnapshot;
      final lastZoneSnapshot = _lastSharedZoneSnapshot;
      if (lastShopSnapshot == null) return;

      try {
        final shopDocs = lastShopSnapshot!.docs;
        final menuDocs = lastMenuSnapshot?.docs ?? [];
        final zoneDocs = lastZoneSnapshot?.docs ?? [];

        // Menüleri shop_id'ye göre grupla
        final Map<String, List<Map<String, dynamic>>> menuMap = {};
        for (var doc in menuDocs) {
          final data = doc.data() as Map<String, dynamic>;
          if (data['deleted'] == true) continue;
          final shopId = data['shop_id']?.toString() ?? '';
          if (shopId.isNotEmpty) {
            data['id'] = doc.id;
            menuMap.putIfAbsent(shopId, () => []).add(data);
          }
          final phone = data['phone']?.toString() ?? '';
          if (phone.isNotEmpty && phone != shopId) {
            data['id'] = doc.id;
            menuMap.putIfAbsent(phone, () => []).add(data);
          }
          final docId = data['doc_id']?.toString() ?? '';
          if (docId.isNotEmpty && docId != shopId && docId != phone) {
            data['id'] = doc.id;
            menuMap.putIfAbsent(docId, () => []).add(data);
          }
        }

        // Bölgeleri shop_id'ye göre grupla
        final Map<String, List<Map<String, dynamic>>> zoneMap = {};
        for (var doc in zoneDocs) {
          final data = doc.data() as Map<String, dynamic>;
          final shopId = data['shop_id']?.toString() ?? '';
          if (shopId.isNotEmpty) {
            data['id'] = doc.id;
            zoneMap.putIfAbsent(shopId, () => []).add(data);
          }
        }

        final streamRestaurants = shopDocs.where((doc) {
          var data = doc.data() as Map<String, dynamic>;
          if (data['deleted'] == true) return false;
          final bType = (data['businessType'] ?? '').toString().toLowerCase();
          final cType = (data['cuisineType'] ?? '').toString().toLowerCase();
          final rawRName = (data['restaurantName'] ?? '').toString().trim();
          final rawName = (data['name'] ?? data['İsim'] ?? '').toString().trim();
          final name = (rawRName.isNotEmpty ? rawRName : rawName).toLowerCase();
          final isTaxi = data['isTaxi'] == true || bType == 'taxi' || bType == 'taksi' || cType.contains('taxi') || cType.contains('taksi') || name.contains('taxi') || name.contains('taksi');
          if (isTaxi) return false;
          final isWater = data['isWater'] == true ||
              bType == 'su' ||
              bType == 'water' ||
              bType == 'gelsin_su' ||
              cType == 'su' ||
              cType == 'water' ||
              cType == 'suw' ||
              name.contains('gelsin su') ||
              name.contains('su paýlaýyş') ||
              name.contains('suw paýlaýjy') ||
              doc.id == '+99364550003' ||
              doc.id == 'store_gelsin_su_official' ||
              doc.id == 'gelsin_su';
          if (isWater) return false;
          if (bType == 'market' || bType == 'bakkal') return false;
          if (cType.contains('market') || cType.contains('bakkal')) return false;
          if (name.contains('market') || name.contains('bakkal')) return false;
          if (doc.id == '+99364527845' || doc.id == '+99364550001' || doc.id == '+99364550002' || doc.id == '+99364550003' || doc.id == 'gelsin_market' || doc.id == 'gelsin_taxi' || doc.id == 'gelsin_su') return false;
          if (name.isEmpty ||
              name == 'bilinmeyen restoran' ||
              name.contains('bilinmeyen') ||
              name.contains('unknown') ||
              name == 'restoran' ||
              doc.id.toLowerCase().contains('unknown') ||
              doc.id.toLowerCase().contains('bilinmeyen') ||
              doc.id.toLowerCase().contains('test')) {
            return false;
          }
          return true;
        }).map((doc) {
          var rawData = doc.data() as Map<String, dynamic>;
          var data = Map<String, dynamic>.from(rawData);
          String phone = data['phone']?.toString() ?? '';
          String mugutId = data['mugut_id']?.toString() ?? doc.id;

          List<Map<String, dynamic>> shopMenus = [];
          if (menuMap.containsKey(phone) && phone.isNotEmpty) shopMenus.addAll(menuMap[phone]!);
          if (menuMap.containsKey(mugutId) && mugutId != phone && mugutId.isNotEmpty) shopMenus.addAll(menuMap[mugutId]!);
          if (menuMap.containsKey(doc.id) && doc.id != mugutId && doc.id != phone) shopMenus.addAll(menuMap[doc.id]!);

          final Map<String, Map<String, dynamic>> combinedMenu = {};
          if (data['menu'] is List) {
            for (var m in data['menu']) {
              if (m is Map) {
                final mKey = (m['id'] ?? m['name'] ?? '').toString().toLowerCase().trim();
                if (mKey.isNotEmpty) combinedMenu[mKey] = Map<String, dynamic>.from(m);
              }
            }
          } else if (data['Menü'] is List) {
            for (var m in data['Menü']) {
              if (m is Map) {
                final mKey = (m['id'] ?? m['name'] ?? '').toString().toLowerCase().trim();
                if (mKey.isNotEmpty) combinedMenu[mKey] = Map<String, dynamic>.from(m);
              }
            }
          }
          for (var m in shopMenus) {
            final mKey = (m['id'] ?? m['name'] ?? '').toString().toLowerCase().trim();
            if (mKey.isNotEmpty) combinedMenu[mKey] = m;
          }
          data['menu'] = combinedMenu.values.toList();

          List<Map<String, dynamic>> shopZones = [];
          if (zoneMap.containsKey(phone) && phone.isNotEmpty) shopZones.addAll(zoneMap[phone]!);
          if (zoneMap.containsKey(mugutId) && mugutId != phone && mugutId.isNotEmpty) shopZones.addAll(zoneMap[mugutId]!);
          if (zoneMap.containsKey(doc.id) && doc.id != mugutId && doc.id != phone) shopZones.addAll(zoneMap[doc.id]!);
          data['deliveryZones'] = shopZones;

          return mapFirestoreToRestaurant(data, doc.id);
        }).toList();

        // Tekrarlanan restoranları temizle (aynı telefon / docId kayıtlarını tekilleştir, farklı restoranları isim aynı olsa bile koru)
        final Map<String, Restaurant> uniqueRestaurants = {};
        for (var res in streamRestaurants) {
          final phoneDigits = (res.phone ?? '').replaceAll(RegExp(r'[^0-9]'), '');
          final key = phoneDigits.length >= 8
              ? 'phone_${phoneDigits.substring(phoneDigits.length - 8)}'
              : 'doc_${res.docId ?? res.id}';
          if (!uniqueRestaurants.containsKey(key)) {
            uniqueRestaurants[key] = res;
          } else {
            final bool mergedIsOpen = uniqueRestaurants[key]!.isOpen && res.isOpen;
            final existingDocId = uniqueRestaurants[key]!.docId ?? uniqueRestaurants[key]!.id;
            final currentDocId = res.docId ?? res.id;
            if (existingDocId.startsWith('mugut_') && !currentDocId.startsWith('mugut_')) {
              uniqueRestaurants[key] = res.copyWith(isOpen: mergedIsOpen);
            } else {
              uniqueRestaurants[key] = uniqueRestaurants[key]!.copyWith(isOpen: mergedIsOpen);
            }
          }
        }
        final deduplicatedStream = uniqueRestaurants.values.toList();

        deduplicatedStream.sort((a, b) {
          if (a.isOpen && !b.isOpen) return -1;
          if (!a.isOpen && b.isOpen) return 1;
          return 0;
        });

        _cachedRestaurants = deduplicatedStream;
        _restaurantsCacheTime = DateTime.now();
        if (!controller.isClosed) {
          controller.add(deduplicatedStream);
        }
      } catch (e) {
        debugPrint('Error combining restaurant stream: $e');
      }
    }

    void scheduleCombine() {
      _sharedCombineDebounce?.cancel();
      _sharedCombineDebounce = Timer(
        const Duration(milliseconds: 180),
        updateCombined,
      );
    }

    controller = StreamController<List<Restaurant>>.broadcast(
      onListen: () {
        _sharedShopsSub?.cancel();
        _sharedMenuSub?.cancel();
        _sharedZoneSub?.cancel();
        _sharedCombineDebounce?.cancel();

        _sharedShopsSub = FirebaseFirestore.instance
            .collection('Dukkanlar')
            .snapshots()
            .listen((snap) {
          _lastSharedShopSnapshot = snap;
          scheduleCombine();
        }, onError: (e) {
          if (!controller.isClosed) controller.addError(e);
        });

        _sharedMenuSub = FirebaseFirestore.instance
            .collection('Menuler')
            .snapshots()
            .listen((snap) {
          _lastSharedMenuSnapshot = snap;
          scheduleCombine();
        }, onError: (e) {
          debugPrint("Menuler stream error: $e");
        });

        _sharedZoneSub = FirebaseFirestore.instance
            .collection('Bolgeler')
            .snapshots()
            .listen((snap) {
          _lastSharedZoneSnapshot = snap;
          scheduleCombine();
        }, onError: (e) {
          debugPrint("Bolgeler stream error: $e");
        });
      },
      onCancel: () {
        _sharedCombineDebounce?.cancel();
        _sharedCombineDebounce = null;
        _sharedShopsSub?.cancel();
        _sharedShopsSub = null;
        _sharedMenuSub?.cancel();
        _sharedMenuSub = null;
        _sharedZoneSub?.cancel();
        _sharedZoneSub = null;
      },
    );

    _sharedRestaurantsController = controller;
    return controller;
  }

  Future<bool> placeOrder(Map<String, dynamic> orderData) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/orders'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(orderData),
      ).timeout(const Duration(seconds: 15));

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      debugPrint('ApiService: Sipariş gönderilemedi: $e');
      return false;
    }
  }

  Future<bool> sendSupportMessage(Map<String, dynamic> messageData) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/support/message'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(messageData),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint("Destek mesajı gönderme hatası: $e");
      return false;
    }
  }

  Future<List<dynamic>> getSupportMessages(String uid) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/support/messages/$uid'),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint("Destek mesajları çekme hatası: $e");
    }
    return [];
  }

  Future<List<dynamic>> fetchReviews(String shopId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/reviews/$shopId'),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint("Yorumları çekme hatası: $e");
    }
    return [];
  }

  Future<bool> submitReview(String shopId, Map<String, dynamic> reviewData) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/reviews/$shopId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(reviewData),
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      debugPrint("Yorum gönderme hatası: $e");
      return false;
    }
  }

  Restaurant mapFirestoreToRestaurant(Map<String, dynamic> data, String docId) {
    // Firestore'da menü (yemekler) genellikle bir liste olarak tutulur.
    List<Food> parsedMenu = [];
    
    var menuData = data['menu'];
    if (menuData is List) {
      parsedMenu = menuData.map<Food>((item) {
        if (item is Map) {
          // Fiyatı string ya da numara olabilme ihtimaline karşı güvenli parse
          double parsedPrice = 0.0;
          if (item['price'] != null) {
            parsedPrice = double.tryParse(item['price'].toString()) ?? 0.0;
          } else if (item['Fiyat'] != null) {
            parsedPrice = double.tryParse(item['Fiyat'].toString()) ?? 0.0;
          }

          String foodImageUrl = item['image_url'] ?? item['imageUrl'] ?? item['Resim'] ?? '';
          if (foodImageUrl.startsWith('static/')) {
            foodImageUrl = '$baseUrl/$foodImageUrl';
          }

          return Food(
             id: item['id']?.toString() ?? item['name']?.toString().toLowerCase().replaceAll(' ', '_') ?? 'unknown_food',
             name: item['name'] ?? item['İsim'] ?? '',
             description: item['description'] ?? item['Açıklama'] ?? '',
             price: parsedPrice,
             imageUrl: foodImageUrl,
             isCampaign: item['isCampaign'] == true || item['is_campaign'] == true || item['kampanya'] == true,
             oldPrice: double.tryParse(item['oldPrice']?.toString() ?? item['old_price']?.toString() ?? item['eski_fiyat']?.toString() ?? item['eskiFiyat']?.toString() ?? ''),
             isDailyOffer: item['isDailyOffer'] == true || item['is_daily_offer'] == true || item['gunun_menusu'] == true || item['gunun_teklifi'] == true,
             isGelsinExclusive: item['isGelsinExclusive'] == true || item['is_gelsin_exclusive'] == true || item['dineGelsinde'] == true,
             exclusiveApproved: item['exclusiveApproved'] == true || item['exclusive_approved'] == true || item['exclusiveStatus'] == 'approved',
             category: item['category']?.toString() ?? item['kategori']?.toString() ?? item['Kategori']?.toString() ?? '',
          );
        }
        return Food(id: 'unknown', name: 'Bilinmeyen Ürün', description: '', price: 0.0, imageUrl: '');
      }).toList();
    }

    // Görüntü URL'si (Panel logoUrl kullanıyor; resim yüklenmemişse boş bırak)
    final String resName = (data['name'] ?? data['restaurantName'] ?? data['Dükkan Adı'] ?? '').toString();
    final String rawLogo = [
      data['logoUrl'],
      data['Resim'],
      data['imageUrl'],
    ].map((e) => e?.toString().trim() ?? '').firstWhere((s) => s.isNotEmpty, orElse: () => '');
    String imageUrl = rawLogo.contains('photo-1546069901-ba9599a7e63c') ? '' : rawLogo;
    if (imageUrl.isEmpty && (resName.toLowerCase().contains('mugt') || resName.toLowerCase().contains('mugut'))) {
      imageUrl = 'assets/images/mugt_restoran_logo.png';
    }
    if (imageUrl.startsWith('static/')) {
      imageUrl = '$baseUrl/$imageUrl';
    }

    double parsedMinOrder = 0.0;
    for (final rawMin in [
      data['minOrderAmount'],
      data['minOrder'],
      data['minOrderValue'],
      data['Minimum Sipariş Tutarı'],
    ]) {
      if (rawMin != null) {
        final v = double.tryParse(rawMin.toString()) ?? 0.0;
        if (v > 0) {
          parsedMinOrder = v;
          break;
        }
      }
    }

    final String? openingTime = data['openingTime']?.toString() ?? data['acilisSaati']?.toString() ?? data['Açılış Saati']?.toString();
    final String? closingTime = data['closingTime']?.toString() ?? data['kapanisSaati']?.toString() ?? data['Kapanış Saati']?.toString();
    final String statusStr = (data['status'] ?? '').toString().toLowerCase().trim();
    final bool statusClosed = statusStr == 'closed' || statusStr == 'kapali' || statusStr == 'kapalı' || statusStr == 'yapyk' || statusStr == 'ýapyk';
    bool penaltyClosed = false;
    final dynamic rawPenaltyUntil = data['penaltyClosedUntil'];
    if (rawPenaltyUntil != null) {
      DateTime? until;
      if (rawPenaltyUntil is Timestamp) {
        until = rawPenaltyUntil.toDate();
      } else if (rawPenaltyUntil is DateTime) {
        until = rawPenaltyUntil;
      } else if (rawPenaltyUntil is String && rawPenaltyUntil.trim().isNotEmpty) {
        until = DateTime.tryParse(rawPenaltyUntil.trim());
      }
      if (until != null && DateTime.now().isBefore(until)) {
        penaltyClosed = true;
      }
    }
    final bool databaseIsOpen = (data['isOpen'] != false &&
        data['isOpen'] != 'false' &&
        data['isOpen'] != 0 &&
        data['isOpen'] != '0' &&
        data['is_open'] != false &&
        data['is_open'] != 'false' &&
        !penaltyClosed &&
        !statusClosed);
    final bool autoOpenClose = data['autoOpenClose'] == true || data['autoSchedule'] == true;
    final String? manualOverrideSig = data['manualScheduleOverrideSig']?.toString().trim();
    final bool isOpen = _checkIsOpen(
      openingTime,
      closingTime,
      databaseIsOpen,
      autoOpenClose: autoOpenClose,
      manualOverrideSig: manualOverrideSig,
    );

    final double? latitude = (data['latitude'] as num?)?.toDouble() ?? (data['lat'] as num?)?.toDouble();
    final double? longitude = (data['longitude'] as num?)?.toDouble() ?? (data['lng'] as num?)?.toDouble();
    String city = data['city']?.toString() ?? data['region']?.toString() ?? data['saher']?.toString() ?? data['sehir']?.toString() ?? data['welayat']?.toString() ?? data['welaýat']?.toString() ?? data['Bölge']?.toString() ?? '';
    String address = data['address']?.toString() ?? data['adres']?.toString() ?? '';

    String rawCityLower = city.toLowerCase().replaceAll('ş', 's').replaceAll('ý', 'y').replaceAll('ı', 'i');
    String rawAddressLower = address.toLowerCase().replaceAll('ş', 's').replaceAll('ý', 'y').replaceAll('ı', 'i');
    
    if (rawCityLower.contains('balkanabat') || rawAddressLower.contains('balkanabat')) {
      city = 'Balkanabat';
    } else if (rawCityLower.contains('turkmenbasi') || rawCityLower.contains('turkmenbasy') || rawCityLower.contains('turkmenbashy') ||
        rawAddressLower.contains('turkmenbasi') || rawAddressLower.contains('turkmenbasy') || rawAddressLower.contains('turkmenbashy')) {
      city = 'Türkmenbaşı';
    } else if (rawCityLower.contains('balkan') || rawAddressLower.contains('balkan')) {
      city = 'Balkan';
    } else if (rawCityLower.contains('serdar') || rawAddressLower.contains('serdar')) {
      city = 'Serdar';
    } else if (rawCityLower.contains('bereket') || rawAddressLower.contains('bereket')) {
      city = 'Bereket';
    } else if (rawCityLower.contains('mary') || rawAddressLower.contains('mary')) {
      city = 'Mary';
    } else if (rawCityLower.contains('dasoguz') || rawAddressLower.contains('dasoguz')) {
      city = 'Daşoguz';
    } else if (rawCityLower.contains('turkmenabat') || rawAddressLower.contains('turkmenabat') || rawCityLower.contains('lebap') || rawAddressLower.contains('lebap')) {
      city = 'Türkmenabat';
    } else if (rawCityLower.contains('ahal') || rawAddressLower.contains('ahal') || rawCityLower.contains('anew') || rawAddressLower.contains('anew')) {
      city = 'Ahal';
    } else if (rawCityLower.contains('asgabat') || rawAddressLower.contains('asgabat')) {
      city = 'Aşgabat';
    } else if (city.isEmpty) {
      if (longitude != null && longitude < 57.0 && latitude != null && latitude > 38.0) {
        city = 'Balkan';
      } else {
        city = 'Aşgabat';
      }
    }

    if (address.isEmpty) {
      address = city;
    }

    final List<String> deliveryDistricts = (data['deliveryDistricts'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [];

    final List<DeliveryZone> parsedDeliveryZones = [];
    if (data['deliveryZones'] != null && data['deliveryZones'] is List) {
      for (var z in data['deliveryZones']) {
        if (z is Map) {
          final map = Map<String, dynamic>.from(z);
          parsedDeliveryZones.add(DeliveryZone.fromMap(map, map['id']?.toString() ?? ''));
        }
      }
    }

    final double parsedDeliveryFee = double.tryParse(data['deliveryFee']?.toString() ?? '') ??
        double.tryParse(data['teslimatUcreti']?.toString() ?? '') ??
        double.tryParse(data['delivery_fee']?.toString() ?? '') ??
        0.0;

    return Restaurant(
      id: data['id']?.toString() ?? data['mugut_id']?.toString() ?? docId,
      docId: docId,
      phone: data['phone']?.toString(),
      mugutId: data['mugut_id']?.toString() ?? docId,
      name: data['restaurantName'] ?? data['name'] ?? data['İsim'] ?? 'Bilinmeyen Restoran',
      imageUrl: imageUrl,
      rating: data['rating']?.toString() ?? '0.0',
      deliveryTime: data['deliveryTime']?.toString() ?? '30-45dk',
      category: data['category'] ?? 'Genel',
      minOrderAmount: parsedMinOrder,
      menu: parsedMenu,
      isOpen: isOpen,
      openingTime: openingTime,
      closingTime: closingTime,
      latitude: latitude,
      longitude: longitude,
      city: city,
      address: address,
      deliveryDistricts: deliveryDistricts,
      deliveryZones: parsedDeliveryZones,
      deliveryFee: parsedDeliveryFee,
      reviewCount: (data['reviewCount'] as num?)?.toInt() ?? 0,
      isTrending: data['isTrending'] == true || data['trend'] == true || data['meshur'] == true,
      specialOfferActive: data['specialOfferActive'] == true || data['hasSpecialOffer'] == true,
      specialOfferText: data['specialOfferText']?.toString() ?? data['special_offer_text']?.toString(),
      specialOfferMinAmount: (data['specialOfferMinAmount'] as num?)?.toDouble() ?? (data['specialOfferMin'] as num?)?.toDouble() ?? (data['special_offer_min'] as num?)?.toDouble() ?? 300.0,
      specialOfferDiscount: (data['specialOfferDiscount'] as num?)?.toDouble() ?? (data['special_offer_discount'] as num?)?.toDouble() ?? 0.0,
      specialOfferType: data['specialOfferType']?.toString() ?? data['special_offer_type']?.toString(),
      businessType: (data['businessType'] ?? data['type'] ?? (docId == '+99364550001' || docId == 'gelsin_market' ? 'market' : 'restaurant')).toString(),
    );
  }

  bool _checkIsOpen(
    String? openingTime,
    String? closingTime,
    bool databaseIsOpen, {
    bool autoOpenClose = false,
    String? manualOverrideSig,
  }) {
    if (!databaseIsOpen) return false;
    if (openingTime == null || closingTime == null || openingTime.trim().isEmpty || closingTime.trim().isEmpty) {
      return true; // Default to open
    }

    try {
      final now = DateTime.now();
      final currentHour = now.hour;
      final currentMinute = now.minute;

      final openParts = openingTime.split(':');
      final closeParts = closingTime.split(':');
      if (openParts.length != 2 || closeParts.length != 2) return true;

      final openHour = int.parse(openParts[0].trim());
      final openMinute = int.parse(openParts[1].trim());

      final closeHour = int.parse(closeParts[0].trim());
      final closeMinute = int.parse(closeParts[1].trim());

      final nowMin = currentHour * 60 + currentMinute;
      final openMin = openHour * 60 + openMinute;
      final closeMin = closeHour * 60 + closeMinute;

      final bool withinHours;
      if (openMin == closeMin) {
        withinHours = true;
      } else if (closeMin > openMin) {
        // Daytime range (e.g. 08:00 to 22:00)
        withinHours = nowMin >= openMin && nowMin < closeMin;
      } else {
        // Overnight range (e.g. 22:00 to 03:00)
        withinHours = nowMin >= openMin || nowMin < closeMin;
      }

      if (withinHours) return true;

      // Preserve explicit merchant manual open override after scheduled closing time
      final dayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final expectedSig = '$dayStr|${openingTime.trim()}-${closingTime.trim()}|false';
      if (manualOverrideSig != null && manualOverrideSig.isNotEmpty) {
        if (manualOverrideSig == expectedSig ||
            (autoOpenClose && manualOverrideSig.startsWith('$dayStr|'))) {
          return true;
        }
      }
      return false;
    } catch (e) {
      debugPrint("Açılış/Kapanış saati ayrıştırma hatası: $e");
      return true;
    }
  }

  Future<List<Campaign>> fetchCampaigns({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedCampaigns != null && _campaignsCacheTime != null) {
      if (DateTime.now().difference(_campaignsCacheTime!) < const Duration(minutes: 5)) {
        return _cachedCampaigns!;
      }
    }
    if (!forceRefresh && _inFlightCampaigns != null) {
      return _inFlightCampaigns!;
    }

    final future = _fetchCampaignsInternal();
    _inFlightCampaigns = future;
    try {
      final res = await future;
      _cachedCampaigns = res;
      _campaignsCacheTime = DateTime.now();
      return res;
    } finally {
      _inFlightCampaigns = null;
    }
  }

  Future<List<Campaign>> _fetchCampaignsInternal() async {
    try {
      debugPrint('ApiService: Fetching active campaigns from Kampanyalar collection...');
      final snapshot = await FirebaseFirestore.instance
          .collection('Kampanyalar')
          .get();
          
      return snapshot.docs
          .map((doc) => Campaign.fromFirestore(doc))
          .where((c) => c.isActive && c.imageUrl != null && c.imageUrl!.isNotEmpty)
          .toList();
    } catch (e) {
      debugPrint('ApiService: fetchCampaigns error: $e');
      return <Campaign>[];
    }
  }

  static bool isValidActiveShopData(Map<String, dynamic>? data) {
    if (data == null || data['deleted'] == true) return false;
    final rawName = (data['restaurantName'] ?? data['name'] ?? data['İsim'] ?? '').toString().trim();
    if (rawName.isEmpty) return false;
    final lower = rawName.toLowerCase();
    return lower != 'bilinmeyen restoran' && !lower.contains('bilinmeyen') && !lower.contains('unknown');
  }

  DocumentSnapshot<Map<String, dynamic>>? _pickBestShopDoc(
    Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final validDocs = docs.where((d) => isValidActiveShopData(d.data())).toList();
    if (validDocs.isEmpty) return null;
    for (final d in validDocs) {
      if (!d.id.startsWith('mugut_')) return d;
    }
    return validDocs.first;
  }

  /// Restoran veya marketi ID/isim üzerinden harita teslimat bölgeleriyle (Bolgeler) birlikte çeker
  Future<Restaurant?> fetchShopOrRestaurant(String? id, {String? name}) async {
    if ((id == null || id.isEmpty) && (name == null || name.isEmpty)) return null;

    final String cleanTargetDigits = (id ?? '').replaceAll(RegExp(r'[^0-9]'), '');

    // 1. Önce cachedRestaurants'ta kesin ID eşleşmesi ara (isim çakışmalarını önlemek için isimden önce!)
    final bool hasId = id != null && id.trim().isNotEmpty;
    if (cachedRestaurants != null) {
      if (hasId) {
        final String cleanId = id.trim();
        for (var r in cachedRestaurants!) {
          final rPhoneDigits = (r.phone ?? '').replaceAll(RegExp(r'[^0-9]'), '');
          if (r.id == cleanId ||
              r.docId == cleanId ||
              r.mugutId == cleanId ||
              r.phone == cleanId ||
              (cleanTargetDigits.length >= 8 && rPhoneDigits == cleanTargetDigits)) {
            return r;
          }
        }
      } else if (name != null && name.trim().isNotEmpty) {
        final String targetName = name.toLowerCase().trim();
        for (var r in cachedRestaurants!) {
          if (r.name.toLowerCase().trim() == targetName) {
            return r;
          }
        }
      }
    }

    // 2. Dukkanlar koleksiyonundan çek (Restoran veya Market; silinmiş/boş stub belgeleri atla)
    try {
      DocumentSnapshot<Map<String, dynamic>>? shopDoc;
      if (id != null && id.isNotEmpty) {
        final String cleanId = id.replaceAll('+', '').trim();
        final String plusId = cleanId.isNotEmpty ? '+$cleanId' : id;
        for (final candId in {id, cleanId, plusId}) {
          if (candId.isEmpty) continue;
          final doc = await FirebaseFirestore.instance.collection('Dukkanlar').doc(candId).get();
          if (doc.exists && isValidActiveShopData(doc.data())) {
            shopDoc = doc;
            break;
          }
        }
      }
      if (shopDoc == null && id != null && id.isNotEmpty) {
        final q = await FirebaseFirestore.instance.collection('Dukkanlar').where('mugut_id', isEqualTo: id).get();
        shopDoc = _pickBestShopDoc(q.docs);
      }
      if (shopDoc == null && id != null && id.isNotEmpty) {
        final q = await FirebaseFirestore.instance.collection('Dukkanlar').where('id', isEqualTo: id).get();
        shopDoc = _pickBestShopDoc(q.docs);
      }
      if (shopDoc == null && id != null && id.isNotEmpty) {
        final String cleanId = id.replaceAll('+', '').trim();
        final String plusId = cleanId.isNotEmpty ? '+$cleanId' : id;
        for (final candPhone in {id, cleanId, plusId}) {
          if (candPhone.isEmpty) continue;
          final q = await FirebaseFirestore.instance.collection('Dukkanlar').where('phone', isEqualTo: candPhone).get();
          final picked = _pickBestShopDoc(q.docs);
          if (picked != null) {
            shopDoc = picked;
            break;
          }
        }
      }
      if (shopDoc == null && name != null && name.isNotEmpty) {
        final q = await FirebaseFirestore.instance.collection('Dukkanlar').where('restaurantName', isEqualTo: name).get();
        shopDoc = _pickBestShopDoc(q.docs);
      }
      if (shopDoc == null && name != null && name.isNotEmpty) {
        final q = await FirebaseFirestore.instance.collection('Dukkanlar').where('name', isEqualTo: name).get();
        shopDoc = _pickBestShopDoc(q.docs);
      }

      if (shopDoc != null && shopDoc.exists && isValidActiveShopData(shopDoc.data())) {
        final data = Map<String, dynamic>.from(shopDoc.data()!);
        final phone = (data['phone'] ?? '').toString().trim();
        final phoneNoPlus = phone.replaceAll('+', '').trim();
        final phoneWithPlus = phoneNoPlus.isNotEmpty ? '+$phoneNoPlus' : '';
        final mugutId = (data['mugut_id'] ?? '').toString().trim();
        final dataId = (data['id'] ?? '').toString().trim();
        final docId = shopDoc.id;

        // Bolgeler koleksiyonundan bu dükkana ait bölgeleri çek (tüm ID biçimleriyle)
        final Map<String, Map<String, dynamic>> uniqueZones = {};
        final zoneIds = {phone, phoneNoPlus, phoneWithPlus, mugutId, dataId, docId}..removeWhere((k) => k.isEmpty);
        for (var sid in zoneIds) {
          final zSnap = await FirebaseFirestore.instance.collection('Bolgeler').where('shop_id', isEqualTo: sid).get();
          for (var z in zSnap.docs) {
            final zd = Map<String, dynamic>.from(z.data());
            zd['id'] = z.id;
            uniqueZones[z.id] = zd;
          }
        }
        data['deliveryZones'] = uniqueZones.values.toList();
        return mapFirestoreToRestaurant(data, docId);
      }
    } catch (e) {
      debugPrint('ApiService fetchShopOrRestaurant error: $e');
    }
    return null;
  }
}
