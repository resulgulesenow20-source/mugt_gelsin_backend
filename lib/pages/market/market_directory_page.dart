import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/models/delivery_zone_model.dart';
import 'package:mugut_gelsin/providers/cart_provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/address_provider.dart';
import 'package:mugut_gelsin/providers/region_provider.dart';
import 'package:mugut_gelsin/services/api_service.dart';
import 'package:mugut_gelsin/pages/cart/cart_page.dart';
import 'package:mugut_gelsin/pages/market/gelsin_market_page.dart';
import 'package:mugut_gelsin/utils/region_filter_helper.dart';

class MarketDirectoryPage extends StatefulWidget {
  const MarketDirectoryPage({super.key});

  @override
  State<MarketDirectoryPage> createState() => _MarketDirectoryPageState();
}

class _MarketDirectoryPageState extends State<MarketDirectoryPage> {
  List<Restaurant> _allMarkets = [];
  bool _isLoading = true;
  String _selectedFilter = 'all'; // 'all', 'supermarket', 'dukkan'
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  StreamSubscription? _shopsSub;
  StreamSubscription? _zonesSub;
  Map<String, List<Map<String, dynamic>>> _zoneMap = {};
  List<DocumentSnapshot<Map<String, dynamic>>> _rawShopDocs = [];

  final List<Map<String, dynamic>> _filterOptions = const [
    {
      'id': 'all',
      'labelTm': 'Market',
      'labelRu': 'Маркет',
      'labelTr': 'Market',
      'icon': Icons.shopping_basket_rounded,
      'hasArrow': true,
    },
    {
      'id': 'supermarket',
      'labelTm': 'Supermarketler',
      'labelRu': 'Супермаркеты',
      'labelTr': 'Süpermarketler',
      'icon': Icons.shopping_cart_outlined,
      'hasArrow': false,
    },
    {
      'id': 'dukkan',
      'labelTm': 'Dükanlar',
      'labelRu': 'Магазины',
      'labelTr': 'Dükkanlar',
      'icon': Icons.storefront_outlined,
      'hasArrow': false,
    },
    {
      'id': 'bakim',
      'labelTm': 'Şahsy ideg',
      'labelRu': 'Личная гигиена',
      'labelTr': 'Kişisel Bakım',
      'icon': Icons.sanitizer_outlined,
      'hasArrow': false,
    },
  ];

  @override
  void initState() {
    super.initState();
    _listenToMarkets();
  }

  @override
  void dispose() {
    _shopsSub?.cancel();
    _zonesSub?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _listenToMarkets() {
    try {
      // 1. Bolgeler (Teslimat Harita Poligonları) koleksiyonunu canlı dinle
      _zonesSub = FirebaseFirestore.instance.collection('Bolgeler').snapshots().listen((snap) {
        final Map<String, List<Map<String, dynamic>>> newZoneMap = {};
        for (var doc in snap.docs) {
          final data = doc.data();
          final shopId = data['shop_id']?.toString() ?? '';
          if (shopId.isNotEmpty) {
            final zData = Map<String, dynamic>.from(data);
            zData['id'] = doc.id;
            newZoneMap.putIfAbsent(shopId, () => []).add(zData);
          }
        }
        _zoneMap = newZoneMap;
        _rebuildMarketList();
      }, onError: (e) {
        debugPrint('MarketDirectory Bolgeler error: $e');
      });

      // 2. Dukkanlar koleksiyonunu canlı dinle
      _shopsSub = FirebaseFirestore.instance.collection('Dukkanlar').snapshots().listen((snap) {
        _rawShopDocs = snap.docs;
        _rebuildMarketList();
      }, onError: (e) {
        debugPrint('MarketDirectory Dukkanlar error: $e');
        if (mounted) setState(() => _isLoading = false);
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _rebuildMarketList() {
    if (!mounted) return;
    final List<Restaurant> list = [];
    final Set<String> seenIds = {};
    final Set<String> seenNames = {};

    for (var doc in _rawShopDocs) {
      final rawData = doc.data();
      if (rawData == null) continue;
      final data = Map<String, dynamic>.from(rawData);
      if (data['deleted'] == true) continue;

      final bType = (data['businessType'] ?? '').toString().toLowerCase();
      final cType = (data['cuisineType'] ?? '').toString().toLowerCase();
      final name = (data['restaurantName'] ?? data['name'] ?? '').toString().toLowerCase().trim();
      final docId = doc.id;
      final phone = (data['phone'] ?? '').toString().trim();
      final mugutId = (data['mugut_id'] ?? '').toString().trim();

      // Eski silinmiş test kayıtları
      if (docId == '+99364527845' || docId == '+99364550001' || docId == 'gelsin_market') continue;
      if (phone == '+99364527845' || phone == '+99364550001') continue;

      final bool isMarketOrBakkal = bType == 'market' ||
          bType == 'bakkal' ||
          cType.contains('market') ||
          cType.contains('bakkal') ||
          name.contains('market') ||
          name.contains('bakkal');

      if (isMarketOrBakkal) {
        // Çift market kayıtlarını engelle
        final uniqueKey = phone.isNotEmpty ? phone : (mugutId.isNotEmpty ? mugutId : docId);
        if (seenIds.contains(uniqueKey) || seenNames.contains(name)) {
          continue;
        }
        seenIds.add(uniqueKey);
        if (name.isNotEmpty) seenNames.add(name);

        final shopData = Map<String, dynamic>.from(data);

        // Bolgeler koleksiyonundan bu markete ait harita poligonlarını ve zolakları iliştir
        final String phoneNoPlus = phone.replaceAll('+', '').trim();
        final String phoneWithPlus = phoneNoPlus.isNotEmpty ? '+$phoneNoPlus' : '';
        final String dataId = (data['id'] ?? '').toString().trim();
        final Set<String> zoneKeys = {
          phone,
          phoneNoPlus,
          phoneWithPlus,
          mugutId,
          docId,
          dataId,
        }..removeWhere((k) => k.isEmpty);
        final Map<String, Map<String, dynamic>> uniqueZones = {};
        for (final key in zoneKeys) {
          final listForKey = _zoneMap[key];
          if (listForKey != null) {
            for (final z in listForKey) {
              final zId = (z['id'] ?? z['name'] ?? '').toString();
              uniqueZones[zId] = z;
            }
          }
        }
        shopData['deliveryZones'] = uniqueZones.values.toList();

        final res = ApiService().mapFirestoreToRestaurant(shopData, doc.id);
        list.add(res);
      }
    }

    // Açık olanlar üstte, rating yüksek olanlar önde
    list.sort((a, b) {
      if (a.isOpen && !b.isOpen) return -1;
      if (!a.isOpen && b.isOpen) return 1;
      return b.rating.compareTo(a.rating);
    });

    setState(() {
      _allMarkets = list;
      _isLoading = false;
    });
  }

  List<Restaurant> get _filteredMarkets {
    final regionFiltered = RegionFilterHelper.filterRestaurants(
      restaurants: _allMarkets,
      context: context,
      listen: false,
      includeMarket: true,
    );
    // Diňe saýlanan sebitde hyzmat berýän marketleri görkez
    final baseList = regionFiltered;

    return baseList.where((market) {
      final nameLower = market.name.toLowerCase();
      final catLower = market.category.toLowerCase();

      // Kategori sekmesi filtresi
      final isSmall = nameLower.contains('bakkal') ||
          catLower.contains('bakkal') ||
          nameLower.contains('dükkan') ||
          catLower.contains('dukkan');
      if (_selectedFilter == 'supermarket') {
        if (isSmall) return false;
      } else if (_selectedFilter == 'dukkan') {
        if (!isSmall) return false;
      }

      // Arama filtresi
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.toLowerCase().trim();
        final nameMatch = nameLower.contains(q);
        final cityMatch = market.city.toLowerCase().contains(q);
        final addressMatch = market.address.toLowerCase().contains(q);
        if (!nameMatch && !cityMatch && !addressMatch) return false;
      }

      return true;
    }).toList();
  }

  Widget _buildStoreImage(String name, String imageUrl) {
    final nameLower = name.toLowerCase();
    String? localAsset;
    if (nameLower.contains('şa') || nameLower.contains('sa market')) {
      localAsset = 'assets/images/sa_market.png';
    } else if (nameLower.contains('kamil')) {
      localAsset = 'assets/images/kamil_market.png';
    } else if (nameLower.contains('merw')) {
      localAsset = 'assets/images/merw_market.png';
    } else if (nameLower.contains('gelsin')) {
      localAsset = 'assets/images/gelsin_market.png';
    }

    Widget fallback() {
      if (localAsset != null) {
        return Image.asset(localAsset, fit: BoxFit.cover, width: double.infinity, height: double.infinity);
      }
      return Container(
        color: const Color(0xFFEDE9FE),
        child: const Center(
          child: Icon(Icons.storefront_rounded, color: Color(0xFF5D3EBC), size: 40),
        ),
      );
    }

    if (imageUrl.isNotEmpty && !imageUrl.startsWith('assets/')) {
      if (kIsWeb) {
        return Image.network(
          imageUrl,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            if (localAsset != null) {
              return Image.asset(localAsset, fit: BoxFit.cover, width: double.infinity, height: double.infinity);
            }
            return Container(
              color: const Color(0xFFEDE9FE),
              child: const Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D3EBC)),
                ),
              ),
            );
          },
          errorBuilder: (_, _, _) => fallback(),
        );
      }

      return CachedNetworkImage(
        imageUrl: imageUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        placeholder: (context, url) => localAsset != null
            ? Image.asset(localAsset, fit: BoxFit.cover, width: double.infinity, height: double.infinity)
            : Container(
                color: const Color(0xFFEDE9FE),
                child: const Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D3EBC)),
                  ),
                ),
              ),
        errorWidget: (_, _, _) => fallback(),
      );
    }

    return fallback();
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

    final filteredList = _filteredMarkets;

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
        backgroundColor: const Color(0xFFF7F5FC),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF531ABF),
                Color(0xFFEDE8FC),
                Color(0xFFF7F5FC),
              ],
              stops: [0.0, 0.16, 0.45],
            ),
          ),
          child: Column(
            children: [
              // 🌟 1. PURPLE APP BAR (Pilin durduğu yer ile birebir aynı morluk, altı düz)
              _buildAppBar(context, userAddress, cart),

              // 🔍 2. SEARCH BAR
              _buildSearchBar(userAddress, lang),

            // 🚀 3. DIRECTORY BODY (Banner + Filter Chips + Market List)
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: Color(0xFF5D3EBC)),
                    )
                  : CustomScrollView(
                      physics: const BouncingScrollPhysics(),
                      slivers: [
                        // Filter Chips (Ählisi / Supermarket / Dükanlar)
                        SliverToBoxAdapter(child: _buildFilterChipsRow(lang)),

                        // Title & Counter & Tertiple
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                            child: Row(
                              children: [
                                Text(
                                  _selectedFilter == 'dukkan'
                                      ? (lang.isRu ? 'Магазины' : (lang.selectedLang == 'TR' ? 'Dükkanlar' : 'Dükanlar'))
                                      : (_selectedFilter == 'supermarket'
                                          ? (lang.isRu ? 'Супермаркеты' : (lang.selectedLang == 'TR' ? 'Süpermarketler' : 'Supermarketler'))
                                          : (_selectedFilter == 'bakim'
                                              ? (lang.isRu ? 'Личная гигиена' : (lang.selectedLang == 'TR' ? 'Kişisel Bakım' : 'Şahsy ideg'))
                                              : (lang.isRu ? 'Маркеты: $userAddress' : '$userAddress Marketleri'))),
                                  style: GoogleFonts.nunito(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    color: const Color(0xFF0F172A),
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEDE9FE),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '${filteredList.length}',
                                    style: GoogleFonts.nunito(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                      color: const Color(0xFF5D3EBC),
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                // Tertiple Butonu
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: const Color(0xFFE2E8F0)),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.02),
                                        blurRadius: 4,
                                        offset: const Offset(0, 1),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.tune_rounded, size: 14, color: Color(0xFF4A1896)),
                                      const SizedBox(width: 4),
                                      Text(
                                        lang.isRu ? 'Сортировка' : (lang.selectedLang == 'TR' ? 'Sıralama' : 'Tertiple'),
                                        style: GoogleFonts.nunito(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: const Color(0xFF1E1B4B),
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: Color(0xFF64748B)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Store List or Empty
                        if (filteredList.isEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 24),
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
                                      size: 56,
                                      color: Color(0xFF5D3EBC),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    lang.isRu
                                        ? 'Маркеты не найдены'
                                        : (lang.selectedLang == 'TR' ? 'Market bulunamadı' : 'Market tapylmady'),
                                    style: GoogleFonts.nunito(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF1E1B4B),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    lang.isRu
                                        ? 'Попробуйте изменить запрос или выбрать другую категорию.'
                                        : (lang.selectedLang == 'TR'
                                            ? 'Arama kelimenizi değiştirip veya başka kategori seçip deneyin.'
                                            : 'Gözleg sözüňizi üýtgedip ýa-da başga kategoriýa saýlap görüň.'),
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
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 90),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final store = filteredList[index];
                                  return _buildMarketCard(context, store);
                                },
                                childCount: filteredList.length,
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),

        // 🛒 Sepet doluysa ana alt menünün hemen üstünde sepet barını göster
        bottomNavigationBar: cart.items.isNotEmpty
            ? _buildFloatingCartBar(context, cart, lang)
            : null,
      ),
    );
  }

  Widget _buildAppBar(BuildContext context, String userAddress, CartProvider cart) {
    final topPadding = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      color: const Color(0xFF531ABF), // Altı düz, pil ve durum çubuğu ile birebir aynı mor
      padding: EdgeInsets.fromLTRB(16, topPadding + 8, 16, 14),
      child: Row(
        children: [
          // Back button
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

          // Logo & Subtitle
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
                    const SizedBox(width: 5),
                    Text(
                      'market',
                      style: GoogleFonts.nunito(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFFFFD500),
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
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
                  ],
                ),
              ],
            ),
          ),

          // Cart icon button (translucent rounded container matching screenshot)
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

  Widget _buildSearchBar(String userAddress, LanguageProvider lang) {
    final String cityLabel = userAddress.isNotEmpty ? userAddress : 'Balkanabat';
    final String hint = lang.isRu
        ? 'Поиск маркетов ($cityLabel)...'
        : (lang.selectedLang == 'TR'
            ? '$cityLabel marketlerini ara...'
            : '$cityLabel marketlerini gözle...');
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
            hintText: hint,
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


  Widget _buildFilterChipsRow(LanguageProvider lang) {
    return Container(
      height: 44,
      margin: const EdgeInsets.only(top: 8, bottom: 4),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        physics: const BouncingScrollPhysics(),
        itemCount: _filterOptions.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final opt = _filterOptions[index];
          final isSelected = _selectedFilter == opt['id'];
          final label = lang.isRu
              ? (opt['labelRu'] ?? opt['labelTm']!)
              : (lang.selectedLang == 'TR' ? (opt['labelTr'] ?? opt['labelTm']!) : opt['labelTm']!);
          final iconData = opt['icon'] as IconData;
          final hasArrow = opt['hasArrow'] == true;

          return InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                _selectedFilter = opt['id']!;
              });
            },
            borderRadius: BorderRadius.circular(24),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF4A1896) : Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: isSelected ? const Color(0xFF4A1896) : const Color(0xFFE2E8F0),
                  width: 1.2,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: const Color(0xFF4A1896).withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: const Color(0xFF0F172A).withValues(alpha: 0.03),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    iconData,
                    size: 17,
                    color: isSelected ? const Color(0xFFFFD500) : const Color(0xFF5D3EBC),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                      color: isSelected ? Colors.white : const Color(0xFF1E1B4B),
                    ),
                  ),
                  if (hasArrow && isSelected) ...[
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_forward_ios_rounded, size: 11, color: Colors.white),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _translateCategoryTag(String raw, bool isRu, bool isTr) {
    final cleaned = raw.trim();
    if (cleaned.isEmpty) return isRu ? 'Маркет' : 'Market';
    final lower = cleaned.toLowerCase();
    if (lower == 'genel' || lower == 'general') {
      return isRu ? 'Общий' : (isTr ? 'Genel' : 'Umumy');
    }
    if (lower == 'süpermarket' || lower == 'supermarket') {
      return isRu ? 'Супермаркет' : (isTr ? 'Süpermarket' : 'Supermarket');
    }
    if (lower == 'bakkal' || lower == 'bakkaliye' || lower == 'dükkan' || lower == 'dukkan') {
      return isRu ? 'Магазин' : (isTr ? 'Dükkan' : 'Dükan');
    }
    if (lower == 'kişisel bakım' || lower == 'kisisel bakim') {
      return isRu ? 'Личная гигиена' : (isTr ? 'Kişisel Bakım' : 'Şahsy ideg');
    }
    if (lower == 'market') {
      return isRu ? 'Маркет' : 'Market';
    }
    return cleaned;
  }

  Widget _buildMarketCard(BuildContext context, Restaurant store) {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    final isRu = lang.selectedLang == 'RU';
    final isTr = lang.selectedLang == 'TR';

    final nameLower = store.name.toLowerCase();
    final String badgeText;
    final Color badgeColor;
    final List<String> tags;

    if (nameLower.contains('şa') || nameLower.contains('sa market')) {
      badgeText = isRu ? '⚡ Популярное' : (isTr ? '⚡ Popüler' : '⚡ Meşhur');
      badgeColor = const Color(0xFF5D3EBC);
      tags = isRu
          ? ['Широкий ассортимент', 'Качественные товары']
          : (isTr ? ['Geniş ürün yelpazesi', 'Kaliteli ürünler'] : ['Giň haryt görnüşi', 'Ýokary hilli']);
    } else if (nameLower.contains('kamil')) {
      badgeText = isRu ? '⭐ Рекомендуем вам' : (isTr ? '⭐ Sizin için önerilen' : '⭐ Siziň üçin amatly');
      badgeColor = const Color(0xFFF59E0B);
      tags = isRu
          ? ['Свежие продукты', 'Товары первой необходимости', 'Большой выбор']
          : (isTr ? ['Taze ürünler', 'Temel ihtiyaçlar', 'Geniş çeşit'] : ['Täze önümler', 'Esasy zerurlyklar', 'Giň görnüş']);
    } else if (nameLower.contains('merw')) {
      badgeText = isRu ? '👑 Самый популярный' : (isTr ? '👑 En Çok Tercih Edilen' : '👑 Iň köp saýlanan');
      badgeColor = const Color(0xFF5D3EBC);
      tags = isRu
          ? ['Свежие фрукты-овощи', 'Акции', 'Широкий ассортимент']
          : (isTr ? ['Taze meyve-sebze', 'Kampanyalar', 'Geniş ürün yelpazesi'] : ['Täze miwe-gök önüm', 'Aksiýalar', 'Giň haryt görnüşi']);
    } else if (nameLower.contains('gelsin')) {
      badgeText = '👑 Gelsin Market';
      badgeColor = const Color(0xFF5D3EBC);
      tags = isRu
          ? ['Доступные цены', 'Широкий ассортимент', 'Быстрая доставка']
          : (isTr ? ['Uygun fiyatlar', 'Geniş ürün yelpazesi', 'Hızlı teslimat'] : ['Amatly bahalar', 'Giň haryt görnüşi', 'Çalt eltip bermek']);
    } else {
      badgeText = isRu ? '🛒 Маркет' : '🛒 Market';
      badgeColor = const Color(0xFF5D3EBC);
      tags = [_translateCategoryTag(store.category, isRu, isTr)];
    }

    final double ratingVal = double.tryParse(store.rating) != null && double.parse(store.rating) > 0
        ? double.parse(store.rating)
        : (nameLower.contains('şa') ? 5.0 : (nameLower.contains('kamil') ? 4.8 : (nameLower.contains('merw') ? 4.6 : 4.3)));
    final String ratingStr = ratingVal.toStringAsFixed(1);
    final int reviews = store.reviewCount > 0
        ? store.reviewCount
        : (nameLower.contains('şa') ? 11 : (nameLower.contains('kamil') ? 25 : (nameLower.contains('merw') ? 18 : 9)));

    final addressProvider = Provider.of<AddressProvider>(context, listen: false);
    final regionProvider = Provider.of<RegionProvider>(context, listen: false);
    final defaultAddress = addressProvider.defaultAddress;
    final userLat = defaultAddress?.latitude;
    final userLng = defaultAddress?.longitude;
    final userRegion = defaultAddress?.city ?? regionProvider.selectedGuestRegion;
    final userDistrict = defaultAddress?.district ?? regionProvider.selectedGuestDistrict;

    // Aktif bölgeyi tespit et (harita poligonu veya dükkanın ilk teslimat bölgesi)
    DeliveryZone? activeZone;
    if (store.deliveryZones.isNotEmpty) {
      activeZone = store.getActiveZone(userLat, userLng, userRegion: userRegion, userDistrict: userDistrict) ?? store.deliveryZones.first;
    }

    final double effectiveMinOrder = (activeZone != null && activeZone.minOrder > 0)
        ? activeZone.minOrder
        : (store.minOrderAmount > 0 ? store.minOrderAmount : (nameLower.contains('şa') ? 2.0 : 0.0));
    final int minOrderVal = effectiveMinOrder.round();

    final double effectiveFee = (activeZone != null && activeZone.fee > 0)
        ? activeZone.fee
        : store.deliveryFee;
    final String deliveryFeeStr = effectiveFee > 0
        ? '${effectiveFee.round()} TMT'
        : (isRu ? 'Бесплатно' : (isTr ? 'Ücretsiz' : 'Mugt'));

    final addressStr = store.address.isNotEmpty
        ? (store.address == 'arlan' ? 'arılan' : store.address)
        : 'Balkanabat';

    final String rawDeliveryTime = (activeZone != null && activeZone.deliveryTime.trim().isNotEmpty)
        ? activeZone.deliveryTime
        : store.deliveryTime;
    final String timeUnit = isRu ? 'мин' : (isTr ? 'dk' : 'min');
    final String deliveryTimeStr = rawDeliveryTime.contains('min') || rawDeliveryTime.contains('dk')
        ? rawDeliveryTime
            .replaceAll(RegExp(r'\b(min|dk)\b', caseSensitive: false), timeUnit)
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim()
        : (nameLower.contains('şa') ? '15-25 $timeUnit' : (nameLower.contains('gelsin') ? '40-60 $timeUnit' : '30-45 $timeUnit'));

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E1B4B).withValues(alpha: 0.05),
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
            onTap: () {
              HapticFeedback.lightImpact();
              Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute(
                  builder: (_) => GelsinMarketPage(initialMarket: store),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                  // Store Image with Badge (114x114 tam uyumlu)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: SizedBox(
                      width: 114,
                      height: 114,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: _buildStoreImage(store.name, store.imageUrl),
                          ),
                          // Badge on Image (Top-Left)
                          Positioned(
                            top: 6,
                            left: 6,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: badgeColor,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.25),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                              child: Text(
                                badgeText,
                                style: GoogleFonts.nunito(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Info
                  Expanded(
                    child: SizedBox(
                      height: 114,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                        // Row 1: Name + Açık badge + Heart
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                store.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.nunito(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w900,
                                  color: const Color(0xFF0F172A),
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            // Açık badge
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0xFFBBF7D0)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 5,
                                    height: 5,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF16A34A),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    isRu ? 'Открыто' : (isTr ? 'Açık' : 'Açyk'),
                                    style: GoogleFonts.nunito(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF15803D),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            // Heart icon
                            InkWell(
                              onTap: () {
                                setState(() {
                                  store.isFavorite = !store.isFavorite;
                                });
                              },
                              borderRadius: BorderRadius.circular(16),
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: Icon(
                                  store.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                  size: 19,
                                  color: store.isFavorite ? const Color(0xFFEF4444) : const Color(0xFF64748B),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),

                        // Row 2: ⭐ Rating (Reviews) • 📍 Address
                        Row(
                          children: [
                            const Icon(Icons.star_rounded, size: 15, color: Color(0xFFF59E0B)),
                            const SizedBox(width: 3),
                            Text(
                              ratingStr,
                              style: GoogleFonts.nunito(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w900,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '($reviews)',
                              style: GoogleFonts.nunito(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF94A3B8),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 5),
                              child: Text('•', style: GoogleFonts.nunito(fontSize: 10, color: const Color(0xFFCBD5E1))),
                            ),
                            const Icon(Icons.location_on_rounded, size: 12, color: Color(0xFF64748B)),
                            const SizedBox(width: 2),
                            Flexible(
                              child: Text(
                                addressStr,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.nunito(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF64748B),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),

                        // Row 3: 🛵 Teslimat Ücreti | 🛍️ Min. Tutar | 🕒 Süre
                        Row(
                          children: [
                            const Icon(Icons.delivery_dining_rounded, size: 14, color: Color(0xFF5D3EBC)),
                            const SizedBox(width: 2),
                            Text(
                              deliveryFeeStr,
                              style: GoogleFonts.nunito(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: effectiveFee > 0 ? const Color(0xFF5D3EBC) : const Color(0xFF16A34A),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 5),
                              child: Text('|', style: GoogleFonts.nunito(fontSize: 10, color: const Color(0xFFCBD5E1))),
                            ),
                            const Icon(Icons.shopping_bag_outlined, size: 12, color: Color(0xFF5D3EBC)),
                            const SizedBox(width: 2),
                            Text(
                              minOrderVal > 0 ? 'Min. $minOrderVal TMT' : (isRu ? 'Без мин.' : (isTr ? 'Min. Yok' : 'Min. Ýok')),
                              style: GoogleFonts.nunito(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF475569),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 5),
                              child: Text('|', style: GoogleFonts.nunito(fontSize: 10, color: const Color(0xFFCBD5E1))),
                            ),
                            const Icon(Icons.access_time_rounded, size: 12, color: Color(0xFF5D3EBC)),
                            const SizedBox(width: 2),
                            Text(
                              deliveryTimeStr,
                              style: GoogleFonts.nunito(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF475569),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),

                        // Row 4: Tag pills
                        Wrap(
                          spacing: 5,
                          runSpacing: 4,
                          children: tags.map((t) {
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1EEFB),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                t,
                                style: GoogleFonts.nunito(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF5D3EBC),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Far Right Bottom: Circular Purple Arrow Button
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 30,
                height: 30,
                decoration: const BoxDecoration(
                  color: Color(0xFF5D3EBC),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 12),
                ),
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
                colors: [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
              ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Text('🔥 ', style: TextStyle(fontSize: 13)),
                Expanded(
                  child: Text(
                    store.specialOfferText!,
                    style: GoogleFonts.nunito(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFFB45309),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFB45309),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    isRu ? 'АКЦИЯ' : 'TEKLIP',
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
      ],
    ),
  ),
),
),
),
);
}

  Widget _buildFloatingCartBar(BuildContext context, CartProvider cart, LanguageProvider lang) {
    final totalCount = cart.items.fold(0, (total, i) => total + i.quantity);
    final totalPrice = cart.totalPrice;
    final String itemWord = lang.isRu ? 'товар' : (lang.selectedLang == 'TR' ? 'ürün' : 'haryt');
    final String orderWord = lang.isRu ? 'Оформить' : (lang.selectedLang == 'TR' ? 'Sipariş Ver' : 'Sargyt et');

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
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
                    '$totalCount $itemWord',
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
                      orderWord,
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
}
