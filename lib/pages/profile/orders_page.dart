import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:mugut_gelsin/pages/orders/order_tracking_page.dart';
import 'package:mugut_gelsin/pages/orders/widgets/premium_review_dialog.dart';
import 'package:mugut_gelsin/utils/cancel_reason_translator.dart';
import 'package:mugut_gelsin/models/order_model.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart' as app_auth;
import 'package:mugut_gelsin/pages/home/widgets/guest_welcome_overlay.dart';
import 'package:mugut_gelsin/core/utils/app_navigator.dart';
import 'package:mugut_gelsin/providers/cart_provider.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:flutter/services.dart';

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  String _selectedFilter = 'all'; // 'all', 'active', 'completed'

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final authProvider = context.watch<app_auth.AuthProvider>();
    final String? effectiveUid = currentUser?.uid ?? authProvider.userId;
    final langProvider = context.watch<LanguageProvider>();
    final isTr = langProvider.selectedLang == 'TR';
    final isRu = langProvider.selectedLang == 'RU';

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
        backgroundColor: const Color(0xFFF8F9FA),
        body: Column(
          children: [
            // Üst Orijinal Gelsin Mor Başlık Alanı (Kararma olmadan temiz mor)
            Container(
              color: const Color(0xFF531ABF),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                  child: SizedBox(
                    height: 44,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        if (Navigator.canPop(context))
                          Positioned(
                            left: 0,
                            child: InkWell(
                              onTap: () => Navigator.pop(context),
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                        // Ortalanmış Başlık: Sargytlarym / Siparişlerim / Мои заказы
                        Center(
                          child: Text(
                            isTr ? "Siparişlerim" : (isRu ? "Мои заказы" : "Sargytlarym"),
                            style: GoogleFonts.nunito(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Gövde Alanı - Düz Temiz Bağlantı
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Color(0xFFF8F9FB),
                ),
                child: Column(
                  children: [
            const SizedBox(height: 12),
            // Segmented Filter Bar: Tümü | Aktif | Geçmiş
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _buildSegmentedFilter(isTr, isRu),
            ),
            const SizedBox(height: 12),

            // Order List Area
            Expanded(
              child: effectiveUid == null
                  ? _buildGuestView(context, isTr, isRu)
                  : StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('Emirler')
                          .where('customerUid', isEqualTo: effectiveUid)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(color: Color(0xFF432098)),
                          );
                        }

                        final docs = snapshot.data?.docs ?? [];
                        var allOrders = docs
                            .map((doc) => OrderModel.fromFirestore(doc.data() as Map<String, dynamic>, doc.id))
                            .toList();
                        allOrders.sort((a, b) => b.timestamp.compareTo(a.timestamp));

                        // Find active order for top highlight card (preparing, onWay, pending)
                        OrderModel? activeHighlightOrder;
                        final activeOrders = allOrders.where((order) =>
                            order.status == OrderStatus.preparing ||
                            order.status == OrderStatus.onWay ||
                            order.status == OrderStatus.pending).toList();
                        if (activeOrders.isNotEmpty) {
                          activeHighlightOrder = activeOrders.first;
                        }

                        // Apply segmented filter
                        var displayedOrders = List<OrderModel>.from(allOrders);
                        if (_selectedFilter == 'active') {
                          displayedOrders = displayedOrders.where((order) =>
                              order.status == OrderStatus.pending ||
                              order.status == OrderStatus.preparing ||
                              order.status == OrderStatus.onWay).toList();
                        } else if (_selectedFilter == 'completed') {
                          displayedOrders = displayedOrders.where((order) =>
                              order.status == OrderStatus.delivered ||
                              order.status == OrderStatus.cancelled).toList();
                        }

                        if (allOrders.isEmpty || displayedOrders.isEmpty) {
                          return _buildEmptyOrdersView(isTr, isRu);
                        }

                        // Date Grouping: Bugün vs Son siparişler
                        final now = DateTime.now();
                        final todayOrders = displayedOrders.where((order) =>
                            order.timestamp.year == now.year &&
                            order.timestamp.month == now.month &&
                            order.timestamp.day == now.day).toList();
                        final olderOrders = displayedOrders.where((order) => !(
                            order.timestamp.year == now.year &&
                            order.timestamp.month == now.month &&
                            order.timestamp.day == now.day)).toList();

                        return StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('Yorumlar')
                              .where('userId', isEqualTo: effectiveUid)
                              .snapshots(),
                          builder: (context, reviewSnap) {
                            final Map<String, Map<String, dynamic>> reviewByOrderId = {};
                            for (final rDoc in reviewSnap.data?.docs ?? const []) {
                              final rData = rDoc.data() as Map<String, dynamic>? ?? {};
                              final rOrderId = (rData['orderId'] ?? '').toString().trim();
                              if (rOrderId.isNotEmpty) {
                                reviewByOrderId[rOrderId] = rData;
                              }
                            }

                            return ListView(
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                              physics: const BouncingScrollPhysics(),
                              children: [
                                // 🌟 Highlight Active Order Card (If active order exists and not in completed tab)
                                if (activeHighlightOrder != null && _selectedFilter != 'completed') ...[
                                  _buildActiveOrderBanner(context, activeHighlightOrder, isTr, isRu),
                                  const SizedBox(height: 6),
                                ],

                                // Bugün Section
                                if (todayOrders.isNotEmpty) ...[
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8, bottom: 10),
                                    child: Text(
                                      isTr ? "Bugün" : (isRu ? "Сегодня" : "Şugün"),
                                      style: GoogleFonts.nunito(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFF111827),
                                      ),
                                    ),
                                  ),
                                  ...todayOrders.map((order) => _OrderCard(
                                        order: order,
                                        isTr: isTr,
                                        isRu: isRu,
                                        hasExistingReview: reviewByOrderId.containsKey(order.id),
                                        reviewData: reviewByOrderId[order.id],
                                      )),
                                ],

                                // Son Siparişler Section
                                if (olderOrders.isNotEmpty) ...[
                                  Padding(
                                    padding: EdgeInsets.only(top: todayOrders.isNotEmpty ? 12 : 8, bottom: 10),
                                    child: Text(
                                      isTr ? "Son siparişler" : (isRu ? "Недавние заказы" : "Soňky sargytlar"),
                                      style: GoogleFonts.nunito(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFF111827),
                                      ),
                                    ),
                                  ),
                                  ...olderOrders.map((order) => _OrderCard(
                                        order: order,
                                        isTr: isTr,
                                        isRu: isRu,
                                        hasExistingReview: reviewByOrderId.containsKey(order.id),
                                        reviewData: reviewByOrderId[order.id],
                                      )),
                                ],

                                const SizedBox(height: 100), // Bottom padding for navigation bar
                              ],
                            );
                          },
                        );
                      },
                    ),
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

  Widget _buildSegmentedFilter(bool isTr, bool isRu) {
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1.0),
      ),
      padding: const EdgeInsets.all(3.5),
      child: Row(
        children: [
          _buildSegmentItem('all', Icons.grid_view_rounded, isTr ? 'Tümü' : (isRu ? 'Все' : 'Ählisi')),
          _buildDivider('all', 'active'),
          _buildSegmentItem('active', Icons.access_time_rounded, isTr ? 'Aktif' : (isRu ? 'Активные' : 'Işjeň')),
          _buildDivider('active', 'completed'),
          _buildSegmentItem('completed', Icons.history_rounded, isTr ? 'Geçmiş' : (isRu ? 'История' : 'Geçen')),
        ],
      ),
    );
  }

  Widget _buildSegmentItem(String key, IconData icon, String label) {
    final isSelected = _selectedFilter == key;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedFilter = key;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF432098) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected ? Colors.white : const Color(0xFF374151),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected ? Colors.white : const Color(0xFF374151),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDivider(String leftKey, String rightKey) {
    if (_selectedFilter == leftKey || _selectedFilter == rightKey) {
      return const SizedBox(width: 1);
    }
    return Container(
      width: 1,
      height: 18,
      color: const Color(0xFFE5E7EB),
    );
  }

  Widget _buildActiveOrderBanner(BuildContext context, OrderModel order, bool isTr, bool isRu) {
    final itemsCount = order.items.fold(0, (sum, i) => sum + i.quantity);
    final priceStr = "${order.totalPrice.toStringAsFixed(order.totalPrice % 1 == 0 ? 0 : 2)} TMT";

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => OrderTrackingPage(orderId: order.id)),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(top: 4, bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFEDE9FE), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF5D3EBC).withOpacity(0.06),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Left: Restaurant photo / logo with cute status badge
            Stack(
              clipBehavior: Clip.none,
              children: [
                _RestaurantAvatar(
                  shopId: order.shopId,
                  shopName: order.shopName,
                  size: 56,
                  items: order.items,
                ),
                Positioned(
                  bottom: -2,
                  right: -2,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF432098),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(
                      Icons.delivery_dining_rounded,
                      size: 13,
                      color: Color(0xFFFFD500),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 14),
            // Middle: Restaurant name, Status badge, items & price
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.shopName.isNotEmpty ? order.shopName : "Gelsin",
                    style: GoogleFonts.nunito(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF111827),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.soup_kitchen_rounded, size: 13, color: Color(0xFFEA580C)),
                        const SizedBox(width: 4),
                        Text(
                          order.status == OrderStatus.preparing
                              ? (isTr ? "Hazırlanıyor" : (isRu ? "Готовится" : "Taýýarlanýar"))
                              : (order.status == OrderStatus.onWay
                                  ? (isTr ? "Yolda" : (isRu ? "В пути" : "Ýolda"))
                                  : (isTr ? "Alındı" : (isRu ? "Принят" : "Kabul edildi"))),
                          style: GoogleFonts.nunito(
                            color: const Color(0xFFEA580C),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.shopping_bag_outlined, size: 14, color: Color(0xFF6B7280)),
                      const SizedBox(width: 4),
                      Text(
                        "$itemsCount ${isTr ? 'ürün' : (isRu ? 'товаров' : 'haryt')}  •  ",
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          color: const Color(0xFF6B7280),
                        ),
                      ),
                      Text(
                        priceStr,
                        style: GoogleFonts.nunito(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF432098),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Right: Round Chevron Button
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(color: const Color(0xFFF1F5F9)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(Icons.chevron_right_rounded, color: Color(0xFF1F2937), size: 20),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScooterIllustration() {
    return Container(
      width: 68,
      height: 68,
      decoration: BoxDecoration(
        color: const Color(0xFFEDE9FE).withOpacity(0.55),
        shape: BoxShape.circle,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Subtle background speed lines
          Positioned(
            left: 6,
            top: 28,
            child: Container(
              width: 14,
              height: 2,
              decoration: BoxDecoration(
                color: const Color(0xFFC4B5FD),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
          Positioned(
            left: 4,
            top: 36,
            child: Container(
              width: 18,
              height: 2,
              decoration: BoxDecoration(
                color: const Color(0xFFC4B5FD),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
          // Scooter icon
          const Icon(
            Icons.two_wheeler_rounded,
            size: 44,
            color: Color(0xFF432098),
          ),
          // Yellow g box attached to back
          Positioned(
            top: 14,
            left: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFFFD500),
                borderRadius: BorderRadius.circular(5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.18),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Text(
                "g",
                style: GoogleFonts.nunito(
                  color: const Color(0xFF220C55),
                  fontWeight: FontWeight.w900,
                  fontSize: 11,
                  height: 1.0,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuestView(BuildContext context, bool isTr, bool isRu) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(
                color: Color(0xFFEDE9FE),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.receipt_long_rounded, size: 40, color: Color(0xFF432098)),
            ),
            const SizedBox(height: 20),
            Text(
              isTr ? "Siparişlerinizi Görüntüleyin" : (isRu ? "Просмотр ваших заказов" : "Sargytlaryňyzy görüň"),
              style: GoogleFonts.nunito(fontSize: 18, fontWeight: FontWeight.w800, color: const Color(0xFF111827)),
            ),
            const SizedBox(height: 8),
            Text(
              isTr
                  ? "Siparişlerinizi takip etmek için lütfen giriş yapın."
                  : (isRu ? "Пожалуйста, войдите, чтобы отслеживать заказы." : "Sargytlary yzarlamak üçin giriň."),
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(fontSize: 13.5, color: const Color(0xFF6B7280)),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => GuestWelcomeOverlay.show(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF432098),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              ),
              child: Text(
                isTr ? "Giriş Yap" : (isRu ? "Войти" : "Giriş et"),
                style: GoogleFonts.nunito(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyOrdersView(bool isTr, bool isRu) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: Color(0xFFF3F4F6),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.shopping_bag_outlined, size: 36, color: Color(0xFF9CA3AF)),
          ),
          const SizedBox(height: 16),
          Text(
            isTr ? "Henüz siparişiniz yok" : (isRu ? "Пока нет заказов" : "Entek sargyt ýok"),
            style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w700, color: const Color(0xFF111827)),
          ),
          const SizedBox(height: 6),
          Text(
            isTr ? "Verdiğiniz siparişler burada listelenecektir." : (isRu ? "Здесь будут отображаться ваши заказы." : "Bu ýerde beren sargytlaryňyz görkeziler."),
            style: GoogleFonts.nunito(fontSize: 13, color: const Color(0xFF6B7280)),
          ),
        ],
      ),
    );
  }
}

class _OrderCard extends StatefulWidget {
  final OrderModel order;
  final bool isTr;
  final bool isRu;
  final bool hasExistingReview;
  final Map<String, dynamic>? reviewData;

  const _OrderCard({
    required this.order,
    required this.isTr,
    required this.isRu,
    this.hasExistingReview = false,
    this.reviewData,
  });

  @override
  State<_OrderCard> createState() => _OrderCardState();
}

class _OrderCardState extends State<_OrderCard> {
  bool _isFavorite = false;

  void _reorder(BuildContext context, OrderModel order) {
    final cartProvider = context.read<CartProvider>();
    final isRu = widget.isRu;
    final isTr = widget.isTr;

    if (cartProvider.items.isNotEmpty && cartProvider.restaurantId != order.shopId) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            isRu ? "Очистить корзину?" : (isTr ? "Sepet Temizlensin mi?" : "Sebet arassalansynmy?"),
            style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
          ),
          content: Text(
            isRu
                ? "В корзине уже есть товары из другого магазина. Заменить их товарами из этого заказа?"
                : (isTr
                    ? "Sepetinizde başka bir restorandan ürünler var. Bu siparişle değiştirmek ister misiniz?"
                    : "Sebetiňizde başga dükandan harytlar bar. Olary bu sargyt bilen çalyşmak isleýärsiňizmi?"),
            style: GoogleFonts.nunito(fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(isRu ? "Отмена" : (isTr ? "Vazgeç" : "Ýatyr")),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5D3EBC),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                cartProvider.clearCart();
                _addOrderItemsToCart(context, order);
              },
              child: Text(
                isRu ? "Да, заменить" : (isTr ? "Evet, Değiştir" : "Hawa, çalyş"),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      );
    } else {
      _addOrderItemsToCart(context, order);
    }
  }

  void _addOrderItemsToCart(BuildContext context, OrderModel order) {
    final cartProvider = context.read<CartProvider>();
    final isRu = widget.isRu;
    final isTr = widget.isTr;

    for (final item in order.items) {
      cartProvider.addToCart(
        Food(
          id: item.name,
          name: item.name,
          description: '',
          price: item.price,
          imageUrl: item.imageUrl ?? '',
          category: '',
        ),
        restaurantId: order.shopId,
        restaurantName: order.shopName,
        quantity: item.quantity > 0 ? item.quantity : 1,
        note: item.note,
      );
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            isRu
                ? "Товары добавлены в корзину!"
                : (isTr ? "Ürünler sepete eklendi!" : "Harytlar sebete goşuldy!"),
          ),
          backgroundColor: const Color(0xFF16A34A),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );

    final rootNav = Navigator.of(context, rootNavigator: true);
    if (rootNav.canPop()) {
      AppNavigator.openCart(context, rootNavigator: rootNav);
    } else {
      context.read<NavigationProvider>().switchToCart();
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final isTr = widget.isTr;
    final isRu = widget.isRu;

    final itemsSummary = order.items.isNotEmpty
        ? order.items.map((e) => "${e.quantity}x ${e.name}").join(', ')
        : (isTr ? "Sipariş detayları" : (isRu ? "Детали заказа" : "Sargyt maglumaty"));

    final String reviewComment = (widget.reviewData?['comment'] ??
            widget.reviewData?['text'] ??
            order.customerReviewComment ??
            '')
        .toString()
        .trim();
    final double reviewRating =
        double.tryParse((widget.reviewData?['rating'] ?? '0').toString()) ?? 0.0;
    final String reviewReply =
        (widget.reviewData?['reply'] ?? order.restaurantReply ?? '')
            .toString()
            .trim();
    final String reviewReplyDate =
        (widget.reviewData?['replyDate'] ?? order.restaurantReplyDate ?? '')
            .toString()
            .trim();
    final String reviewRepliedBy = (widget.reviewData?['repliedBy'] ??
            order.restaurantRepliedBy ??
            order.shopName)
        .toString()
        .trim();

    final priceStr = "${order.totalPrice.toStringAsFixed(order.totalPrice % 1 == 0 ? 0 : 2)} TMT";
    final totalItemsCount = order.items.fold<int>(0, (total, item) => total + (item.quantity > 0 ? item.quantity : 1));

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => OrderTrackingPage(orderId: order.id)),
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Restaurant Name + Favorite Heart Icon
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        order.shopName.isNotEmpty ? order.shopName : "Gelsin",
                        style: GoogleFonts.nunito(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF111827),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Favorite Heart Button
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _isFavorite = !_isFavorite;
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              _isFavorite
                                  ? (isRu ? "Добавлено в избранное ❤️" : (isTr ? "Favorilere eklendi ❤️" : "Halanýanlara goşuldy ❤️"))
                                  : (isRu ? "Удалено из избранного" : (isTr ? "Favorilerden çıkarıldı" : "Halanýanlardan aýryldy")),
                              style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
                            ),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            duration: const Duration(milliseconds: 1500),
                          ),
                        );
                      },
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _isFavorite ? const Color(0xFFFEE2E2) : const Color(0xFFF8FAFC),
                          border: Border.all(
                            color: _isFavorite ? const Color(0xFFFCA5A5) : const Color(0xFFE2E8F0),
                            width: 1,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          _isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          size: 19,
                          color: _isFavorite ? const Color(0xFFEF4444) : const Color(0xFF475569),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 3),

                // Date Row
                Text(
                  DateFormat('dd MMM yyyy / HH:mm').format(order.timestamp),
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    color: const Color(0xFF6B7280),
                    fontWeight: FontWeight.w500,
                  ),
                ),

                const SizedBox(height: 6),

                // Total Price & "Detaylar >" Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: isRu ? "Итого: " : (isTr ? "Toplam: " : "Jemi: "),
                            style: GoogleFonts.nunito(
                              fontSize: 13,
                              color: const Color(0xFF6B7280),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          TextSpan(
                            text: priceStr,
                            style: GoogleFonts.nunito(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF432098),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          isRu ? "Детали" : (isTr ? "Detaylar" : "Sargydy gör"),
                          style: GoogleFonts.nunito(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF5D3EBC),
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: Color(0xFF5D3EBC),
                        ),
                      ],
                    ),
                  ],
                ),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
                ),

                // Status Row with Check/Delivery/Cook Icon
                _buildStatusRow(order, totalItemsCount, isTr, isRu),

                const SizedBox(height: 12),

                // Action Buttons Row: [ 🔄 Tekrarla ] [ ★ Değerlendir / Takip Et ]
                Row(
                  children: [
                    // Tekrarla / Reorder Button
                    Expanded(
                      child: SizedBox(
                        height: 38,
                        child: OutlinedButton(
                          onPressed: () => _reorder(context, order),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFF5D3EBC), width: 1.0),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            backgroundColor: Colors.transparent,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.replay_rounded, size: 16, color: Color(0xFF5D3EBC)),
                              const SizedBox(width: 6),
                              Text(
                                isRu ? "Повторить" : (isTr ? "Tekrarla" : "Gaýtala"),
                                style: GoogleFonts.nunito(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF5D3EBC),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 10),

                    // Right Button: Değerlendir (if delivered, once per order) OR Takip Et (if active)
                    if (order.status == OrderStatus.delivered) ...[
                      Expanded(
                        child: SizedBox(
                          height: 38,
                          child: (order.isRated || widget.hasExistingReview)
                              ? Container(
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF5F3FF),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: const Color(0xFFDDD6FE)),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.check_circle_rounded, size: 15, color: Color(0xFF5D3EBC)),
                                      const SizedBox(width: 5),
                                      Text(
                                        isRu ? "Оценен" : (isTr ? "Değerlendirildi" : "Bahalandyryldy"),
                                        style: GoogleFonts.nunito(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: const Color(0xFF5D3EBC),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : ElevatedButton(
                                  onPressed: () {
                                    showDialog(
                                      context: context,
                                      barrierColor: Colors.transparent,
                                      builder: (ctx) => PremiumReviewDialog(order: order),
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF5D3EBC),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.star_rounded, size: 17, color: Color(0xFFFFD500)),
                                      const SizedBox(width: 5),
                                      Text(
                                        isRu ? "Оценить" : (isTr ? "Değerlendir" : "Bahalandyr"),
                                        style: GoogleFonts.nunito(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                        ),
                      ),
                    ] else ...[
                      // For active or other statuses: Takip Et
                      Expanded(
                        child: SizedBox(
                          height: 38,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (ctx) => OrderTrackingPage(orderId: order.id)),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF5D3EBC),
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.navigation_rounded, size: 15, color: Colors.white),
                                const SizedBox(width: 5),
                                Text(
                                  isRu ? "Отследить" : (isTr ? "Takip Et" : "Yzarla"),
                                  style: GoogleFonts.nunito(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),

                const SizedBox(height: 10),

                // Items summary line
                Text(
                  itemsSummary,
                  style: GoogleFonts.nunito(
                    fontSize: 12.5,
                    color: const Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),

                // Cancel reason if cancelled
                if (order.status == OrderStatus.cancelled && order.cancelReason != null && order.cancelReason!.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFECACA), width: 0.8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline_rounded, color: Color(0xFFDC2626), size: 14),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            "${isRu ? 'Причина:' : (isTr ? 'İptal Nedeni:' : 'Sebäp:')} ${CancelReasonTranslator.translate(order.cancelReason!, context.watch<LanguageProvider>().selectedLang)}",
                            style: GoogleFonts.nunito(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF991B1B),
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Reward bonus pill
                if ((order.earnedReward ?? 0) > 0 || order.totalPrice >= 100.0) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFF0FDF4), Color(0xFFDCFCE7)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF86EFAC)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.stars_rounded, color: Color(0xFF16A34A), size: 14),
                            const SizedBox(width: 5),
                            Text(
                              isRu ? "+2 TMT Бонус" : (isTr ? "+2 TMT Hediye" : "+2 TMT Sowgat"),
                              style: GoogleFonts.nunito(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF15803D),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],

                // Restaurant Reply to Customer Review (visible directly on Sargytlarym card)
                if (reviewReply.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFF5F3FF), Color(0xFFEDE9FE)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFDDD6FE)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (reviewComment.isNotEmpty) ...[
                          Row(
                            children: [
                              if (reviewRating > 0) ...[
                                const Icon(Icons.star_rounded, size: 13, color: Color(0xFFF59E0B)),
                                const SizedBox(width: 2),
                                Text(
                                  reviewRating.toStringAsFixed(1),
                                  style: GoogleFonts.nunito(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF92400E),
                                  ),
                                ),
                                const SizedBox(width: 6),
                              ],
                              Expanded(
                                child: Text(
                                  '"$reviewComment"',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.nunito(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF475569),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                        ],
                        Row(
                          children: [
                            const Icon(Icons.reply_rounded, size: 14, color: Color(0xFF531ABF)),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                isRu
                                    ? "${reviewRepliedBy.isNotEmpty ? reviewRepliedBy : 'Ресторан'} ответил(а):"
                                    : (isTr
                                        ? "${reviewRepliedBy.isNotEmpty ? reviewRepliedBy : 'Restoran'} yanıt verdi:"
                                        : "${reviewRepliedBy.isNotEmpty ? reviewRepliedBy : 'Restoran'} jogap berdi:"),
                                style: GoogleFonts.nunito(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF531ABF),
                                ),
                              ),
                            ),
                            if (reviewReplyDate.isNotEmpty)
                              Text(
                                reviewReplyDate,
                                style: GoogleFonts.nunito(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF7C3AED),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          reviewReply,
                          style: GoogleFonts.nunito(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1E0A45),
                            height: 1.35,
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
    );
  }

  Widget _buildStatusRow(OrderModel order, int itemsCount, bool isTr, bool isRu) {
    if (order.status == OrderStatus.delivered) {
      return Row(
        children: [
          const Icon(Icons.check_rounded, color: Color(0xFF16A34A), size: 18),
          const SizedBox(width: 6),
          Text(
            isRu
                ? "$itemsCount ${itemsCount == 1 ? 'товар доставлен' : 'товаров доставлено'}"
                : (isTr ? "$itemsCount Ürün Teslim Edildi" : "$itemsCount haryt gowşuryldy"),
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF16A34A),
            ),
          ),
        ],
      );
    } else if (order.status == OrderStatus.preparing) {
      return Row(
        children: [
          const Icon(Icons.soup_kitchen_rounded, color: Color(0xFFEA580C), size: 18),
          const SizedBox(width: 6),
          Text(
            isRu ? "Заказ готовится" : (isTr ? "Sipariş Hazırlanıyor" : "Sargyt taýýarlanýar"),
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: const Color(0xFFEA580C),
            ),
          ),
        ],
      );
    } else if (order.status == OrderStatus.onWay) {
      return Row(
        children: [
          const Icon(Icons.delivery_dining_rounded, color: Color(0xFF2563EB), size: 20),
          const SizedBox(width: 6),
          Text(
            isRu ? "Курьер в пути" : (isTr ? "Kurye Yolda" : "Kuryer ýolda"),
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF2563EB),
            ),
          ),
        ],
      );
    } else if (order.status == OrderStatus.pending) {
      return Row(
        children: [
          const Icon(Icons.access_time_filled_rounded, color: Color(0xFFF59E0B), size: 18),
          const SizedBox(width: 6),
          Text(
            isRu ? "Заказ принят" : (isTr ? "Sipariş Alındı" : "Sargyt kabul edildi"),
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: const Color(0xFFF59E0B),
            ),
          ),
        ],
      );
    } else {
      return Row(
        children: [
          const Icon(Icons.cancel_rounded, color: Color(0xFFDC2626), size: 18),
          const SizedBox(width: 6),
          Text(
            isRu ? "Заказ отменен" : (isTr ? "Sipariş İptal Edildi" : "Sargyt ýatyryldy"),
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: const Color(0xFFDC2626),
            ),
          ),
        ],
      );
    }
  }
}

class _RestaurantAvatar extends StatelessWidget {
  final String shopId;
  final String shopName;
  final double size;
  final List<OrderItem>? items;

  const _RestaurantAvatar({
    required this.shopId,
    required this.shopName,
    this.size = 44,
    this.items,
  });

  static final Map<String, String> _cachedShopImages = {};

  Future<String?> _resolveImageUrl() async {
    // 1. Check in-memory cache
    if (_cachedShopImages.containsKey(shopId) && _cachedShopImages[shopId]!.isNotEmpty) {
      return _cachedShopImages[shopId];
    }
    if (_cachedShopImages.containsKey(shopName) && _cachedShopImages[shopName]!.isNotEmpty) {
      return _cachedShopImages[shopName];
    }

    try {
      // 2. Direct lookup in Dukkanlar (ignore deleted stub documents)
      if (shopId.isNotEmpty) {
        final doc = await FirebaseFirestore.instance.collection('Dukkanlar').doc(shopId).get();
        if (doc.exists && doc.data() != null && doc.data()!['deleted'] != true) {
          final data = doc.data()!;
          final img = data['logoUrl'] ?? data['Resim'] ?? data['imageUrl'] ?? data['image_url'] ?? data['photoUrl'];
          if (img != null && img.toString().isNotEmpty) {
            final res = img.toString();
            _cachedShopImages[shopId] = res;
            _cachedShopImages[shopName] = res;
            return res;
          }
        }
        final qByMugut = await FirebaseFirestore.instance
            .collection('Dukkanlar')
            .where('mugut_id', isEqualTo: shopId)
            .get();
        for (final d in qByMugut.docs) {
          final data = d.data();
          if (data['deleted'] == true) continue;
          final img = data['logoUrl'] ?? data['Resim'] ?? data['imageUrl'] ?? data['image_url'] ?? data['photoUrl'];
          if (img != null && img.toString().isNotEmpty) {
            final res = img.toString();
            _cachedShopImages[shopId] = res;
            _cachedShopImages[shopName] = res;
            return res;
          }
        }
      }

      // 3. Direct lookup in Restoranlar
      if (shopId.isNotEmpty) {
        final doc = await FirebaseFirestore.instance.collection('Restoranlar').doc(shopId).get();
        if (doc.exists && doc.data() != null) {
          final data = doc.data()!;
          final img = data['logoUrl'] ?? data['Resim'] ?? data['imageUrl'] ?? data['image_url'];
          if (img != null && img.toString().isNotEmpty) {
            final res = img.toString();
            _cachedShopImages[shopId] = res;
            _cachedShopImages[shopName] = res;
            return res;
          }
        }
      }

      // 4. Query Dukkanlar by restaurantName
      if (shopName.isNotEmpty) {
        final q1 = await FirebaseFirestore.instance
            .collection('Dukkanlar')
            .where('restaurantName', isEqualTo: shopName)
            .limit(1)
            .get();
        if (q1.docs.isNotEmpty) {
          final data = q1.docs.first.data();
          final img = data['logoUrl'] ?? data['Resim'] ?? data['imageUrl'] ?? data['image_url'];
          if (img != null && img.toString().isNotEmpty) {
            final res = img.toString();
            _cachedShopImages[shopId] = res;
            _cachedShopImages[shopName] = res;
            return res;
          }
        }

        // 5. Query Dukkanlar by name
        final q2 = await FirebaseFirestore.instance
            .collection('Dukkanlar')
            .where('name', isEqualTo: shopName)
            .limit(1)
            .get();
        if (q2.docs.isNotEmpty) {
          final data = q2.docs.first.data();
          final img = data['logoUrl'] ?? data['Resim'] ?? data['imageUrl'] ?? data['image_url'];
          if (img != null && img.toString().isNotEmpty) {
            final res = img.toString();
            _cachedShopImages[shopId] = res;
            _cachedShopImages[shopName] = res;
            return res;
          }
        }
      }
    } catch (e) {
      debugPrint("Restoran resmi çekilirken hata: $e");
    }

    // 6. Ordered item image fallback
    if (items != null && items!.isNotEmpty) {
      for (final item in items!) {
        if (item.imageUrl != null && item.imageUrl!.isNotEmpty) {
          final res = item.imageUrl!;
          _cachedShopImages[shopId] = res;
          return res;
        }
      }
    }

    // 7. Gelsin / Mugt cafe brand logo fallback
    final lower = shopName.toLowerCase();
    if (lower.contains('gelsin') || lower.contains('mugt') || lower.contains('mugut')) {
      const res = 'assets/images/mugt_restoran_logo.png';
      _cachedShopImages[shopId] = res;
      _cachedShopImages[shopName] = res;
      return res;
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _resolveImageUrl(),
      builder: (context, snapshot) {
        final imgUrl = snapshot.data;
        final hasImage = imgUrl != null && imgUrl.isNotEmpty;

        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(size > 50 ? 16 : 12),
            border: Border.all(color: const Color(0xFFE5E7EB), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(size > 50 ? 15 : 11),
            child: Builder(
              builder: (context) {
                if (!hasImage) return _buildFallback();
                if (imgUrl.startsWith('http://') || imgUrl.startsWith('https://')) {
                  if (kIsWeb) {
                    return Image.network(
                      imgUrl,
                      width: size,
                      height: size,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return Container(
                          color: const Color(0xFFF3F4F6),
                          child: const Center(
                            child: SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 1.5, color: Color(0xFF432098)),
                            ),
                          ),
                        );
                      },
                      errorBuilder: (context, url, error) => _buildFallback(),
                    );
                  }
                  return CachedNetworkImage(
                    imageUrl: imgUrl,
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                    memCacheWidth: 120,
                    memCacheHeight: 120,
                    placeholder: (context, url) => Container(
                      color: const Color(0xFFF3F4F6),
                      child: const Center(
                        child: SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 1.5, color: Color(0xFF432098)),
                        ),
                      ),
                    ),
                    errorWidget: (context, url, error) => _buildFallback(),
                  );
                } else {
                  return Image.asset(
                    imgUrl,
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                    cacheWidth: kIsWeb ? null : 120,
                    cacheHeight: kIsWeb ? null : 120,
                    errorBuilder: (context, err, stack) => _buildFallback(),
                  );
                }
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildFallback() {
    return Container(
      color: const Color(0xFF3D1B87),
      alignment: Alignment.center,
      child: Text(
        shopName.isNotEmpty ? shopName[0].toUpperCase() : 'G',
        style: GoogleFonts.nunito(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.42,
        ),
      ),
    );
  }
}

