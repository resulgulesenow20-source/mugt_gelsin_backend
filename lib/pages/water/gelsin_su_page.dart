import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';

import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/providers/cart_provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/address_provider.dart';
import 'package:mugut_gelsin/providers/region_provider.dart';
import 'package:mugut_gelsin/utils/region_filter_helper.dart';
import 'package:mugut_gelsin/widgets/cart_dialogs.dart';
import 'package:mugut_gelsin/pages/cart/cart_page.dart';
import 'package:mugut_gelsin/pages/home/widgets/region_selection_dialog.dart';

/// Su mağazası modeli
class WaterStore {
  final String id;
  final String name;
  final String nameRu;
  final String nameTr;
  final String subtitle;
  final String subtitleRu;
  final String subtitleTr;
  final double rating;
  final int reviewsCount;
  final String deliveryTime;
  final double deliveryFee;
  final double minOrderAmount;
  final String imageAsset;
  final List<String> tags;
  final List<String> tagsRu;
  final List<String> tagsTr;
  final bool isOpen;
  final List<WaterItem> products;
  final String city;
  final String region;
  final String address;
  final List<String> deliveryDistricts;

  const WaterStore({
    required this.id,
    required this.name,
    required this.nameRu,
    required this.nameTr,
    required this.subtitle,
    required this.subtitleRu,
    required this.subtitleTr,
    required this.rating,
    required this.reviewsCount,
    required this.deliveryTime,
    required this.deliveryFee,
    required this.minOrderAmount,
    required this.imageAsset,
    required this.tags,
    required this.tagsRu,
    required this.tagsTr,
    required this.isOpen,
    required this.products,
    this.city = 'Balkanabat',
    this.region = 'Balkan',
    this.address = '',
    this.deliveryDistricts = const [],
  });

  factory WaterStore.fromDukkan(DocumentSnapshot doc, List<WaterItem> standardProducts) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final name = (data['restaurantName'] ?? data['name'] ?? 'Suw Paýlaýjy').toString();
    final city = (data['city'] ?? data['region'] ?? 'Balkanabat').toString();
    final address = (data['address'] ?? '').toString();
    final rating = (data['rating'] as num?)?.toDouble() ?? 4.9;
    final reviewCount = (data['reviewCount'] as num?)?.toInt() ?? 120;
    final isOpen = data['isOpen'] != false;
    final logoUrl = (data['logoUrl'] ?? data['imageUrl'] ?? '').toString();
    final deliveryFee = (data['deliveryFee'] as num?)?.toDouble() ?? 0.0;
    final minOrder = (data['minOrderAmount'] as num?)?.toDouble() ?? 15.0;
    final deliveryTime = (data['deliveryTime'] ?? '20-30 min').toString();

    List<WaterItem> products = standardProducts;
    if (data['menu'] is List && (data['menu'] as List).isNotEmpty) {
      final custom = <WaterItem>[];
      for (var item in data['menu']) {
        if (item is Map) {
          custom.add(WaterItem(
            id: (item['id'] ?? doc.id).toString(),
            name: (item['name'] ?? item['İsim'] ?? '').toString(),
            nameRu: (item['nameRu'] ?? item['name'] ?? '').toString(),
            nameTr: (item['nameTr'] ?? item['name'] ?? '').toString(),
            description: (item['description'] ?? '').toString(),
            descriptionRu: (item['descriptionRu'] ?? '').toString(),
            descriptionTr: (item['descriptionTr'] ?? '').toString(),
            price: (item['price'] as num?)?.toDouble() ?? 15.0,
            oldPrice: (item['oldPrice'] as num?)?.toDouble(),
            category: (item['category'] ?? '19L Damajana').toString(),
            imageAsset: (item['imageUrl'] ?? 'assets/images/hd_clean_ill_su.png').toString(),
          ));
        }
      }
      if (custom.isNotEmpty) products = custom;
    }

    return WaterStore(
      id: doc.id,
      name: name,
      nameRu: name,
      nameTr: name,
      subtitle: address.isNotEmpty ? '$address • Resmi Paýlaýjy' : 'Arassa agyz suwy paýlaýyş',
      subtitleRu: address.isNotEmpty ? '$address • Официальный склад' : 'Доставка чистой питьевой воды',
      subtitleTr: address.isNotEmpty ? '$address • Dağıtım Merkezi' : 'Temiz içme suyu dağıtımı',
      rating: rating,
      reviewsCount: reviewCount,
      deliveryTime: deliveryTime,
      deliveryFee: deliveryFee,
      minOrderAmount: minOrder,
      imageAsset: logoUrl.isNotEmpty ? logoUrl : 'assets/images/hd_clean_ill_su.png',
      tags: ['19L Damajana', 'Mugt Eltip bermek', city],
      tagsRu: ['19Л Бутыли', 'Бесплатно', city],
      tagsTr: ['19L Damacana', 'Ücretsiz', city],
      isOpen: isOpen,
      city: city,
      region: (data['region'] ?? '').toString(),
      address: address,
      deliveryDistricts: (data['deliveryDistricts'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      products: products,
    );
  }
}

/// Su ürünü modeli
class WaterItem {
  final String id;
  final String name;
  final String nameRu;
  final String nameTr;
  final String description;
  final String descriptionRu;
  final String descriptionTr;
  final double price;
  final double? oldPrice;
  final String category;
  final String imageAsset;
  final String? badgeText;
  final Color? badgeColor;

  const WaterItem({
    required this.id,
    required this.name,
    required this.nameRu,
    required this.nameTr,
    required this.description,
    required this.descriptionRu,
    required this.descriptionTr,
    required this.price,
    this.oldPrice,
    required this.category,
    required this.imageAsset,
    this.badgeText,
    this.badgeColor,
  });

  Food toFood() {
    return Food(
      id: id,
      name: name,
      description: description,
      price: price,
      imageUrl: imageAsset,
      category: category,
      oldPrice: oldPrice,
      isCampaign: oldPrice != null,
    );
  }
}

class GelsinSuPage extends StatefulWidget {
  const GelsinSuPage({super.key});

  @override
  State<GelsinSuPage> createState() => _GelsinSuPageState();
}

class _GelsinSuPageState extends State<GelsinSuPage> {
  // Gelsin İmza Renkleri (Mor - Sarı)
  static const Color primaryPurple = Color(0xFF531ABF);
  static const Color darkPurple = Color(0xFF3F1393);
  static const Color accentYellow = Color(0xFFFFD500);
  static const Color backgroundLight = Color(0xFFF8FAFC);

  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'all'; // 'all', 'damacana', 'mineral', 'tiz'

  // Örnek Su Ürünleri Kataloğu
  static const List<WaterItem> _standardWaterProducts = [
    WaterItem(
      id: 'water_damacana_exchange_19l',
      name: 'Arassa Agyz Suwy 19L (Damajana Değişimli)',
      nameRu: 'Чистая вода 19Л (Обмен бутыли)',
      nameTr: 'Temiz İçme Suyu 19L (Damacana Değişimli)',
      description: 'Boş damajanaňyzy kuryere tabşyryp, diňe tämiz tebigy suw üçin amatly bahadan töläň.',
      descriptionRu: 'Сдайте пустую бутыль курьеру и оплатите только свежую природную воду.',
      descriptionTr: 'Boş damacananızı kuryeye vererek sadece taze doğal su ücretini ödeyin.',
      price: 15.0,
      oldPrice: 20.0,
      category: '19L Damajana',
      imageAsset: 'assets/images/hd_clean_ill_su.png',
      badgeText: 'Iň köp satylýan',
      badgeColor: Color(0xFF10B981),
    ),
    WaterItem(
      id: 'water_damacana_new_19l',
      name: 'Tebigy Çeşme Suwy 19L + Täze Gap (Depozitli)',
      nameRu: 'Родниковая вода 19Л + Новая тара',
      nameTr: 'Doğal Kaynak Suyu 19L + Yeni Damacana',
      description: 'Elinde boş damajana gaby bolmadyk müşderilerimiz üçin täze polikarbonat gap bilen bilelikde.',
      descriptionRu: 'Для новых клиентов: свежая чистая вода в новой качественной бутыли с залогом.',
      descriptionTr: 'Elinde boş damacana bulunmayan müşterilerimiz için yeni damacana ile birlikte.',
      price: 65.0,
      category: '19L Damajana',
      imageAsset: 'assets/images/hd_clean_ill_su.png',
      badgeText: 'Täze Müşderilere',
      badgeColor: Color(0xFF3B82F6),
    ),
    WaterItem(
      id: 'water_arcalyk_05l_pack',
      name: 'Arçalyk Suw 0.5L (24\'li Koli)',
      nameRu: 'Арчалык Вода 0.5Л (Упаковка 24 шт)',
      nameTr: 'Arçalık Su 0.5L (24\'lü Koli)',
      description: 'Gazsyz arassa agyz suwy. Ýolda, awtoulagda we öýde ulanmak üçin amatly paket.',
      descriptionRu: 'Негазированная чистая вода. Удобный формат для дома, офиса и авто.',
      descriptionTr: 'Gazsız doğal içme suyu. Yolda, araçta ve evde pratik kullanım paketi.',
      price: 45.0,
      category: 'Kiçi Çüýşeler',
      imageAsset: 'assets/images/clean_ill_su.png',
      badgeText: 'Amatly Koli',
      badgeColor: Color(0xFFF59E0B),
    ),
    WaterItem(
      id: 'water_arcalyk_15l_pack',
      name: 'Arçalyk Suw 1.5L (12\'li Koli)',
      nameRu: 'Арчалык Вода 1.5Л (Упаковка 12 шт)',
      nameTr: 'Arçalık Su 1.5L (12\'li Koli)',
      description: 'Gündelik suw sarp edilişi üçin tebigy, arassalanan agyz suwy.',
      descriptionRu: 'Природная чистая питьевая вода для ежедневного употребления.',
      descriptionTr: 'Günlük su tüketimi için doğal, arıtılmış kaynak suyu.',
      price: 40.0,
      category: 'Kiçi Çüýşeler',
      imageAsset: 'assets/images/card_su.png',
    ),
    WaterItem(
      id: 'water_bottle_5l',
      name: 'Tebigy Dag Suwy 5L (2\'li Bukja)',
      nameRu: 'Горная вода 5Л (2 шт упаковка)',
      nameTr: 'Doğal Dağ Suyu 5L (2\'li Paket)',
      description: 'Çaý we nahar gaýnatmak üçin ýumşak, minerallara baý arassa suw.',
      descriptionRu: 'Мягкая родниковая вода для приготовления чая и еды.',
      descriptionTr: 'Çay ve yemek pişirmek için yumuşak, mineralli içme suyu.',
      price: 22.0,
      category: 'Kiçi Çüýşeler',
      imageAsset: 'assets/images/card_su.png',
    ),
    WaterItem(
      id: 'water_bottle_10l',
      name: 'Arassa Agyz Suwy 10L Bidon',
      nameRu: 'Питьевая вода 10Л Бутыль',
      nameTr: 'Temiz İçme Suyu 10L Bidon',
      description: 'Amatly tutawaçly, öý we ofis üçin amatly uly göwrümli suw gaby.',
      descriptionRu: 'Большой объем с удобной ручкой для дома, дачи и офиса.',
      descriptionTr: 'Kullanışlı tutma kulplu, ev ve ofis için büyük boy su bidonu.',
      price: 18.0,
      category: 'Uly Çüýşeler',
      imageAsset: 'assets/images/hd_clean_ill_su.png',
    ),
    WaterItem(
      id: 'water_pump_electric',
      name: 'Awtomatik Elektrik USB Damajana Pompasy',
      nameRu: 'Электрическая USB помпа для бутыли',
      nameTr: 'Şarjlı Otomatik USB Damacana Pompası',
      description: 'Zarýad bilen işleýän, bir düwmä basyp suwy aňsatlyk bilen guýýan döwrebap pompa.',
      descriptionRu: 'Перезаряжаемая от USB помпа. Быстрый и удобный налив воды нажатием одной кнопки.',
      descriptionTr: 'USB şarjlı, tek tuşla damacanadan zahmetsizce su dolduran modern pompa.',
      price: 60.0,
      oldPrice: 75.0,
      category: 'Pompalar & Enjamlar',
      imageAsset: 'assets/images/ill_su.png',
      badgeText: 'Şarjly USB',
      badgeColor: Color(0xFF8B5CF6),
    ),
    WaterItem(
      id: 'water_pump_manual',
      name: 'Mehaniki El Pompasy',
      nameRu: 'Механическая ручная помпа',
      nameTr: 'Manuel El Pompası',
      description: 'Çydamly, basyşly ýeňil işleýän arassa mehaniki damajana pompasy.',
      descriptionRu: 'Надежная ручная помпа для стандартных 19Л бутылей.',
      descriptionTr: 'Dayanıklı, hava basınçlı kolay basılan standart damacana pompası.',
      price: 25.0,
      category: 'Pompalar & Enjamlar',
      imageAsset: 'assets/images/dashboard_banner_su.png',
    ),
  ];

  // Su Dağıtıcı ve Satan Mağazalar Listesi (Balkanabat & TKM)
  final List<WaterStore> _waterStores = [
    const WaterStore(
      id: 'store_gelsin_su_official',
      name: 'gelsin su Paýlaýyş Merkezi',
      nameRu: 'gelsin su Центральный склад',
      nameTr: 'gelsin su Ana Dağıtım Merkezi',
      subtitle: 'Resmi distribýutor • 19L Damajana • Çüýşe suwlar',
      subtitleRu: 'Официальный склад • 19Л Бутыли • Насосы и вода',
      subtitleTr: 'Resmi dağıtıcı • 19L Damacana • Koli ve pompalar',
      rating: 4.9,
      reviewsCount: 1420,
      deliveryTime: '20-30 min',
      deliveryFee: 0.0,
      minOrderAmount: 15.0,
      imageAsset: 'assets/images/hd_clean_ill_su.png',
      tags: ['19L Damajana', 'Mugt Eltip bermek', 'Şarjly Pompa'],
      tagsRu: ['19Л Бутыли', 'Бесплатная доставка', 'Помпы'],
      tagsTr: ['19L Damacana', 'Ücretsiz Teslimat', 'USB Pompa'],
      isOpen: true,
      city: 'Balkanabat',
      region: 'Balkan',
      deliveryDistricts: ['Balkanabat'],
      products: _standardWaterProducts,
    ),
    const WaterStore(
      id: 'store_arcalyk_suw',
      name: 'Arçalyk Suw Dükkany',
      nameRu: 'Арчалык Фирменный Магазин',
      nameTr: 'Arçalık Su Bayisi',
      subtitle: 'Tebigy arassa dag we çeşme suwlary',
      subtitleRu: 'Природная горная и родниковая вода',
      subtitleTr: 'Doğal berrak dağ ve kaynak suları',
      rating: 4.8,
      reviewsCount: 890,
      deliveryTime: '25-35 min',
      deliveryFee: 0.0,
      minOrderAmount: 15.0,
      imageAsset: 'assets/images/clean_ill_su.png',
      tags: ['Tebigy Çeşme', '0.5L / 1.5L Koli', 'Damajana'],
      tagsRu: ['Родниковая вода', 'Упаковки', 'Бутыли'],
      tagsTr: ['Doğal Kaynak', 'Koli Su', 'Damacana'],
      isOpen: true,
      city: 'Balkanabat',
      region: 'Balkan',
      deliveryDistricts: ['Balkanabat'],
      products: _standardWaterProducts,
    ),
    const WaterStore(
      id: 'store_balkan_agyz_suwy',
      name: 'Balkan Arassa Agyz Suwy',
      nameRu: 'Балкан Чистая Питьевая Вода',
      nameTr: 'Balkan Temiz İçme Suyu',
      subtitle: 'Ýokary derejede arassalanan damajana suwy',
      subtitleRu: 'Многоступенчатая фильтрация • Свежая вода',
      subtitleTr: 'Çok aşamalı filtreleme • Günlük taze su',
      rating: 4.9,
      reviewsCount: 960,
      deliveryTime: '20-30 min',
      deliveryFee: 0.0,
      minOrderAmount: 15.0,
      imageAsset: 'assets/images/card_su.png',
      tags: ['Çalt eltip bermek', '15 TMT Damajana', 'Balkanabat'],
      tagsRu: ['Быстрая доставка', '15 ТМТ Обмен', 'Балканабат'],
      tagsTr: ['Hızlı Teslimat', '15 TMT Değişim', 'Balkanabat'],
      isOpen: true,
      city: 'Balkanabat',
      region: 'Balkan',
      deliveryDistricts: ['Balkanabat'],
      products: _standardWaterProducts,
    ),
    const WaterStore(
      id: 'store_tebigy_cesme_merkezi',
      name: 'Tebigy Çeşme Suw Merkezi',
      nameRu: 'Центр Родниковой Воды «Чешме»',
      nameTr: 'Doğal Kaynak Su Dağıtım',
      subtitle: 'Minerallara baý tebigy agyz suwy',
      subtitleRu: 'Минерализованная питьевая чистая вода',
      subtitleTr: 'Mineralli doğal içme suyu ve ekipmanlar',
      rating: 4.7,
      reviewsCount: 630,
      deliveryTime: '30-40 min',
      deliveryFee: 0.0,
      minOrderAmount: 20.0,
      imageAsset: 'assets/images/dashboard_banner_su.png',
      tags: ['5L & 10L Bidon', 'Damajana', 'El Pompasy'],
      tagsRu: ['5Л и 10Л Бутыли', 'Бутыли', 'Помпы'],
      tagsTr: ['5L & 10L Bidon', 'Damacana', 'El Pompası'],
      isOpen: true,
      city: 'Balkanabat',
      region: 'Balkan',
      deliveryDistricts: ['Balkanabat'],
      products: _standardWaterProducts,
    ),
    const WaterStore(
      id: 'store_yaslyk_suw',
      name: 'Ýaşlyk Arassa Suw',
      nameRu: 'Вода «Яшлык» Балканабат',
      nameTr: 'Yaşlık Arıtılmış Su',
      subtitle: 'Öý we ofisler üçin arassa gaplanan suwlar',
      subtitleRu: 'Бутилированная вода для дома и офиса',
      subtitleTr: 'Ev ve ofisler için şişelenmiş taze sular',
      rating: 4.8,
      reviewsCount: 420,
      deliveryTime: '30-45 min',
      deliveryFee: 0.0,
      minOrderAmount: 15.0,
      imageAsset: 'assets/images/ill_su.png',
      tags: ['Ofis üçin', 'Damajana', 'Mugt Eltip bermek'],
      tagsRu: ['Для офиса', 'Бутыли', 'Бесплатно'],
      tagsTr: ['Ofis İçin', 'Damacana', 'Ücretsiz'],
      isOpen: true,
      city: 'Balkanabat',
      region: 'Balkan',
      deliveryDistricts: ['Balkanabat'],
      products: _standardWaterProducts,
    ),
  ];

  StreamSubscription? _dukkanSub;
  List<WaterStore> _liveWaterStores = [];

  @override
  void initState() {
    super.initState();
    _listenToWaterStores();
  }

  void _listenToWaterStores() {
    try {
      _dukkanSub = FirebaseFirestore.instance.collection('Dukkanlar').snapshots().listen((snap) {
        final List<WaterStore> list = [];
        for (var doc in snap.docs) {
          final data = doc.data();
          if (data['deleted'] == true) continue;
          final bType = (data['businessType'] ?? '').toString().toLowerCase();
          final cType = (data['cuisineType'] ?? '').toString().toLowerCase();
          final name = (data['restaurantName'] ?? data['name'] ?? '').toString().toLowerCase();
          final isWater = data['isWater'] == true ||
              bType == 'su' || bType == 'water' ||
              cType.contains('su') || cType.contains('water') ||
              name.contains('suw') || name.contains('su ');
          if (isWater) {
            list.add(WaterStore.fromDukkan(doc, _standardWaterProducts));
          }
        }
        if (mounted) {
          setState(() {
            _liveWaterStores = list;
          });
        }
      });
    } catch (e) {
      debugPrint("Water stores listener error: $e");
    }
  }

  @override
  void dispose() {
    _dukkanSub?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  List<WaterStore> _getFilteredStores() {
    final Map<String, WaterStore> storesMap = {};
    for (var s in _waterStores) {
      storesMap[s.id] = s;
    }
    for (var s in _liveWaterStores) {
      storesMap[s.id] = s;
    }
    final allStores = storesMap.values.toList();

    // 📍 Bölge / Konum Filtresi (Restoranlar gibi dinamik)
    final addressProv = Provider.of<AddressProvider>(context, listen: false);
    final regionProv = Provider.of<RegionProvider>(context, listen: false);
    final currentCity = addressProv.defaultAddress?.city ?? regionProv.selectedGuestRegion ?? 'Balkanabat';
    final currentDistrict = addressProv.defaultAddress?.district ?? regionProv.selectedGuestDistrict ?? '';
    final normCity = RegionFilterHelper.normalize(currentCity);
    final normDistrict = RegionFilterHelper.normalize(currentDistrict);

    final regionFiltered = allStores.where((store) {
      final sCity = RegionFilterHelper.normalize(store.city);
      final sReg = RegionFilterHelper.normalize(store.region);
      final sAddr = RegionFilterHelper.normalize(store.address);
      final sDistricts = store.deliveryDistricts.map((d) => RegionFilterHelper.normalize(d)).toList();

      // 1. Etrap / İlçe bazlı filtre
      if (normDistrict.isNotEmpty) {
        // A. Mağaza belirli teslimat ilçeleri (deliveryDistricts) belirttiyse:
        if (sDistricts.isNotEmpty) {
          if (sDistricts.any((d) => d == normDistrict || d.contains(normDistrict) || normDistrict.contains(d))) {
            return true;
          }
          // Belirli bölge seçmişse ve bu ilçe listede yoksa kesinlikle gösterme!
          return false;
        }

        // B. Özel bölge listesi yoksa mağazanın kendi adresi / şehri bu ilçe mi?
        if (sAddr.contains(normDistrict) || sCity == normDistrict || sCity.contains(normDistrict) || normDistrict.contains(sCity)) {
          return true;
        }

        // C. Genel şehir / welaýat eşleşmesi (aynı ilin ilçesiyse)
        if (normCity.isNotEmpty && (sCity == normCity || sCity.contains(normCity) || normCity.contains(sCity) || sReg == normCity || sReg.contains(normCity))) {
          return true;
        }

        return false;
      }

      // 2. Genel Şehir / Welaýat bazlı filtre
      if (normCity.isNotEmpty) {
        if (sDistricts.any((d) => d == normCity || d.contains(normCity) || normCity.contains(d))) {
          return true;
        }
        if (sCity == normCity || sCity.contains(normCity) || normCity.contains(sCity) || sReg == normCity || sReg.contains(normCity) || sAddr.contains(normCity)) {
          return true;
        }
        return false;
      }

      return true;
    }).toList();

    // Diňe saýlanan sebitde hyzmat berýän suw dükkanlary
    final targetList = regionFiltered;

    final filtered = targetList.where((store) {
      final matchesSearch = _searchQuery.isEmpty ||
          store.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          store.nameRu.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          store.subtitle.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          store.tags.any((t) => t.toLowerCase().contains(_searchQuery.toLowerCase()));

      if (!matchesSearch) return false;

      if (_selectedFilter == 'damacana') {
        return store.tags.any((t) => t.toLowerCase().contains('damajana'));
      } else if (_selectedFilter == 'mineral') {
        return store.tags.any((t) => t.toLowerCase().contains('çeşme') || t.toLowerCase().contains('mineral'));
      } else if (_selectedFilter == 'tiz') {
        return store.deliveryTime.contains('20');
      }

      return true;
    }).toList();

    filtered.sort((a, b) {
      if (a.isOpen && !b.isOpen) return -1;
      if (!a.isOpen && b.isOpen) return 1;
      return b.rating.compareTo(a.rating);
    });

    return filtered;
  }

  void _openStoreDetail(BuildContext context, WaterStore store) {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WaterStoreDetailPage(store: store),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    final isRu = lang.selectedLang == 'RU';
    final isTr = lang.selectedLang == 'TR';
    final cart = Provider.of<CartProvider>(context);
    final regionProv = Provider.of<RegionProvider>(context);
    final addressProv = Provider.of<AddressProvider>(context);

    final currentCity = addressProv.defaultAddress?.city ?? regionProv.selectedGuestRegion ?? 'Balkanabat';
    final currentDistrict = addressProv.defaultAddress?.district ?? '';
    final locationDisplay = currentDistrict.isNotEmpty ? '$currentCity, $currentDistrict' : currentCity;

    final filteredStores = _getFilteredStores();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: primaryPurple,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: backgroundLight,
        body: Column(
          children: [
            // 🟣 1. MOR - SARI APPBAR
            _buildAppBar(context, locationDisplay, cart),

            // 🔍 2. ARAMA VE İÇERİK
            Expanded(
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  // Arama Çubuğu
                  SliverToBoxAdapter(
                    child: _buildSearchBar(locationDisplay, isRu, isTr),
                  ),

                  // 🏷️ Mor - Sarı Hero Kampanya Bannerı
                  SliverToBoxAdapter(
                    child: _buildHeroPromoBanner(isRu, isTr),
                  ),

                  // 🔘 Filtre Seçenekleri
                  SliverToBoxAdapter(
                    child: _buildFilterChipsRow(isRu, isTr),
                  ),

                  // 🏢 Başlık: Su Mağazaları
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: primaryPurple.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.storefront_rounded,
                              size: 18,
                              color: primaryPurple,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isRu
                                ? "Магазины и склады воды"
                                : (isTr ? "Su Satan Mağazalar" : "Suw satan dükkanlar"),
                            style: GoogleFonts.nunito(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Text(
                              "${filteredStores.length} ${isRu ? "складов" : (isTr ? "mağaza" : "dükkan")}",
                              style: GoogleFonts.nunito(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: primaryPurple,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 📦 Mağazalar Listesi
                  if (filteredStores.isEmpty)
                    SliverToBoxAdapter(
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
                                Icons.water_drop_outlined,
                                size: 52,
                                color: primaryPurple,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _searchQuery.isNotEmpty
                                  ? (isRu ? 'Магазин не найден' : (isTr ? 'Mağaza bulunamadı' : 'Dükkan tapylmady'))
                                  : (isRu ? 'В этом регионе пока нет складов воды' : (isTr ? 'Bu bölgede henüz su dağıtım hizmeti bulunmuyor' : 'Bu sebitde häzirlikçe suw hyzmaty elýeterli däl')),
                              style: GoogleFonts.nunito(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF1E1B4B),
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _searchQuery.isNotEmpty
                                  ? (isRu ? 'Попробуйте изменить поисковый запрос.' : (isTr ? 'Arama teriminizi değiştirmeyi deneyin.' : 'Gözleg sözüňizi üýtgedip görüň.'))
                                  : (isRu ? 'Вы можете сменить регион доставки вверху страницы.' : (isTr ? 'Yukarıdaki adres alanından teslimat bölgesini değiştirebilirsiniz.' : 'Ýokarky salgy menýusyndan eltip bermeli sebiti üýtgedip bilersiňiz.')),
                              textAlign: TextAlign.center,
                              style: GoogleFonts.nunito(
                                fontSize: 13,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final store = filteredStores[index];
                            return _buildStoreCard(context, store, isRu, isTr);
                          },
                          childCount: filteredStores.length,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),

        // 🛒 SEPET BARI (Sadece sepette ürün varsa)
        bottomNavigationBar: cart.items.isNotEmpty
            ? _buildFloatingCartBar(context, cart, isRu, isTr)
            : null,
      ),
    );
  }

  // 🟣 1. MOR - SARI APPBAR
  Widget _buildAppBar(BuildContext context, String userAddress, CartProvider cart) {
    final topPadding = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      color: primaryPurple,
      padding: EdgeInsets.fromLTRB(16, topPadding + 8, 16, 14),
      child: Row(
        children: [
          // Geri Butonu
          InkWell(
            onTap: () => Navigator.pop(context),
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

          // gelsin su Başlığı & Konum
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'gelsin',
                      style: GoogleFonts.nunito(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: accentYellow,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'su',
                        style: GoogleFonts.nunito(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: darkPurple,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                InkWell(
                  onTap: () => RegionSelectionDialog.show(context),
                  borderRadius: BorderRadius.circular(6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.location_on_rounded, size: 14, color: Colors.white),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          userAddress,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.nunito(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withValues(alpha: 0.95),
                          ),
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: Colors.white70),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Sepet Butonu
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
                      color: accentYellow,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                    child: Text(
                      '${cart.items.fold(0, (total, i) => total + i.quantity)}',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: darkPurple,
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

  // 🔍 2. ARAMA ÇUBUĞU
  Widget _buildSearchBar(String userAddress, bool isRu, bool isTr) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: primaryPurple.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, 4),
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
            hintText: isRu
                ? "Поиск складов и марок воды в Балканабате..."
                : (isTr ? "Balkanabat su mağazalarını ara..." : "$userAddress suw dükkanlaryny gözle..."),
            hintStyle: GoogleFonts.nunito(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF64748B),
            ),
            prefixIcon: const Icon(Icons.search_rounded, size: 22, color: primaryPurple),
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

  // 🏷️ 3. HERO PROMO BANNER (GELSIN MOR & SARI TASARIM)
  Widget _buildHeroPromoBanner(bool isRu, bool isTr) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF531ABF), Color(0xFF6B21A8), Color(0xFF4A11C0)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: primaryPurple.withValues(alpha: 0.28),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: accentYellow,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.water_drop_rounded, size: 13, color: darkPurple),
                        const SizedBox(width: 4),
                        Text(
                          isRu ? "100% ЧИСТАЯ ВОДА" : (isTr ? "100% DOĞAL İÇME SUYU" : "100% ARASSA AGYZ SUWY"),
                          style: GoogleFonts.nunito(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            color: darkPurple,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isRu
                        ? "Родниковая вода\nк вашей двери бесплатно!"
                        : (isTr ? "Taze kaynak suyu\nkapınıza ücretsiz gelsin!" : "Tebigy çeşme suwy\nGapyňyza çenli mugt!"),
                    style: GoogleFonts.nunito(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isRu
                        ? "Обмен пустой 19Л бутыли всего за 15 ТМТ!"
                        : (isTr ? "Boş damacananızı verin, sadece 15 TMT'ye yenileyin!" : "Boş 19L damajanaňyzy berip, diňe 15 TMT töleg ediň!"),
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 90,
              height: 90,
              child: Image.asset(
                'assets/images/hd_clean_ill_su.png',
                fit: BoxFit.contain,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 🔘 4. FİLTRE ÇİPLERİ (MOR - SARI)
  Widget _buildFilterChipsRow(bool isRu, bool isTr) {
    final filters = [
      {'id': 'all', 'label': isRu ? '🌟 Все' : (isTr ? '🌟 Tümü' : '🌟 Ählisi')},
      {'id': 'damacana', 'label': isRu ? '💧 19Л Бутыли' : (isTr ? '💧 19L Damacana' : '💧 19L Damajana')},
      {'id': 'mineral', 'label': isRu ? '🧊 Родниковая' : (isTr ? '🧊 Doğal Kaynak' : '🧊 Çeşme Suwy')},
      {'id': 'tiz', 'label': isRu ? '⚡ Быстрая' : (isTr ? '⚡ Hızlı Teslimat' : '⚡ Tiz Eltip bermek')},
    ];

    return Container(
      height: 44,
      margin: const EdgeInsets.only(top: 4, bottom: 4),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        physics: const BouncingScrollPhysics(),
        itemCount: filters.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = filters[index];
          final isSelected = _selectedFilter == filter['id'];

          return InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                _selectedFilter = filter['id']!;
              });
            },
            borderRadius: BorderRadius.circular(22),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? primaryPurple : Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: isSelected ? primaryPurple : const Color(0xFFE2E8F0),
                  width: 1.2,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: primaryPurple.withValues(alpha: 0.35),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
              ),
              child: Center(
                child: Text(
                  filter['label']!,
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                    color: isSelected ? accentYellow : const Color(0xFF334155),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // 🏢 5. SU MAĞAZASI KARTI (GELSİN DİZAYNI)
  Widget _buildStoreCard(BuildContext context, WaterStore store, bool isRu, bool isTr) {
    final storeName = isRu ? store.nameRu : (isTr ? store.nameTr : store.name);
    final storeSubtitle = isRu ? store.subtitleRu : (isTr ? store.subtitleTr : store.subtitle);
    final tags = isRu ? store.tagsRu : (isTr ? store.tagsTr : store.tags);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [
          BoxShadow(
            color: primaryPurple.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _openStoreDetail(context, store),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Mağaza Görseli
                      Container(
                        width: 78,
                        height: 78,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: store.imageAsset.startsWith('http')
                            ? CachedNetworkImage(
                                imageUrl: store.imageAsset,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => const Center(
                                  child: SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                ),
                                errorWidget: (context, url, error) => Image.asset(
                                  'assets/images/hd_clean_ill_su.png',
                                  fit: BoxFit.contain,
                                ),
                              )
                            : Image.asset(
                                store.imageAsset,
                                fit: BoxFit.contain,
                              ),
                      ),
                      const SizedBox(width: 14),

                      // Bilgiler
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Mağaza Adı & Rozet
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    storeName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.nunito(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      color: const Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.verified_rounded,
                                  size: 16,
                                  color: Color(0xFF0284C7),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),

                            // Alt Açıklama
                            Text(
                              storeSubtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.nunito(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(height: 8),

                            // Puan & Süre & Ücretsiz Teslimat
                            Row(
                              children: [
                                // Rating
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF3C7),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.star_rounded, size: 13, color: Color(0xFFD97706)),
                                      const SizedBox(width: 2),
                                      Text(
                                        '${store.rating}',
                                        style: GoogleFonts.nunito(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: const Color(0xFF92400E),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),

                                // Süre
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.access_time_rounded, size: 12, color: Color(0xFF475569)),
                                      const SizedBox(width: 3),
                                      Text(
                                        store.deliveryTime,
                                        style: GoogleFonts.nunito(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF334155),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),

                                // Teslimat Bedeli
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFDCFCE7),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    store.deliveryFee == 0
                                        ? (isRu ? 'Бесплатно' : (isTr ? 'Ücretsiz' : 'Mugt'))
                                        : '${store.deliveryFee.toInt()} TMT',
                                    style: GoogleFonts.nunito(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF166534),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),
                  const Divider(height: 1, color: Color(0xFFF1F5F9)),
                  const SizedBox(height: 10),

                  // Alt Satır: Etiketler ve Mor-Sarı "Suwlary gör" Butonu
                  Row(
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: tags.take(2).map((t) {
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: primaryPurple.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                t,
                                style: GoogleFonts.nunito(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: primaryPurple,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Sarı Aksiyon Butonu
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: accentYellow,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: accentYellow.withValues(alpha: 0.5),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              isRu ? 'Выбрать' : (isTr ? 'Sipariş Et' : 'Suwlary gör'),
                              style: GoogleFonts.nunito(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w900,
                                color: darkPurple,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 15,
                              color: darkPurple,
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
        ),
      ),
    );
  }

  // 🛒 YÜZEN SEPET BARI (MOR - SARI)
  Widget _buildFloatingCartBar(BuildContext context, CartProvider cart, bool isRu, bool isTr) {
    final totalQty = cart.items.fold(0, (total, i) => total + i.quantity);

    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      child: Material(
        color: Colors.transparent,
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
                colors: [Color(0xFF531ABF), Color(0xFF6B21A8)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: primaryPurple.withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: accentYellow,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$totalQty',
                    style: GoogleFonts.nunito(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      color: darkPurple,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  isRu ? 'Перейти в корзину' : (isTr ? 'Sepete Git' : 'Sebede geç'),
                  style: GoogleFonts.nunito(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const Spacer(),
                Text(
                  '${cart.totalPrice.toStringAsFixed(cart.totalPrice.truncateToDouble() == cart.totalPrice ? 0 : 2)} TMT',
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: accentYellow,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// 💧 2. MAĞAZA İÇİ SU KATALOĞU DETAY SAYFASI (MOR & SARI TASARIM)
// ══════════════════════════════════════════════════════════════════

class WaterStoreDetailPage extends StatefulWidget {
  final WaterStore store;
  const WaterStoreDetailPage({super.key, required this.store});

  @override
  State<WaterStoreDetailPage> createState() => _WaterStoreDetailPageState();
}

class _WaterStoreDetailPageState extends State<WaterStoreDetailPage> {
  static const Color primaryPurple = Color(0xFF531ABF);
  static const Color darkPurple = Color(0xFF3F1393);
  static const Color accentYellow = Color(0xFFFFD500);

  String _selectedCategory = 'Ählisi';

  final List<String> _categories = [
    'Ählisi',
    '19L Damajana',
    'Kiçi Çüýşeler',
    'Uly Çüýşeler',
    'Pompalar & Enjamlar',
  ];

  int _getItemQuantity(CartProvider cart, String productId) {
    for (var item in cart.items) {
      if (item.food.id == productId) {
        return item.quantity;
      }
    }
    return 0;
  }

  void _addProduct(CartProvider cart, WaterItem product) {
    if (cart.canAddToCart(widget.store.id)) {
      cart.addToCart(
        product.toFood(),
        restaurantId: widget.store.id,
        restaurantName: widget.store.name,
        minOrderAmount: widget.store.minOrderAmount,
        deliveryFee: widget.store.deliveryFee,
      );
    } else {
      CartDialogs.showDifferentRestaurantDialog(
        context: context,
        food: product.toFood(),
        restaurantId: widget.store.id,
        restaurantName: widget.store.name,
        minOrderAmount: widget.store.minOrderAmount,
        deliveryFee: widget.store.deliveryFee,
      );
    }
  }

  void _removeProduct(CartProvider cart, WaterItem product) {
    for (final item in cart.items) {
      if (item.food.id == product.id) {
        cart.removeFromCart(item);
        break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    final isRu = lang.selectedLang == 'RU';
    final isTr = lang.selectedLang == 'TR';
    final cart = Provider.of<CartProvider>(context);

    final storeName = isRu ? widget.store.nameRu : (isTr ? widget.store.nameTr : widget.store.name);

    final filteredProducts = _selectedCategory == 'Ählisi'
        ? widget.store.products
        : widget.store.products.where((p) => p.category == _selectedCategory).toList();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: primaryPurple,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: Column(
          children: [
            // Mor Üst Başlık
            _buildStoreHeader(context, storeName, cart),

            // İçerik
            Expanded(
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  // Mağaza Bilgi Kartı
                  SliverToBoxAdapter(
                    child: _buildStoreInfoBanner(isRu, isTr),
                  ),

                  // Kategori Çipleri (Mor - Sarı)
                  SliverToBoxAdapter(
                    child: _buildCategoryChips(isRu, isTr),
                  ),

                  // Başlık & Sayı
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                      child: Row(
                        children: [
                          Text(
                            isRu ? "Каталог воды" : (isTr ? "Su Çeşitleri" : "Suw görnüşleri"),
                            style: GoogleFonts.nunito(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            "${filteredProducts.length} ${isRu ? "товаров" : (isTr ? "ürün" : "haryt")}",
                            style: GoogleFonts.nunito(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Ürünler Listesi
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final product = filteredProducts[index];
                          final qty = _getItemQuantity(cart, product.id);
                          return _buildProductCard(context, product, qty, cart, isRu, isTr);
                        },
                        childCount: filteredProducts.length,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        // Sepete Git Çubuğu
        bottomNavigationBar: cart.items.isNotEmpty
            ? Container(
                color: Colors.white,
                padding: EdgeInsets.fromLTRB(16, 8, 16, MediaQuery.of(context).padding.bottom + 8),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      Navigator.of(context, rootNavigator: true).push(
                        MaterialPageRoute(builder: (_) => const CartPage()),
                      );
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF531ABF), Color(0xFF6B21A8)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: primaryPurple.withValues(alpha: 0.35),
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
                              color: accentYellow,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${cart.items.fold(0, (total, i) => total + i.quantity)}',
                              style: GoogleFonts.nunito(
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                color: darkPurple,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            isRu ? 'Перейти в корзину' : (isTr ? 'Sepete Git' : 'Sebede geç'),
                            style: GoogleFonts.nunito(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${cart.totalPrice.toStringAsFixed(cart.totalPrice.truncateToDouble() == cart.totalPrice ? 0 : 2)} TMT',
                            style: GoogleFonts.nunito(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: accentYellow,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.white),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            : null,
      ),
    );
  }

  Widget _buildStoreHeader(BuildContext context, String storeName, CartProvider cart) {
    final topPadding = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      color: primaryPurple,
      padding: EdgeInsets.fromLTRB(16, topPadding + 8, 16, 14),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.pop(context),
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
          Expanded(
            child: Text(
              storeName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.nunito(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              InkWell(
                onTap: () {
                  Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute(builder: (_) => const CartPage()),
                  );
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.shopping_bag_outlined, size: 22, color: Colors.white),
                ),
              ),
              if (cart.items.isNotEmpty)
                Positioned(
                  top: -3,
                  right: -3,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: accentYellow,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      '${cart.items.fold(0, (total, i) => total + i.quantity)}',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        color: darkPurple,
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

  Widget _buildStoreInfoBanner(bool isRu, bool isTr) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: 60,
              height: 60,
              child: widget.store.imageAsset.startsWith('http')
                  ? CachedNetworkImage(
                      imageUrl: widget.store.imageAsset,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => const Center(
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                      errorWidget: (context, url, error) => Image.asset(
                        'assets/images/hd_clean_ill_su.png',
                        fit: BoxFit.contain,
                      ),
                    )
                  : Image.asset(
                      widget.store.imageAsset,
                      fit: BoxFit.contain,
                    ),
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
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star_rounded, size: 13, color: Color(0xFFD97706)),
                          const SizedBox(width: 2),
                          Text(
                            '${widget.store.rating}',
                            style: GoogleFonts.nunito(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF92400E),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isRu ? 'Бесплатная доставка' : (isTr ? 'Ücretsiz Teslimat' : 'Mugt eltip bermek'),
                        style: GoogleFonts.nunito(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF166534),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '⏱️ ${widget.store.deliveryTime} • 💰 Min: ${widget.store.minOrderAmount.toInt()} TMT',
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF475569),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChips(bool isRu, bool isTr) {
    return Container(
      height: 40,
      margin: const EdgeInsets.only(top: 6, bottom: 2),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _categories.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final cat = _categories[index];
          final isSelected = cat == _selectedCategory;

          String catLabel = cat;
          if (isRu) {
            if (cat == 'Ählisi') catLabel = 'Все';
            if (cat == '19L Damajana') catLabel = '19Л Бутыли';
            if (cat == 'Kiçi Çüýşeler') catLabel = 'Маленькие бутылки';
            if (cat == 'Uly Çüýşeler') catLabel = 'Большие бутылки';
            if (cat == 'Pompalar & Enjamlar') catLabel = 'Помпы';
          } else if (isTr) {
            if (cat == 'Ählisi') catLabel = 'Tümü';
            if (cat == '19L Damajana') catLabel = '19L Damacana';
            if (cat == 'Kiçi Çüýşeler') catLabel = 'Küçük Şişeler';
            if (cat == 'Uly Çüýşeler') catLabel = 'Büyük Şişeler';
            if (cat == 'Pompalar & Enjamlar') catLabel = 'Pompalar';
          }

          return InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                _selectedCategory = cat;
              });
            },
            borderRadius: BorderRadius.circular(20),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? primaryPurple : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? primaryPurple : const Color(0xFFE2E8F0),
                ),
              ),
              child: Center(
                child: Text(
                  catLabel,
                  style: GoogleFonts.nunito(
                    fontSize: 12.5,
                    fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                    color: isSelected ? accentYellow : const Color(0xFF334155),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProductCard(
    BuildContext context,
    WaterItem product,
    int qty,
    CartProvider cart,
    bool isRu,
    bool isTr,
  ) {
    final productName = isRu ? product.nameRu : (isTr ? product.nameTr : product.name);
    final productDesc = isRu ? product.descriptionRu : (isTr ? product.descriptionTr : product.description);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Görsel
          Stack(
            children: [
              Container(
                width: 82,
                height: 82,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: product.imageAsset.startsWith('http')
                    ? CachedNetworkImage(
                        imageUrl: product.imageAsset,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => const Center(
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                        errorWidget: (context, url, error) => Image.asset(
                          'assets/images/hd_clean_ill_su.png',
                          fit: BoxFit.contain,
                        ),
                      )
                    : Image.asset(
                        product.imageAsset,
                        fit: BoxFit.contain,
                      ),
              ),
              if (product.badgeText != null)
                Positioned(
                  top: 4,
                  left: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: product.badgeColor ?? primaryPurple,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      product.badgeText!,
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
          const SizedBox(width: 12),

          // Bilgiler
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  productName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.nunito(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F172A),
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  productDesc,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.nunito(
                    fontSize: 11.5,
                    color: const Color(0xFF64748B),
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 8),

                // Fiyat ve Sepet Butonları
                Row(
                  children: [
                    Text(
                      '${product.price.toStringAsFixed(product.price.truncateToDouble() == product.price ? 0 : 2)} TMT',
                      style: GoogleFonts.nunito(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: primaryPurple,
                      ),
                    ),
                    if (product.oldPrice != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        '${product.oldPrice!.toInt()} TMT',
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF94A3B8),
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ],
                    const Spacer(),

                    // Sarı + / - Adet Butonları
                    if (qty == 0)
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            HapticFeedback.lightImpact();
                            _addProduct(cart, product);
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: accentYellow,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: accentYellow.withValues(alpha: 0.4),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.add, size: 16, color: darkPurple),
                                const SizedBox(width: 3),
                                Text(
                                  isRu ? 'Добавить' : (isTr ? 'Ekle' : 'Goş'),
                                  style: GoogleFonts.nunito(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w900,
                                    color: darkPurple,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            InkWell(
                              onTap: () {
                                HapticFeedback.lightImpact();
                                _removeProduct(cart, product);
                              },
                              borderRadius: BorderRadius.circular(10),
                              child: const Padding(
                                padding: EdgeInsets.all(6.0),
                                child: Icon(Icons.remove, size: 18, color: darkPurple),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8.0),
                              child: Text(
                                '$qty',
                                style: GoogleFonts.nunito(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: primaryPurple,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () {
                                HapticFeedback.lightImpact();
                                _addProduct(cart, product);
                              },
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.all(6.0),
                                decoration: BoxDecoration(
                                  color: accentYellow,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.add, size: 18, color: darkPurple),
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
}
