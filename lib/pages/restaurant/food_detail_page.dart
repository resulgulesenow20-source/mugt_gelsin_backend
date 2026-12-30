import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/providers/cart_provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/core/utils/app_navigator.dart';
import 'package:mugut_gelsin/widgets/cart_dialogs.dart';
import 'package:mugut_gelsin/pages/home/widgets/review_section.dart';
import 'package:mugut_gelsin/pages/restaurant/restaurant_detail_page.dart' show detectFoodCategory;

class FoodDetailPage extends StatefulWidget {
  final Food food;
  final String? restaurantId;
  final String? restaurantName;
  final double? minOrderAmount;
  final double? deliveryFee;
  final bool restaurantIsOpen;
  final String? deliveryTime;
  final bool goToCartOnAdd;

  const FoodDetailPage({
    super.key,
    required this.food,
    this.restaurantId,
    this.restaurantName,
    this.minOrderAmount,
    this.deliveryFee,
    this.restaurantIsOpen = true,
    this.deliveryTime,
    this.goToCartOnAdd = false,
  });

  @override
  State<FoodDetailPage> createState() => _FoodDetailPageState();
}

class _FoodDetailPageState extends State<FoodDetailPage> {
  final TextEditingController _noteController = TextEditingController();
  int _quantity = 1;
  final Set<Food> _selectedExtras = {};
  List<Food> _restaurantDrinks = [];
  List<Food> _restaurantDesserts = [];
  List<Food> _restaurantSides = [];
  bool _isLoadingExtras = true;

  @override
  void initState() {
    super.initState();
    _loadRestaurantExtras();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadRestaurantExtras() async {
    if (widget.restaurantId == null || widget.restaurantId!.isEmpty) {
      if (mounted) setState(() => _isLoadingExtras = false);
      return;
    }
    try {
      final Set<String> targetShopIds = {widget.restaurantId!};

      // Also lookup Dukkanlar to find mugut_id, id, and phone (skip deleted/empty stub docs)
      try {
        Map<String, dynamic>? validData;
        String? validDocId;
        final dukkanDoc = await FirebaseFirestore.instance.collection('Dukkanlar').doc(widget.restaurantId).get();
        if (dukkanDoc.exists && dukkanDoc.data() != null && dukkanDoc.data()!['deleted'] != true) {
          final d = dukkanDoc.data()!;
          final rName = (d['restaurantName'] ?? d['name'] ?? '').toString().trim();
          if (rName.isNotEmpty) {
            validData = d;
            validDocId = dukkanDoc.id;
          }
        }
        if (validData == null) {
          for (final field in ['mugut_id', 'id', 'phone']) {
            final q = await FirebaseFirestore.instance
                .collection('Dukkanlar')
                .where(field, isEqualTo: widget.restaurantId)
                .get();
            for (final doc in q.docs) {
              final d = doc.data();
              if (d['deleted'] != true && (d['restaurantName'] ?? d['name'] ?? '').toString().trim().isNotEmpty) {
                validData = d;
                validDocId = doc.id;
                break;
              }
            }
            if (validData != null) break;
          }
        }
        if (validData != null) {
          if (validDocId != null) targetShopIds.add(validDocId);
          if (validData['mugut_id'] != null) targetShopIds.add(validData['mugut_id'].toString());
          if (validData['id'] != null) targetShopIds.add(validData['id'].toString());
          if (validData['phone'] != null) targetShopIds.add(validData['phone'].toString());
        }
      } catch (e) {
        debugPrint("Dukkan lookup error: $e");
      }

      // Query Menuler collection
      List<DocumentSnapshot> menuDocs = [];
      for (final sId in targetShopIds) {
        try {
          final q = await FirebaseFirestore.instance
              .collection('Menuler')
              .where('shop_id', isEqualTo: sId)
              .get();
          for (final doc in q.docs) {
            if (!menuDocs.any((d) => d.id == doc.id)) {
              menuDocs.add(doc);
            }
          }
        } catch (e) {
          debugPrint("Error querying Menuler for shop_id $sId: $e");
        }
      }

      // If still empty, also check where shopId == sId
      if (menuDocs.isEmpty) {
        for (final sId in targetShopIds) {
          final q2 = await FirebaseFirestore.instance
              .collection('Menuler')
              .where('shopId', isEqualTo: sId)
              .get();
          for (final doc in q2.docs) {
            if (!menuDocs.any((d) => d.id == doc.id)) {
              menuDocs.add(doc);
            }
          }
        }
      }

      final drinks = <Food>[];
      final desserts = <Food>[];
      final sides = <Food>[];

      for (final doc in menuDocs) {
        final data = doc.data() as Map<String, dynamic>;
        if (data['deleted'] == true) continue;
        if (data['isAvailable'] == false || data['inStock'] == false || data['stock'] == 0) continue;
        final statusStr = (data['status'] ?? '').toString().toLowerCase();
        if (statusStr == 'closed' || statusStr == 'kapali' || statusStr == 'yapyk') continue;
        final foodId = doc.id;
        final foodName = (data['name'] ?? data['İsim'] ?? '').toString();
        if (foodId == widget.food.id || foodName.toLowerCase().trim() == widget.food.name.toLowerCase().trim()) continue;

        double parsedPrice = 0.0;
        if (data['price'] != null) {
          parsedPrice = double.tryParse(data['price'].toString()) ?? 0.0;
        } else if (data['Fiyat'] != null) {
          parsedPrice = double.tryParse(data['Fiyat'].toString()) ?? 0.0;
        }

        final f = Food(
          id: foodId,
          name: foodName,
          description: (data['description'] ?? data['Açıklama'] ?? '').toString(),
          price: parsedPrice,
          imageUrl: (data['image_url'] ?? data['imageUrl'] ?? data['Resim'] ?? '').toString(),
          category: (data['category'] ?? data['kategori'] ?? data['Kategori'] ?? '').toString(),
        );

        final cat = detectFoodCategory(f);
        final n = f.name.toLowerCase();
        final d = f.description.toLowerCase();

        // 🥤 İçecekler & Ayran
        if (cat == 'drinks' ||
            n.contains('ayran') ||
            n.contains('aýran') ||
            n.contains('suw') ||
            n.contains('kola') ||
            n.contains('cola') ||
            n.contains('fanta') ||
            n.contains('sprite') ||
            n.contains('pepsi') ||
            n.contains('çay') ||
            n.contains('kofe') ||
            n.contains('kompot') ||
            n.contains('şire') ||
            n.contains('limonad') ||
            n.contains('gazly') ||
            n.contains('soda') ||
            n.contains('lipton')) {
          drinks.add(f);
        }
        // 🍰 Tatlılar & Süýjülikler
        else if (cat == 'dessert' ||
            n.contains('tatly') ||
            n.contains('tatlı') ||
            n.contains('süýji') ||
            n.contains('tort') ||
            n.contains('keks') ||
            n.contains('pirog') ||
            n.contains('dondurma') ||
            n.contains('pahlawa') ||
            n.contains('baklava') ||
            n.contains('şirniýat') ||
            d.contains('desert') ||
            d.contains('tatlı')) {
          desserts.add(f);
        }
        // 🍟 Yan lezzetler / Küçük şeyler / Çorbalar
        else if (cat == 'salad' ||
            cat == 'soup' ||
            cat == 'other' ||
            n.contains('fri') ||
            n.contains('patates') ||
            n.contains('kartoşka') ||
            n.contains('sous') ||
            n.contains('sos') ||
            n.contains('salat') ||
            n.contains('çips') ||
            n.contains('çorba') ||
            n.contains('çörek') ||
            n.contains('meze')) {
          sides.add(f);
        }
      }

      if (mounted) {
        setState(() {
          _restaurantDrinks = drinks;
          _restaurantDesserts = desserts;
          _restaurantSides = sides;
          _isLoadingExtras = false;
        });
        return;
      }
    } catch (e) {
      debugPrint("Error loading restaurant extras from Menuler: $e");
    }

    if (mounted) {
      setState(() => _isLoadingExtras = false);
    }
  }

  Widget _buildSmartImage(
    String url, {
    BoxFit fit = BoxFit.cover,
    Alignment alignment = Alignment.center,
    int? cacheWidth = 600,
  }) {
    final cleanUrl = url.trim();
    Widget burgerFallback() => Container(
          color: const Color(0xFFF8FAFC),
          child: const Center(
            child: Icon(Icons.lunch_dining_rounded, color: Color(0xFFCBD5E1), size: 52),
          ),
        );

    if (cleanUrl.startsWith('http://') || cleanUrl.startsWith('https://')) {
      if (kIsWeb) {
        return Image.network(
          cleanUrl,
          fit: fit,
          alignment: alignment,
          filterQuality: FilterQuality.high,
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return Container(
              color: Colors.white,
              child: const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D24C6)),
                ),
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) => burgerFallback(),
        );
      }
      return CachedNetworkImage(
        imageUrl: cleanUrl,
        fit: fit,
        alignment: alignment,
        filterQuality: FilterQuality.high,
        memCacheWidth: cacheWidth,
        placeholder: (context, url) => Container(
          color: Colors.white,
          child: const Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D24C6)),
            ),
          ),
        ),
        errorWidget: (context, url, error) => burgerFallback(),
      );
    } else if (cleanUrl.startsWith('assets/')) {
      return Image.asset(
        cleanUrl,
        fit: fit,
        alignment: alignment,
        filterQuality: FilterQuality.high,
        cacheWidth: kIsWeb ? null : cacheWidth,
        errorBuilder: (context, error, stackTrace) => burgerFallback(),
      );
    } else {
      return burgerFallback();
    }
  }

  void _openFullImageViewer(BuildContext context, String url) {
    if (url.trim().isEmpty) return;
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.9),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          fit: StackFit.expand,
          children: [
            InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.0,
              child: Center(
                child: _buildSmartImage(url, fit: BoxFit.contain, cacheWidth: null),
              ),
            ),
            Positioned(
              top: MediaQuery.of(ctx).padding.top + 14,
              right: 16,
              child: IconButton(
                onPressed: () => Navigator.pop(ctx),
                style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.2)),
                icon: const Icon(Icons.close_rounded, color: Colors.white, size: 26),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onAddToCart({bool quickOrder = false}) {
    final lang = context.read<LanguageProvider>();
    final isRu = lang.selectedLang == 'RU';

    if (!widget.restaurantIsOpen) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(lang.get('shop_closed_warning').isNotEmpty
              ? lang.get('shop_closed_warning')
              : (isRu ? "Этот ресторан сейчас закрыт." : "Bu restoran häzir ýapyk.")),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (!widget.food.isAvailable || !widget.food.inStock) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isRu
                ? "Этот товар временно закончился."
                : (lang.selectedLang == 'TR' ? "Bu ürün stokta tükenmiştir." : "Bu haryt wagtlaýynça gutardy."),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final cartProvider = context.read<CartProvider>();

    final String? finalNote = _noteController.text.trim().isNotEmpty
        ? _noteController.text.trim()
        : null;

    void addItems() {
      // Add primary food
      cartProvider.addToCart(
        widget.food,
        restaurantId: widget.restaurantId,
        restaurantName: widget.restaurantName,
        minOrderAmount: widget.minOrderAmount,
        deliveryFee: widget.deliveryFee,
        note: finalNote,
        quantity: _quantity,
      );

      // Add selected extras
      for (final extra in _selectedExtras) {
        cartProvider.addToCart(
          extra,
          restaurantId: widget.restaurantId,
          restaurantName: widget.restaurantName,
          minOrderAmount: widget.minOrderAmount,
          deliveryFee: widget.deliveryFee,
          quantity: 1,
        );
      }
    }

    final rootNav = Navigator.of(context, rootNavigator: true);
    final messenger = ScaffoldMessenger.of(context);

    if (cartProvider.canAddToCart(widget.restaurantId)) {
      addItems();

      if (quickOrder) {
        AppNavigator.openCart(context, rootNavigator: rootNav, messenger: messenger);
      } else {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            content: Text("${widget.food.name} (${_quantity}x) ${lang.get('added_to_cart')}"),
            backgroundColor: const Color(0xFF5D24C6),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            duration: const Duration(seconds: 3),
            action: SnackBarAction(
              label: lang.selectedLang == 'RU' ? 'В корзину' : (lang.selectedLang == 'TR' ? 'Sepete git' : 'Sebede git'),
              textColor: const Color(0xFFFFD500),
              onPressed: () {
                AppNavigator.openCart(context, rootNavigator: rootNav, messenger: messenger);
              },
            ),
          ),
        );
        Navigator.pop(context);
      }
    } else {
      CartDialogs.showDifferentRestaurantDialog(
        context: context,
        food: widget.food,
        restaurantId: widget.restaurantId,
        restaurantName: widget.restaurantName,
        minOrderAmount: widget.minOrderAmount,
        deliveryFee: widget.deliveryFee,
        note: finalNote,
        quantity: _quantity,
        onSuccess: () {
          for (final extra in _selectedExtras) {
            cartProvider.addToCart(
              extra,
              restaurantId: widget.restaurantId,
              restaurantName: widget.restaurantName,
              minOrderAmount: widget.minOrderAmount,
              deliveryFee: widget.deliveryFee,
              quantity: 1,
            );
          }
          if (quickOrder) {
            AppNavigator.openCart(context, rootNavigator: rootNav, messenger: messenger);
          } else {
            messenger.hideCurrentSnackBar();
            messenger.showSnackBar(
              SnackBar(
                content: Text(lang.get('cart_cleared_and_added')),
                backgroundColor: const Color(0xFF5D24C6),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                action: SnackBarAction(
                  label: lang.selectedLang == 'RU' ? 'В корзину' : (lang.selectedLang == 'TR' ? 'Sepete git' : 'Sebede git'),
                  textColor: const Color(0xFFFFD500),
                  onPressed: () {
                    AppNavigator.openCart(context, rootNavigator: rootNav, messenger: messenger);
                  },
                ),
              ),
            );
            Navigator.pop(context);
          }
        },
      );
    }
  }

  Widget _buildExtraCard(Food item, bool isSelected, VoidCallback onToggle) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFFFAF5FF) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected ? const Color(0xFF5D3EBC) : const Color(0xFFE5E7EB),
          width: isSelected ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: item.imageUrl.isNotEmpty
                      ? _buildSmartImage(item.imageUrl, fit: BoxFit.cover)
                      : Container(
                          color: const Color(0xFFF3F4F6),
                          child: const Icon(Icons.restaurant_rounded, color: Color(0xFF5D3EBC), size: 22),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 13.5,
                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                        color: const Color(0xFF1E0A45),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (item.description.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.description,
                        style: const TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 11,
                          color: Color(0xFF9CA3AF),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                "+${item.price.toStringAsFixed(0)} TMT",
                style: const TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF5D3EBC),
                ),
              ),
              const SizedBox(width: 10),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? const Color(0xFF5D3EBC) : const Color(0xFFF5F3FF),
                  border: Border.all(
                    color: isSelected ? const Color(0xFF5D3EBC) : const Color(0xFFDDD6FE),
                    width: 1.2,
                  ),
                ),
                child: Icon(
                  isSelected ? Icons.check_rounded : Icons.add_rounded,
                  size: 17,
                  color: isSelected ? Colors.white : const Color(0xFF5D3EBC),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    final isRu = lang.selectedLang == 'RU';

    final String rawResName = (widget.restaurantName != null && widget.restaurantName!.isNotEmpty)
        ? widget.restaurantName!
        : "Alem Kafe";

    // Clean title case for restaurant name
    final String resName = rawResName.split(' ').map((w) {
      if (w.isEmpty) return w;
      return w[0].toUpperCase() + w.substring(1);
    }).join(' ');

    final double baseTotal = widget.food.price * _quantity;
    final double extrasTotal = _selectedExtras.fold(0.0, (total, f) => total + f.price);
    final double totalPrice = baseTotal + extrasTotal;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF531ABF),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            color: Color(0xFF531ABF),
          ),
        ),
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        elevation: 0,
        leading: Center(
          child: InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.25),
                  width: 1,
                ),
              ),
              child: const Icon(Icons.close_rounded, color: Colors.white, size: 20),
            ),
          ),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                resName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.nunito(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.verified_rounded, color: Color(0xFF60A5FA), size: 17),
          ],
        ),
        centerTitle: true,
        actions: const [
          SizedBox(width: 48),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 📸 Hero Food Image (full edge-to-edge width, tall framing, high resolution)
            GestureDetector(
              onTap: () => _openFullImageViewer(context, widget.food.imageUrl),
              child: SizedBox(
                height: math.min(340.0, math.max(270.0, MediaQuery.of(context).size.height * 0.39)),
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(
                      tag: 'food_${widget.food.id}_${widget.restaurantId}',
                      child: _buildSmartImage(
                        widget.food.imageUrl,
                        fit: BoxFit.cover,
                        alignment: const Alignment(0.0, 0.15),
                        cacheWidth: 1400,
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      height: 46,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.35),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (widget.food.isGelsinExclusive && widget.food.exclusiveApproved)
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF4312A8), Color(0xFF5E23D8)],
                            ),
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.25),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.workspace_premium_rounded, color: Color(0xFFFFD500), size: 14),
                              const SizedBox(width: 4),
                              Text(
                                isRu ? "Только в Gelsin" : (lang.selectedLang == 'TR' ? "Sadece Gelsin'de" : "Diňe Gelsin'de"),
                                style: GoogleFonts.nunito(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900),
                              ),
                              if (widget.food.discountPercent > 0) ...[
                                const SizedBox(width: 5),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFD500),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    "-%${widget.food.discountPercent}",
                                    style: GoogleFonts.nunito(color: const Color(0xFF2B0F6B), fontSize: 10, fontWeight: FontWeight.w900),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    if (widget.food.imageUrl.trim().isNotEmpty)
                      Positioned(
                        bottom: 10,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.zoom_out_map_rounded, color: Colors.white, size: 16),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // 🏷️ Food Title, Price & Description
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                Text(
                                  widget.food.name.isNotEmpty
                                      ? (widget.food.name[0].toUpperCase() + widget.food.name.substring(1))
                                      : '',
                                  style: GoogleFonts.nunito(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.3,
                                    color: const Color(0xFF1E0A45),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF3F4F6),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: const Color(0xFFE5E7EB), width: 1.0),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.access_time_rounded, size: 12.5, color: Color(0xFF4B5563)),
                                      const SizedBox(width: 4),
                                      Text(
                                        Restaurant.formatDeliveryTime(widget.deliveryTime, lang.selectedLang),
                                        style: GoogleFonts.nunito(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF374151),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (widget.food.description.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                widget.food.description,
                                style: GoogleFonts.nunito(
                                  fontSize: 13,
                                  color: const Color(0xFF6B7280),
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (widget.food.oldPrice != null && widget.food.oldPrice! > widget.food.price)
                            Text(
                              "${widget.food.oldPrice!.toStringAsFixed(0)} TMT",
                              style: GoogleFonts.nunito(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF475569),
                                decoration: TextDecoration.lineThrough,
                                decorationColor: const Color(0xFFEF4444),
                                decorationThickness: 2.0,
                              ),
                            ),
                          Text(
                            "${widget.food.price.toStringAsFixed(0)} TMT",
                            style: GoogleFonts.nunito(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.3,
                              color: const Color(0xFF5D3EBC),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const Divider(height: 1, color: Color(0xFFF3F4F6)),

            // ⭐️ 1. Komentariýalar (Customer Reviews Section)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: ReviewSection(
                restaurantId: widget.restaurantId ?? '',
                docId: null,
                restaurantName: widget.restaurantName,
              ),
            ),

            if (_isLoadingExtras)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24.0),
                child: Center(
                  child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D24C6)),
                ),
              )
            else ...[
              // 🥤 1. İçecekler & Ayran (Eğer restoranda varsa)
              if (_restaurantDrinks.isNotEmpty) ...[
                const Divider(height: 1, color: Color(0xFFF3F4F6)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Text("🥤", style: TextStyle(fontSize: 16)),
                              const SizedBox(width: 8),
                              Text(
                                isRu ? "Напитки и айран" : "Içgiler & Aýran",
                                style: const TextStyle(
                                  fontFamily: 'Nunito',
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF1E0A45),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            isRu ? "Выберите напиток" : "Içgi saýlaň",
                            style: const TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 11.5,
                              color: Color(0xFF5D24C6),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Column(
                        children: _restaurantDrinks.map((drink) {
                          final isSelected = _selectedExtras.contains(drink);
                          return _buildExtraCard(
                            drink,
                            isSelected,
                            () => setState(() {
                              if (isSelected) {
                                _selectedExtras.remove(drink);
                              } else {
                                _selectedExtras.add(drink);
                              }
                            }),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ],

              // 🍰 2. Tatlılar & Süýjülikler (Eğer restoranda varsa)
              if (_restaurantDesserts.isNotEmpty) ...[
                const Divider(height: 1, color: Color(0xFFF3F4F6)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Text("🍰", style: TextStyle(fontSize: 16)),
                              const SizedBox(width: 8),
                              Text(
                                isRu ? "Десерты и сладости" : "Süýjülikler & Tatlylar",
                                style: const TextStyle(
                                  fontFamily: 'Nunito',
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF1E0A45),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            isRu ? "Выберите десерт" : "Tatly saýlaň",
                            style: const TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 11.5,
                              color: Color(0xFF5D24C6),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Column(
                        children: _restaurantDesserts.map((dessert) {
                          final isSelected = _selectedExtras.contains(dessert);
                          return _buildExtraCard(
                            dessert,
                            isSelected,
                            () => setState(() {
                              if (isSelected) {
                                _selectedExtras.remove(dessert);
                              } else {
                                _selectedExtras.add(dessert);
                              }
                            }),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ],

              // 🍟 3. Yan Lezzetler / Küçük Şeyler (Eğer restoranda varsa)
              if (_restaurantSides.isNotEmpty) ...[
                const Divider(height: 1, color: Color(0xFFF3F4F6)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Text("🍟", style: TextStyle(fontSize: 16)),
                              const SizedBox(width: 8),
                              Text(
                                isRu ? "Хорошо сочетается" : "Ýany bilen gowy gider",
                                style: const TextStyle(
                                  fontFamily: 'Nunito',
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF1E0A45),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            isRu ? "Дополнительно" : "Goşmaça saýlaň",
                            style: const TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 11.5,
                              color: Color(0xFF5D24C6),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Column(
                        children: _restaurantSides.map((side) {
                          final isSelected = _selectedExtras.contains(side);
                          return _buildExtraCard(
                            side,
                            isSelected,
                            () => setState(() {
                              if (isSelected) {
                                _selectedExtras.remove(side);
                              } else {
                                _selectedExtras.add(side);
                              }
                            }),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ],
            ],

            const Divider(height: 1, color: Color(0xFFF3F4F6)),

            // ✍️ 4. Restorana Bellik (Order Note)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isRu ? "Примечание к заказу" : "Bellik (islege görä)",
                    style: const TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF4B5563),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _noteController,
                    maxLength: 120,
                    decoration: InputDecoration(
                      hintText: isRu
                          ? "Например: без лука, салфетки..."
                          : "Mysal üçin: sogansyz bolsun...",
                      hintStyle: const TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 12.5,
                        color: Color(0xFF9CA3AF),
                      ),
                      counterText: "",
                      filled: true,
                      fillColor: const Color(0xFFF9FAFB),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFF5D3EBC), width: 1.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),

      // 🛒 5. Modern Sticky Bottom Bar (Stepper + Sepete Ekle Butonu)
      bottomNavigationBar: Builder(
        builder: (context) {
          final mq = MediaQuery.of(context);
          final double systemBottom = [
            mq.padding.bottom,
            mq.viewPadding.bottom,
          ].fold<double>(0.0, (prev, elem) => elem > prev ? elem : prev);
          final double bottomPad = systemBottom > 0 ? (systemBottom + 26.0) : 44.0;

          return Container(
            padding: EdgeInsets.fromLTRB(16, 12, 16, bottomPad),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: Row(
              children: [
                // Sol: Adet Seçici [- 1 +]
              Container(
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F3FF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE9D5FF), width: 1.0),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove_rounded, size: 20, color: Color(0xFF5D24C6)),
                      onPressed: () {
                        if (_quantity > 1) {
                          setState(() => _quantity--);
                        }
                      },
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      constraints: const BoxConstraints(),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        "$_quantity",
                        style: const TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1E0A45),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_rounded, size: 20, color: Color(0xFF5D24C6)),
                      onPressed: () {
                        setState(() => _quantity++);
                      },
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // Sağ: Büyük Tek Parça "Sebede goş" Butonu
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => _onAddToCart(quickOrder: widget.goToCartOnAdd),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: (widget.restaurantIsOpen && widget.food.isAvailable && widget.food.inStock)
                          ? const Color(0xFF531ABF)
                          : Colors.grey[400],
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      elevation: 2,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          !widget.restaurantIsOpen
                              ? (isRu ? "Закрыто" : (lang.selectedLang == 'TR' ? "Kapalı" : "Ýapyk"))
                              : ((!widget.food.isAvailable || !widget.food.inStock)
                                  ? (isRu ? "Нет в наличии" : (lang.selectedLang == 'TR' ? "Tükendi" : "Wagtlaýyn ýok"))
                                  : (isRu ? "В корзину" : (lang.selectedLang == 'TR' ? "Sepete Ekle" : "Sebede goş"))),
                          style: GoogleFonts.nunito(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 15.5,
                            letterSpacing: -0.2,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            "${totalPrice.toStringAsFixed(0)} TMT",
                            style: GoogleFonts.nunito(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
  }
}
