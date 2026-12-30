import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:mugut_gelsin/models/campaign_model.dart';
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
  final String phone;
  final String mugutId;
  final String docId;
  final bool specialOfferActive;
  final String? specialOfferText;
  final double? specialOfferMinAmount;
  final double? specialOfferDiscount;
  final String? specialOfferType;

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
    this.phone = '',
    this.mugutId = '',
    this.docId = '',
    this.specialOfferActive = false,
    this.specialOfferText,
    this.specialOfferMinAmount,
    this.specialOfferDiscount,
    this.specialOfferType,
  });

  factory WaterStore.fromDukkan(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final name = (data['restaurantName'] ?? data['name'] ?? 'Suw Paýlaýjy').toString();
    final city = (data['city'] ?? data['region'] ?? 'Balkanabat').toString();
    final address = (data['address'] ?? '').toString();
    final phone = (data['phone'] ?? '').toString();
    final mugutId = (data['mugut_id'] ?? data['id'] ?? '').toString();
    final double rawRating = double.tryParse(data['rating']?.toString() ?? '') ?? 5.0;
    final rating = rawRating <= 0.0 ? 5.0 : rawRating;
    final reviewCount = int.tryParse(data['reviewCount']?.toString() ?? '') ?? 0;
    final isOpen = data['isOpen'] != false;
    final rawLogo = (data['logoUrl'] ?? data['imageUrl'] ?? data['logo'] ?? '').toString().trim();
    final logoUrl = rawLogo.isNotEmpty ? rawLogo : 'assets/images/hd_clean_ill_su.png';
    final deliveryFee = double.tryParse(data['deliveryFee']?.toString() ?? data['teslimatUcreti']?.toString() ?? '') ?? 0.0;
    final minOrder = double.tryParse(data['minOrderAmount']?.toString() ?? data['minOrder']?.toString() ?? data['minOrderValue']?.toString() ?? '') ?? 15.0;
    final deliveryTime = (data['deliveryTime'] ?? '30-45 min').toString();

    List<WaterItem> products = [];
    if (data['menu'] is List && (data['menu'] as List).isNotEmpty) {
      for (var item in data['menu']) {
        if (item is Map) {
          final rawItemImg = (item['imageUrl'] ?? item['image_url'] ?? '').toString().trim();
          final itemImg = rawItemImg.isNotEmpty ? rawItemImg : 'assets/images/hd_clean_ill_su.png';
          products.add(WaterItem(
            id: (item['id'] ?? doc.id).toString(),
            name: (item['name'] ?? item['İsim'] ?? '').toString(),
            nameRu: (item['nameRu'] ?? item['name'] ?? '').toString(),
            nameTr: (item['nameTr'] ?? item['name'] ?? '').toString(),
            description: (item['description'] ?? '').toString(),
            descriptionRu: (item['descriptionRu'] ?? '').toString(),
            descriptionTr: (item['descriptionTr'] ?? '').toString(),
            price: double.tryParse(item['price']?.toString().replaceAll(',', '.') ?? '') ?? 15.0,
            oldPrice: item['oldPrice'] != null ? double.tryParse(item['oldPrice'].toString().replaceAll(',', '.')) : null,
            category: (item['category'] ?? '19L Damajana').toString(),
            imageAsset: itemImg,
            isFeatured: item['isFeatured'] == true || item['is_featured'] == true,
          ));
        }
      }
    }

    final isFree = deliveryFee == 0.0;
    final specialOfferActive = data['specialOfferActive'] == true;
    final specialOfferText = (data['specialOfferText'] ?? data['special_offer_text'] ?? '').toString().trim();
    final specialOfferMinAmount = double.tryParse(data['specialOfferMinAmount']?.toString() ?? data['special_offer_min_amount']?.toString() ?? '') ?? 0.0;
    final specialOfferDiscount = double.tryParse(data['specialOfferDiscount']?.toString() ?? data['special_offer_discount']?.toString() ?? '') ?? 0.0;
    final specialOfferType = (data['specialOfferType'] ?? data['special_offer_type'] ?? 'discount').toString();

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
      tags: ['19L Damajana', isFree ? 'Mugt Eltip bermek' : '${deliveryFee.toInt()} TMT Eltip bermek', city],
      tagsRu: ['19Л Бутыли', isFree ? 'Бесплатно' : '${deliveryFee.toInt()} TMT доставка', city],
      tagsTr: ['19L Damacana', isFree ? 'Ücretsiz' : '${deliveryFee.toInt()} TMT Teslimat', city],
      isOpen: isOpen,
      city: city,
      region: (data['region'] ?? '').toString(),
      address: address,
      deliveryDistricts: (data['deliveryDistricts'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      products: products,
      phone: phone,
      mugutId: mugutId,
      docId: doc.id,
      specialOfferActive: specialOfferActive,
      specialOfferText: specialOfferText.isNotEmpty ? specialOfferText : null,
      specialOfferMinAmount: specialOfferMinAmount,
      specialOfferDiscount: specialOfferDiscount,
      specialOfferType: specialOfferType,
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
  final bool isFeatured;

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
    this.isFeatured = false,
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
      isFeatured: isFeatured,
    );
  }
}

/// Web & Mobile güvenli, siyah kutu ve kaybolma sorununu önleyen resim çizici
Widget _buildSafeImage({
  required String? imageUrl,
  BoxFit fit = BoxFit.cover,
  double? width,
  double? height,
  String fallbackAsset = 'assets/images/hd_clean_ill_su.png',
}) {
  final cleanUrl = imageUrl?.trim() ?? '';
  if (cleanUrl.isEmpty) {
    return Image.asset(
      fallbackAsset,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (context, error, stackTrace) => const SizedBox(),
    );
  }

  if (cleanUrl.startsWith('http')) {
    if (kIsWeb) {
      return Image.network(
        cleanUrl,
        width: width,
        height: height,
        fit: fit,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            color: const Color(0xFFF1F5F9),
            alignment: Alignment.center,
            child: const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF531ABF)),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) => Image.asset(
          fallbackAsset,
          width: width,
          height: height,
          fit: fit,
        ),
      );
    }

    return CachedNetworkImage(
      imageUrl: cleanUrl,
      width: width,
      height: height,
      fit: fit,
      placeholder: (context, url) => Container(
        color: const Color(0xFFF1F5F9),
        alignment: Alignment.center,
        child: const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF531ABF)),
        ),
      ),
      errorWidget: (context, url, error) => Image.asset(
        fallbackAsset,
        width: width,
        height: height,
        fit: fit,
      ),
    );
  }

  return Image.asset(
    cleanUrl,
    width: width,
    height: height,
    fit: fit,
    errorBuilder: (context, error, stackTrace) => Image.asset(
      fallbackAsset,
      width: width,
      height: height,
      fit: fit,
    ),
  );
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

  // Su Dağıtıcı ve Satan Mağazalar Listesi (Sadece veritabanından bağlanan gerçek dükkanlar)
  final List<WaterStore> _waterStores = [];

  StreamSubscription? _dukkanSub;
  List<WaterStore> _liveWaterStores = [];

  static final List<Campaign> _defaultWaterBanners = [
    Campaign(
      id: 'water_promo_1',
      shopId: '',
      title: 'Arassa İçimlik Suw',
      description: 'mineral',
      type: 'fixed',
      value: 0,
      minAmount: 0,
      isActive: true,
      imageUrl: 'assets/images/promo_su_01.png',
    ),
    Campaign(
      id: 'water_promo_2',
      shopId: '',
      title: '19L Damajana Suw',
      description: 'damacana',
      type: 'fixed',
      value: 0,
      minAmount: 0,
      isActive: true,
      imageUrl: 'assets/images/promo_su_02.png',
    ),
    Campaign(
      id: 'water_promo_3',
      shopId: '',
      title: 'Kiçi Gaply Suw',
      description: 'all',
      type: 'fixed',
      value: 0,
      minAmount: 0,
      isActive: true,
      imageUrl: 'assets/images/promo_su_03.png',
    ),
    Campaign(
      id: 'water_promo_4',
      shopId: '',
      title: '15-20 Minutda Suw',
      description: 'tiz',
      type: 'fixed',
      value: 0,
      minAmount: 0,
      isActive: true,
      imageUrl: 'assets/images/promo_su_04.png',
    ),
    Campaign(
      id: 'water_promo_5',
      shopId: '',
      title: 'Mugt Eltip Bermek',
      description: 'damacana',
      type: 'fixed',
      value: 0,
      minAmount: 0,
      isActive: true,
      imageUrl: 'assets/images/promo_su_05.png',
    ),
  ];

  final List<Campaign> _waterBanners = List.from(_defaultWaterBanners);
  late PageController _bannerPageController;
  int _currentBannerPage = _defaultWaterBanners.length * 100;
  Timer? _bannerTimer;

  @override
  void initState() {
    super.initState();
    _bannerPageController = PageController(
      initialPage: _currentBannerPage,
      viewportFraction: 0.84,
    );
    _listenToWaterStores();
    _restartBannerAutoScroll();
  }

  void _restartBannerAutoScroll() {
    _bannerTimer?.cancel();
    if (_waterBanners.length > 1) {
      _bannerTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
        if (!mounted || !_bannerPageController.hasClients) return;
        _currentBannerPage++;
        _bannerPageController.animateToPage(
          _currentBannerPage,
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeInOutCubic,
        );
      });
    }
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
            list.add(WaterStore.fromDukkan(doc));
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
    _bannerTimer?.cancel();
    _bannerPageController.dispose();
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
        if (sAddr.contains(normDistrict) || (sCity.isNotEmpty && (sCity == normDistrict || sCity.contains(normDistrict) || normDistrict.contains(sCity)))) {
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
        statusBarColor: Colors.transparent,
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

                  // 🏷️ Mor - Sarı Hero Kampanya Bannerı (Canlı Admin Afişleri veya Varsayılan)
                  SliverToBoxAdapter(
                    child: _buildWaterBannerSection(isRu, isTr),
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

  // 🏷️ 3. DİNAMİK WATER AFİŞLERİ / PROMO BANNER (GELSIN SU AFİŞLERİ)
  Widget _buildWaterBannerSection(bool isRu, bool isTr) {
    final totalCount = _waterBanners.length;
    if (totalCount == 0) {
      return const SizedBox.shrink();
    }

    if (totalCount == 1) {
      final banner = _waterBanners.first;
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: GestureDetector(
          onTap: () => _handleWaterBannerTap(banner),
          child: Container(
            height: 168,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: primaryPurple,
              boxShadow: [
                BoxShadow(
                  color: primaryPurple.withValues(alpha: 0.16),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: _buildBannerImage(banner.imageUrl, isRu, isTr),
            ),
          ),
        ),
      );
    }

    // Çoklu afiş (Canlı Sonsuz Slider - Ana Ekran & Market ile aynı oran)
    return Container(
      margin: const EdgeInsets.fromLTRB(0, 10, 0, 8),
      height: 168,
      child: PageView.builder(
        clipBehavior: Clip.none,
        controller: _bannerPageController,
        onPageChanged: (idx) {
          _currentBannerPage = idx;
        },
        itemBuilder: (context, index) {
          final realIndex = index % totalCount;
          final banner = _waterBanners[realIndex];

          return AnimatedBuilder(
            animation: _bannerPageController,
            builder: (context, child) {
              double value = 0.0;
              if (_bannerPageController.position.haveDimensions) {
                value = (_bannerPageController.page ?? _currentBannerPage.toDouble()) - index;
              } else {
                value = (_currentBannerPage - index).toDouble();
              }
              final double distance = value.abs().clamp(0.0, 1.0);
              final double scale = (1.0 - (distance * 0.08)).clamp(0.92, 1.0);
              final double opacity = (1.0 - (distance * 0.22)).clamp(0.78, 1.0);
              final double clampedValue = value.clamp(-1.0, 1.0);
              final double dx = clampedValue * 8.0;

              return Transform.translate(
                offset: Offset(dx, 0),
                child: Transform.scale(
                  scale: scale,
                  child: Opacity(
                    opacity: opacity,
                    child: child,
                  ),
                ),
              );
            },
            child: GestureDetector(
              onTap: () => _handleWaterBannerTap(banner),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: primaryPurple,
                  boxShadow: [
                    BoxShadow(
                      color: primaryPurple.withValues(alpha: 0.16),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: _buildBannerImage(banner.imageUrl, isRu, isTr),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBannerImage(String? url, bool isRu, bool isTr) {
    if (url == null || url.isEmpty) {
      return Container(
        color: primaryPurple,
        child: const Center(
          child: Icon(Icons.water_drop_rounded, size: 48, color: accentYellow),
        ),
      );
    }

    if (url.startsWith('assets/')) {
      return Image.asset(
        url,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        cacheWidth: kIsWeb ? null : 800,
        errorBuilder: (context, error, stackTrace) => _buildHeroPromoBanner(isRu, isTr),
      );
    }

    if (kIsWeb && url.startsWith('http')) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            color: const Color(0xFFF1F5F9),
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2, color: primaryPurple),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) => _buildHeroPromoBanner(isRu, isTr),
      );
    }

    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      placeholder: (context, url) => Container(
        color: const Color(0xFFF1F5F9),
        child: const Center(
          child: CircularProgressIndicator(strokeWidth: 2, color: primaryPurple),
        ),
      ),
      errorWidget: (context, url, error) => _buildHeroPromoBanner(isRu, isTr),
    );
  }

  void _handleWaterBannerTap(Campaign banner) {
    HapticFeedback.lightImpact();
    if (banner.shopId.isNotEmpty) {
      final all = _getFilteredStores();
      final store = all.where((s) => s.id == banner.shopId).firstOrNull;
      if (store != null) {
        _openStoreDetail(context, store);
      }
      return;
    }

    if (banner.id.startsWith('water_promo_')) {
      final targetFilter = banner.description.trim();
      if (targetFilter.isNotEmpty) {
        setState(() {
          _selectedFilter = targetFilter;
        });
      }
    }
  }

  // 🏷️ VARSAYILAN PROMO BANNER (GELSIN MOR & SARI TASARIM)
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
                      // Mağaza Görseli (Karenin içine tam oturan, kenarlarda boşluk kalmayan)
                      Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(17),
                          child: _buildSafeImage(
                            imageUrl: store.imageAsset,
                            width: double.infinity,
                            height: double.infinity,
                            fit: BoxFit.cover,
                          ),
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

                  if (store.specialOfferActive && (store.specialOfferText?.isNotEmpty ?? false)) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFFFEF3C7),
                            Color(0xFFFDE68A),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        children: [
                          const Text('🔥', style: TextStyle(fontSize: 13)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              store.specialOfferText!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.nunito(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF92400E),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD97706),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              isRu ? 'АКЦИЯ' : (isTr ? 'KAMPANYA' : 'TEKLIP'),
                              style: GoogleFonts.nunito(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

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
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          top: BorderSide(color: Color(0xFFF1F5F9), width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      child: SafeArea(
        top: false,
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

  StreamSubscription? _menuSub;
  List<WaterItem> _liveProducts = [];
  bool _isLoadingProducts = true;

  @override
  void initState() {
    super.initState();
    _liveProducts = List.from(widget.store.products);
    _listenToStoreMenu();
  }

  void _listenToStoreMenu() {
    try {
      final sId = widget.store.id;
      final cleanId = sId.replaceAll('+', '');
      final storePhone = widget.store.phone.trim();
      final storeCleanPhone = storePhone.replaceAll('+', '').trim();
      final storeLast8 = storePhone.length >= 8 ? storePhone.substring(storePhone.length - 8) : '';
      final storeMugutId = widget.store.mugutId.trim().toLowerCase();
      final storeDocId = widget.store.docId.trim().toLowerCase();
      final storeId = widget.store.id.trim().toLowerCase();
      final storeCleanId = cleanId.toLowerCase();

      final Set<String> validIds = {
        storeId,
        storeCleanId,
        storeDocId,
        storeMugutId,
        storePhone.toLowerCase(),
        storeCleanPhone.toLowerCase(),
        storeLast8.toLowerCase(),
      }..removeWhere((id) => id.isEmpty);

      _menuSub = FirebaseFirestore.instance
          .collection('Menuler')
          .snapshots()
          .listen((snap) {
        final List<WaterItem> list = [];
        for (var doc in snap.docs) {
          final data = doc.data();
          if (data['deleted'] == true || data['isVisible'] == false) continue;
          final itemShopId = (data['shop_id'] ?? data['restaurantId'] ?? '').toString().trim().toLowerCase();
          final itemPhone = (data['phone'] ?? '').toString().trim().replaceAll('+', '').toLowerCase();
          final itemCategory = (data['category'] ?? '').toString().toLowerCase();

          bool isMatch = validIds.contains(itemShopId) ||
              (itemPhone.isNotEmpty && validIds.contains(itemPhone));

          // Also allow if this is a water item and matches shop or fallback
          if (!isMatch && itemShopId.isEmpty) {
            if (storeId == 'gelsin_su' || storeCleanPhone.contains('64550003')) {
              isMatch = true;
            }
          }

          if (!isMatch && (itemCategory.contains('damajana') || itemCategory.contains('çüýşe') || itemCategory.contains('suw') || itemCategory.contains('pompa'))) {
            // Check if any valid id matches part of shop_id or vice versa
            for (var vid in validIds) {
              if (vid.length >= 4 && (itemShopId.contains(vid) || vid.contains(itemShopId))) {
                isMatch = true;
                break;
              }
            }
            // If store relates to arçalyk/gelsin su
            if (!isMatch && (widget.store.name.toLowerCase().contains('arçalyk') || widget.store.name.toLowerCase().contains('arcalyk'))) {
              if (itemShopId.contains('arcalyk') || itemShopId.contains('arçalyk') || itemShopId.contains('suw') || itemShopId.contains('water')) {
                isMatch = true;
              }
            }
          }

          if (isMatch) {
            final rawImg = (data['image_url'] ?? data['imageUrl'] ?? '').toString().trim();
            final itemImg = rawImg.isNotEmpty ? rawImg : 'assets/images/hd_clean_ill_su.png';
            list.add(WaterItem(
              id: doc.id,
              name: (data['name'] ?? '').toString(),
              nameRu: (data['nameRu'] ?? data['name'] ?? '').toString(),
              nameTr: (data['nameTr'] ?? data['name'] ?? '').toString(),
              description: (data['description'] ?? '').toString(),
              descriptionRu: (data['descriptionRu'] ?? data['description'] ?? '').toString(),
              descriptionTr: (data['descriptionTr'] ?? data['description'] ?? '').toString(),
              price: double.tryParse(data['price']?.toString().replaceAll(',', '.') ?? '') ?? 0.0,
              oldPrice: data['oldPrice'] != null ? double.tryParse(data['oldPrice'].toString().replaceAll(',', '.')) : null,
              category: (data['category'] ?? '19L Damajana').toString(),
              imageAsset: itemImg,
              isFeatured: data['isFeatured'] == true || data['is_featured'] == true,
            ));
          }
        }
        if (mounted) {
          setState(() {
            if (list.isNotEmpty) {
              _liveProducts = list;
            } else if (_liveProducts.isEmpty && widget.store.products.isNotEmpty) {
              _liveProducts = List.from(widget.store.products);
            } else {
              _liveProducts = list;
            }
            _isLoadingProducts = false;
          });
        }
      }, onError: (_) {
        if (mounted) setState(() => _isLoadingProducts = false);
      });
    } catch (e) {
      if (mounted) setState(() => _isLoadingProducts = false);
    }
  }

  @override
  void dispose() {
    _menuSub?.cancel();
    super.dispose();
  }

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

    final allProducts = _liveProducts.isNotEmpty ? _liveProducts : widget.store.products;
    final filteredProducts = _selectedCategory == 'Ählisi'
        ? allProducts
        : allProducts.where((p) => p.category == _selectedCategory).toList();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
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

                  // Öne Çıkarılan Su Ürünleri Slider
                  if (!_isLoadingProducts)
                    SliverToBoxAdapter(
                      child: _buildFeaturedWaterSlider(
                        context,
                        allProducts,
                        cart,
                        isRu,
                        isTr,
                      ),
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

                  // Ürünler Listesi veya Boş Durum
                  if (_isLoadingProducts)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Center(
                          child: CircularProgressIndicator(color: primaryPurple),
                        ),
                      ),
                    )
                  else if (allProducts.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(18),
                              decoration: const BoxDecoration(
                                color: Color(0xFFE0F2FE),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.water_drop_outlined,
                                size: 48,
                                color: Color(0xFF0284C7),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              isRu ? 'В этом магазине пока нет товаров' : (isTr ? 'Bu mağazada henüz ürün bulunmuyor' : 'Bu dükkanda entek haryt goşulmady'),
                              style: GoogleFonts.nunito(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF1E293B),
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              isRu ? 'Магазин скоро добавит свои товары.' : (isTr ? 'Mağaza yakında ürünlerini ekleyecektir.' : 'Dükkan ýakyn wagtda harytlaryny goşar.'),
                              style: GoogleFonts.nunito(
                                fontSize: 13,
                                color: const Color(0xFF64748B),
                              ),
                              textAlign: TextAlign.center,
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
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: const Border(
                    top: BorderSide(color: Color(0xFFF1F5F9), width: 1),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                child: SafeArea(
                  top: false,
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
              child: _buildSafeImage(
                imageUrl: widget.store.imageAsset,
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.cover,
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
                        color: widget.store.deliveryFee == 0 ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        widget.store.deliveryFee == 0
                            ? (isRu ? 'Бесплатная доставка' : (isTr ? 'Ücretsiz Teslimat' : 'Mugt eltip bermek'))
                            : (isRu ? '${widget.store.deliveryFee.toInt()} TMT доставка' : (isTr ? '${widget.store.deliveryFee.toInt()} TMT Teslimat' : '${widget.store.deliveryFee.toInt()} TMT eltip bermek')),
                        style: GoogleFonts.nunito(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: widget.store.deliveryFee == 0 ? const Color(0xFF166534) : const Color(0xFF92400E),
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
                if (widget.store.specialOfferActive && (widget.store.specialOfferText?.isNotEmpty ?? false)) ...[
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Text('🔥', style: TextStyle(fontSize: 12)),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            widget.store.specialOfferText!,
                            style: GoogleFonts.nunito(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF92400E),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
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
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: _buildSafeImage(
                    imageUrl: product.imageAsset,
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.contain,
                  ),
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

  List<WaterItem> _getFeaturedWaterProducts(List<WaterItem> allProducts) {
    final partnerFeatured = allProducts.where((p) => p.isFeatured).toList();
    if (partnerFeatured.isNotEmpty) {
      return partnerFeatured.take(20).toList();
    }
    return allProducts
        .where((p) => (p.oldPrice != null && p.oldPrice! > p.price) || p.badgeText != null)
        .take(10)
        .toList();
  }

  Widget _buildFeaturedWaterSlider(
    BuildContext context,
    List<WaterItem> allProducts,
    CartProvider cart,
    bool isRu,
    bool isTr,
  ) {
    final featured = _getFeaturedWaterProducts(allProducts);
    if (featured.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE9FE),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.auto_awesome_rounded, size: 16, color: primaryPurple),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isRu
                      ? 'Выбор магазина'
                      : (isTr ? 'Öne Çıkarılan Ürünler' : 'Öňe çykarylan harytlar'),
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
                      isRu ? 'Листай' : (isTr ? 'Kaydır' : 'Sürüşdir'),
                      style: GoogleFonts.nunito(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: primaryPurple,
                      ),
                    ),
                    const SizedBox(width: 3),
                    const Icon(Icons.arrow_forward_rounded, size: 13, color: primaryPurple),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 204,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: featured.length,
            itemBuilder: (ctx, idx) {
              final product = featured[idx];
              final qty = _getItemQuantity(cart, product.id);
              return _buildFeaturedWaterCard(context, product, qty, cart, isRu, isTr);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFeaturedWaterCard(
    BuildContext context,
    WaterItem product,
    int quantity,
    CartProvider cart,
    bool isRu,
    bool isTr,
  ) {
    final productName = isRu ? product.nameRu : (isTr ? product.nameTr : product.name);
    final bool hasDiscount = product.oldPrice != null && product.oldPrice! > product.price;
    final int discountPct = hasDiscount
        ? (((product.oldPrice! - product.price) / product.oldPrice!) * 100).round()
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
          HapticFeedback.lightImpact();
          _addProduct(cart, product);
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
                  Container(
                    color: const Color(0xFFF8FAFC),
                    padding: const EdgeInsets.all(6),
                    child: _buildSafeImage(
                      imageUrl: product.imageAsset,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.contain,
                    ),
                  ),
                  if (hasDiscount)
                    Positioned(
                      top: 0,
                      left: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: const BoxDecoration(
                          color: accentYellow,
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
                          color: primaryPurple,
                          borderRadius: BorderRadius.only(bottomRight: Radius.circular(10)),
                        ),
                        child: Text(
                          isRu ? 'Хит' : (isTr ? 'Seçilen' : 'Saýlanan'),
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
                      productName,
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
                                  '${product.oldPrice!.toStringAsFixed(product.oldPrice! % 1 == 0 ? 0 : 2)} TMT',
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
                                  '${product.price.toStringAsFixed(product.price % 1 == 0 ? 0 : 2)} TMT',
                                  maxLines: 1,
                                  style: GoogleFonts.nunito(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    color: primaryPurple,
                                    height: 1.1,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                        if (quantity == 0)
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () {
                                HapticFeedback.lightImpact();
                                _addProduct(cart, product);
                              },
                              borderRadius: BorderRadius.circular(9),
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: primaryPurple,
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
                              color: primaryPurple,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                InkWell(
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    _removeProduct(cart, product);
                                  },
                                  borderRadius: const BorderRadius.horizontal(left: Radius.circular(9)),
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 7.5, vertical: 7),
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
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    _addProduct(cart, product);
                                  },
                                  borderRadius: const BorderRadius.horizontal(right: Radius.circular(9)),
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 7.5, vertical: 7),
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
