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

class RestaurantDetailPage extends StatefulWidget {
  final Restaurant restaurant;
  const RestaurantDetailPage({super.key, required this.restaurant});

  @override
  State<RestaurantDetailPage> createState() => _RestaurantDetailPageState();
}

class _RestaurantDetailPageState extends State<RestaurantDetailPage> {
  late Restaurant _currentRestaurant;
  StreamSubscription? _restaurantSub;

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
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
                    child: Text(
                      langProvider.translate('highlights'),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w900,
                        fontSize: 20,
                        color: Color(0xFF1E0A45),
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),

                  // Menu List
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
                      return ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        itemCount: _currentRestaurant.menu.length,
                        itemBuilder: (context, index) {
                          final food = _currentRestaurant.menu[index];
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
