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
import 'package:mugut_gelsin/pages/cart/cart_page.dart';
import 'package:mugut_gelsin/pages/market/gelsin_market_page.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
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

  final List<Map<String, String>> _filterOptions = const [
    {'id': 'all', 'labelTm': '🌟 Ählisi', 'labelRu': '🌟 Все', 'labelTr': '🌟 Tümü'},
    {'id': 'supermarket', 'labelTm': '🛒 Supermarketler', 'labelRu': '🛒 Супермаркеты', 'labelTr': '🛒 Süpermarketler'},
    {'id': 'dukkan', 'labelTm': '🏪 Dükkanlar', 'labelRu': '🏪 Магазины', 'labelTr': '🏪 Dükkanlar'},
  ];

  @override
  void initState() {
    super.initState();
    _listenToMarkets();
  }

  @override
  void dispose() {
    _shopsSub?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _listenToMarkets() {
    try {
      _shopsSub = FirebaseFirestore.instance.collection('Dukkanlar').snapshots().listen((snap) {
        final List<Restaurant> list = [];
        for (var doc in snap.docs) {
          final data = doc.data();
          if (data['deleted'] == true) continue;

          final bType = (data['businessType'] ?? '').toString().toLowerCase();
          final cType = (data['cuisineType'] ?? '').toString().toLowerCase();
          final name = (data['restaurantName'] ?? data['name'] ?? '').toString().toLowerCase();
          final docId = doc.id;
          final phone = (data['phone'] ?? '').toString();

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
            final res = ApiService().mapFirestoreToRestaurant(data, doc.id);
            list.add(res);
          }
        }

        // Açık olanlar üstte, rating yüksek olanlar önde
        list.sort((a, b) {
          if (a.isOpen && !b.isOpen) return -1;
          if (!a.isOpen && b.isOpen) return 1;
          return b.rating.compareTo(a.rating);
        });

        if (mounted) {
          setState(() {
            _allMarkets = list;
            _isLoading = false;
          });
        }
      }, onError: (e) {
        debugPrint('MarketDirectory error: $e');
        if (mounted) setState(() => _isLoading = false);
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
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

  Widget _buildStoreImage(String imageUrl) {
    if (imageUrl.isEmpty) {
      return Container(
        color: const Color(0xFFEDE9FE),
        child: const Center(
          child: Icon(Icons.storefront_rounded, color: Color(0xFF5D3EBC), size: 40),
        ),
      );
    }

    if (kIsWeb) {
      return Image.network(
        imageUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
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
        errorBuilder: (context, error, stackTrace) {
          return CachedNetworkImage(
            imageUrl: imageUrl,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            errorWidget: (_, _, _) => Container(
              color: const Color(0xFFEDE9FE),
              child: const Center(
                child: Icon(Icons.storefront_rounded, color: Color(0xFF5D3EBC), size: 40),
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
        color: const Color(0xFFEDE9FE),
        child: const Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D3EBC)),
          ),
        ),
      ),
      errorWidget: (context, url, error) => Container(
        color: const Color(0xFFEDE9FE),
        child: const Center(
          child: Icon(Icons.storefront_rounded, color: Color(0xFF5D3EBC), size: 40),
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

    final filteredList = _filteredMarkets;
    final navProvider = context.watch<NavigationProvider>();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Color(0xFF531ABF),
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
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
              _buildSearchBar(userAddress),

            // 🚀 3. DIRECTORY BODY (Banner + Filter Chips + Market List)
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: Color(0xFF5D3EBC)),
                    )
                  : CustomScrollView(
                      physics: const BouncingScrollPhysics(),
                      slivers: [
                        // Filter Chips (Ählisi / Supermarket / Dükkanlar)
                        SliverToBoxAdapter(child: _buildFilterChipsRow(lang)),

                        // Title & Counter
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                            child: Row(
                              children: [
                                Text(
                                  _selectedFilter == 'dukkan'
                                      ? 'Dükkanlar'
                                      : (_selectedFilter == 'supermarket'
                                          ? 'Supermarketler'
                                          : '$userAddress Marketleri'),
                                  style: GoogleFonts.nunito(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF1E1B4B),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEDE9FE),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '${filteredList.length}',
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
                                    'Market tapylmady',
                                    style: GoogleFonts.nunito(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF1E1B4B),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Gözleg sözüňizi üýtgedip ýa-da başga kategoriýa saýlap görüň.',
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

        // 🛒 4. EN AŞAĞI: SARTGYT ET VE ALT BUTONLAR (MainScreen İle Aynı)
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (cart.items.isNotEmpty)
              _buildFloatingCartBar(context, cart),
            _buildBottomNav(context, lang, cart, navProvider),
          ],
        ),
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

  Widget _buildSearchBar(String userAddress) {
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
            hintText: userAddress.isNotEmpty
                ? '$userAddress marketlerini gözle...'
                : 'Balkanabat marketlerini gözle...',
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
      height: 46,
      margin: const EdgeInsets.only(top: 4, bottom: 4),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        physics: const BouncingScrollPhysics(),
        itemCount: _filterOptions.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final opt = _filterOptions[index];
          final isSelected = _selectedFilter == opt['id'];
          final label = lang.isRu
              ? (opt['labelRu'] ?? opt['labelTm']!)
              : (opt['labelTm']!);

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
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF5D3EBC) : Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: isSelected ? const Color(0xFF5D3EBC) : const Color(0xFFE2E8F0),
                  width: 1.2,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: const Color(0xFF5D3EBC).withValues(alpha: 0.35),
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
              child: Center(
                child: Text(
                  label,
                  style: GoogleFonts.nunito(
                    fontSize: 13.5,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                    color: isSelected ? Colors.white : const Color(0xFF334155),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMarketCard(BuildContext context, Restaurant store) {
    final bool isSmallShop = store.name.toLowerCase().contains('bakkal') ||
        store.category.toLowerCase().contains('bakkal') ||
        store.name.toLowerCase().contains('dükkan') ||
        store.category.toLowerCase().contains('dukkan');

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white, // Net, parlak beyaz arkaplan
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF5D3EBC).withValues(alpha: 0.07),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => GelsinMarketPage(initialMarket: store),
                ),
              );
            },
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  // Store Image
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFF1F5F9),
                        width: 1.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: SizedBox(
                            width: 84,
                            height: 84,
                            child: store.isOpen
                                ? _buildStoreImage(store.imageUrl)
                                : Opacity(
                                    opacity: 0.65,
                                    child: _buildStoreImage(store.imageUrl),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),

                      // Info
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Badge & Status Row
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: isSmallShop
                                        ? const Color(0xFFFEF3C7).withValues(alpha: 0.85)
                                        : const Color(0xFFEDE9FE).withValues(alpha: 0.85),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: isSmallShop
                                          ? const Color(0xFFFDE68A).withValues(alpha: 0.8)
                                          : const Color(0xFFDDD6FE).withValues(alpha: 0.8),
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    isSmallShop ? '🏪 Dükkan' : '🛒 Supermarket',
                                    style: GoogleFonts.nunito(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: isSmallShop ? const Color(0xFFB45309) : const Color(0xFF5D3EBC),
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: store.isOpen
                                        ? const Color(0xFFDCFCE7).withValues(alpha: 0.85)
                                        : const Color(0xFFFEE2E2).withValues(alpha: 0.85),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: store.isOpen
                                          ? const Color(0xFFBBF7D0).withValues(alpha: 0.8)
                                          : const Color(0xFFFECACA).withValues(alpha: 0.8),
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    store.isOpen ? 'Açyk' : 'Ýapyk',
                                    style: GoogleFonts.nunito(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: store.isOpen
                                          ? const Color(0xFF15803D)
                                          : const Color(0xFFB91C1C),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),

                            // Store Name
                            Text(
                              store.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.nunito(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: store.isOpen ? const Color(0xFF0F172A) : const Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(height: 3),

                            // Address or City
                            Row(
                              children: [
                                const Icon(Icons.location_on_rounded, size: 12, color: Color(0xFF5D3EBC)),
                                const SizedBox(width: 3),
                                Flexible(
                                  child: Text(
                                    store.address.isNotEmpty ? store.address : store.city,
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
                            const SizedBox(height: 6),

                            // Delivery details
                            Row(
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.access_time_filled_rounded, size: 13, color: Color(0xFFFFD500)),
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
                                const SizedBox(width: 10),
                                Text(
                                  '•  Min ${store.minOrderAmount.toInt()} TMT',
                                  style: GoogleFonts.nunito(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                                const Spacer(),
                                // Frosted Arrow
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: store.isOpen
                                        ? const Color(0xFFEDE9FE).withValues(alpha: 0.85)
                                        : const Color(0xFFF1F5F9).withValues(alpha: 0.85),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.95),
                                      width: 1,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF5D3EBC).withValues(alpha: store.isOpen ? 0.1 : 0.03),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    size: 11,
                                    color: store.isOpen ? const Color(0xFF5D3EBC) : const Color(0xFF94A3B8),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
  }

  Widget _buildFloatingCartBar(BuildContext context, CartProvider cart) {
    final totalCount = cart.items.fold(0, (total, i) => total + i.quantity);
    final totalPrice = cart.totalPrice;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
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

  Widget _buildBottomNav(
    BuildContext context,
    LanguageProvider lang,
    CartProvider cart,
    NavigationProvider navProvider,
  ) {
    final selectedIndex = navProvider.selectedIndex;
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
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              _buildBottomNavItem(
                index: 0,
                activeIcon: Icons.dashboard_rounded,
                inactiveIcon: Icons.dashboard_rounded,
                label: lang.translate('nav_deals'),
                isSelected: selectedIndex == 0,
                onTap: () {
                  navProvider.setIndex(0);
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
              ),
              _buildBottomNavItem(
                index: 1,
                activeIcon: Icons.receipt_long_rounded,
                inactiveIcon: Icons.receipt_long_rounded,
                label: lang.translate('nav_orders'),
                isSelected: selectedIndex == 1,
                onTap: () {
                  navProvider.setIndex(1);
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
              ),
              _buildBottomCenterItem(
                label: lang.translate('nav_order_now'),
                onTap: () {
                  navProvider.setIndex(2);
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
              ),
              _buildBottomNavItem(
                index: 3,
                activeIcon: Icons.shopping_cart_rounded,
                inactiveIcon: Icons.shopping_cart_rounded,
                label: lang.translate('nav_cart'),
                isSelected: selectedIndex == 3,
                badgeCount: cart.items.fold(0, (acc, item) => acc + item.quantity),
                onTap: () {
                  Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute(builder: (_) => const CartPage()),
                  );
                },
              ),
              _buildBottomNavItem(
                index: 4,
                activeIcon: Icons.person_rounded,
                inactiveIcon: Icons.person_rounded,
                label: lang.translate('nav_profile'),
                isSelected: selectedIndex == 4,
                onTap: () {
                  navProvider.setIndex(4);
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomCenterItem({
    required String label,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          color: Colors.transparent,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: 36,
                child: OverflowBox(
                  maxHeight: 74,
                  maxWidth: 74,
                  alignment: Alignment.topCenter,
                  child: Stack(
                    alignment: Alignment.topCenter,
                    clipBehavior: Clip.none,
                    children: [
                      // Arka beyaz kavisli zemin
                      Transform.translate(
                        offset: const Offset(0, -15),
                        child: Container(
                          width: 58,
                          height: 35,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(29),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 6,
                                offset: const Offset(0, -2),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // 3D Kurye Sarı Buton
                      Transform.translate(
                        offset: const Offset(0, -11),
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFFFFF380),
                                Color(0xFFFFD500),
                                Color(0xFFFFB800),
                              ],
                            ),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.85),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFFD500).withValues(alpha: 0.45),
                                blurRadius: 14,
                                spreadRadius: 1,
                                offset: const Offset(0, 3),
                              ),
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(4.0),
                              child: Image.asset(
                                'assets/images/nav_courier_3d.png',
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.2,
                  color: const Color(0xFF0F172A),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavItem({
    required int index,
    required IconData activeIcon,
    required IconData inactiveIcon,
    required String label,
    required bool isSelected,
    int badgeCount = 0,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          color: Colors.transparent,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: 26,
                child: Center(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Icon(
                        isSelected ? activeIcon : inactiveIcon,
                        color: isSelected ? const Color(0xFF5D3EBC) : const Color(0xFF0F172A),
                        size: 24,
                      ),
                      if (badgeCount > 0)
                        Positioned(
                          right: -6,
                          top: -4,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Color(0xFFFFD500),
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              badgeCount.toString(),
                              style: const TextStyle(
                                color: Color(0xFF2B0F6B),
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.nunito(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                  color: isSelected ? const Color(0xFF5D3EBC) : const Color(0xFF0F172A),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
