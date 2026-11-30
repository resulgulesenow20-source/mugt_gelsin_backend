import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:mugut_gelsin/pages/orders/order_tracking_page.dart';
import 'package:mugut_gelsin/pages/orders/widgets/premium_review_dialog.dart';
import 'package:mugut_gelsin/models/order_model.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/pages/home/widgets/guest_welcome_overlay.dart';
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
    final langProvider = context.watch<LanguageProvider>();
    final isTr = langProvider.selectedLang == 'TR';
    final isRu = langProvider.selectedLang == 'RU';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Color(0xFF531ABF),
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarDividerColor: Colors.white,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFF531ABF),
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
                        // Ortalanmış Sarı gelsin Logosu
                        Center(
                          child: Text(
                            "gelsin",
                            style: GoogleFonts.nunito(
                              color: const Color(0xFFFFD500),
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                              height: 1.0,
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
            // Page Header: Title + Subtitle + Filter Icon
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isTr ? "Siparişlerim" : (isRu ? "Мои заказы" : "Sargytlarym"),
                          style: GoogleFonts.nunito(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF111827),
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isTr
                              ? "Tüm siparişlerini tek yerde takip et"
                              : (isRu ? "Отслеживайте все заказы в одном месте" : "Ähli sargytlaryňyzy bir ýerde yzarlaň"),
                          style: GoogleFonts.nunito(
                            fontSize: 13.5,
                            color: const Color(0xFF6B7280),
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Filter Button
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.tune_rounded,
                      color: Color(0xFF1F2937),
                      size: 22,
                    ),
                  ),
                ],
              ),
            ),

            // Segmented Filter Bar: Tümü | Aktif | Geçmiş
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _buildSegmentedFilter(isTr, isRu),
            ),
            const SizedBox(height: 14),

            // Order List Area
            Expanded(
              child: currentUser == null
                  ? _buildGuestView(context, isTr, isRu)
                  : StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('Emirler')
                          .where('customerUid', isEqualTo: currentUser.uid)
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
                              ...todayOrders.map((order) => _OrderCard(order: order, isTr: isTr, isRu: isRu)),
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
                              ...olderOrders.map((order) => _OrderCard(order: order, isTr: isTr, isRu: isRu)),
                            ],

                            const SizedBox(height: 100), // Bottom padding for navigation bar
                          ],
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

class _OrderCard extends StatelessWidget {
  final OrderModel order;
  final bool isTr;
  final bool isRu;

  const _OrderCard({required this.order, required this.isTr, required this.isRu});

  @override
  Widget build(BuildContext context) {
    final itemsSummary = order.items.isNotEmpty
        ? order.items.map((e) => "${e.quantity}x ${e.name}").join(', ')
        : (isTr ? "Sipariş detayları" : (isRu ? "Детали заказа" : "Sargyt maglumaty"));

    final priceStr = "${order.totalPrice.toStringAsFixed(order.totalPrice % 1 == 0 ? 0 : 2)} TMT";

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => OrderTrackingPage(orderId: order.id)),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF1F5F9), width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.025),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Avatar + Restaurant & Date + Status Badge + Chevron
            Row(
              children: [
                // Restaurant Logo / Picture
                _RestaurantAvatar(
                  shopId: order.shopId,
                  shopName: order.shopName,
                  size: 44,
                  items: order.items,
                ),
                const SizedBox(width: 12),
                // Restaurant Name & Date
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.shopName.isNotEmpty ? order.shopName : "Gelsin",
                        style: GoogleFonts.nunito(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF111827),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(Icons.access_time_rounded, size: 12, color: Color(0xFF9CA3AF)),
                          const SizedBox(width: 4),
                          Text(
                            DateFormat('dd MMM yyyy, HH:mm').format(order.timestamp),
                            style: GoogleFonts.nunito(
                              fontSize: 11.5,
                              color: const Color(0xFF6B7280),
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Status Badge
                _buildStatusBadge(),
                const SizedBox(width: 6),
                const Icon(Icons.chevron_right_rounded, color: Color(0xFF9CA3AF), size: 20),
              ],
            ),

            const SizedBox(height: 12),
            const Divider(height: 1, thickness: 0.8, color: Color(0xFFF3F4F6)),
            const SizedBox(height: 10),

            // Bottom Row: Items Summary + Total Price
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    itemsSummary,
                    style: GoogleFonts.nunito(
                      fontSize: 12.5,
                      color: const Color(0xFF4B5563),
                      fontWeight: FontWeight.w400,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  priceStr,
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF3D1B87),
                  ),
                ),
              ],
            ),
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
                        "${isRu ? 'Причина:' : (isTr ? 'İptal Nedeni:' : 'Sebäp:')} ${order.cancelReason!}",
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
            if ((order.earnedReward ?? 0) > 0 || order.totalPrice >= 100.0) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.stars_rounded, color: Color(0xFFD97706), size: 14),
                        const SizedBox(width: 4),
                        Text(
                          isRu
                              ? "+2 TMT Бонус"
                              : (isTr ? "+2 TMT Hediye" : "+2 TMT Sowgat"),
                          style: GoogleFonts.nunito(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF92400E),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
            if (order.status == OrderStatus.delivered) ...[
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (context) => PremiumReviewDialog(order: order),
                        );
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F3FF),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFDDD6FE)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              order.isRated ? Icons.check_circle_rounded : Icons.rate_review_rounded,
                              size: 15,
                              color: const Color(0xFF5D3EBC),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              order.isRated
                                  ? (isRu ? "Отзыв отправлен" : (isTr ? "Değerlendirildi" : "Bahalandyryldy"))
                                  : (isRu ? "Написать отзыв" : (isTr ? "Yorum Yaz" : "Teswir ýaz")),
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
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge() {
    Color bg;
    Color textColor;
    String label;

    switch (order.status) {
      case OrderStatus.pending:
        bg = const Color(0xFFFEF3C7);
        textColor = const Color(0xFFD97706);
        label = isTr ? "Alındı" : (isRu ? "Принят" : "Kabul edildi");
        break;
      case OrderStatus.preparing:
        bg = const Color(0xFFFFF7ED);
        textColor = const Color(0xFFEA580C);
        label = isTr ? "Hazırlanıyor" : (isRu ? "Готовится" : "Taýýarlanýar");
        break;
      case OrderStatus.onWay:
        bg = const Color(0xFFF0FDF4);
        textColor = const Color(0xFF16A34A);
        label = isTr ? "Hazır" : (isRu ? "В пути" : "Ýolda");
        break;
      case OrderStatus.delivered:
        bg = const Color(0xFFF5F3FF);
        textColor = const Color(0xFF7C3AED);
        label = isTr ? "Tamamlandı" : (isRu ? "Доставлен" : "Tamamlandy");
        break;
      case OrderStatus.cancelled:
        bg = const Color(0xFFFEF2F2);
        textColor = const Color(0xFFDC2626);
        label = isTr ? "İptal Edildi" : (isRu ? "Отменен" : "Ýatyryldy");
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: GoogleFonts.nunito(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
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
      // 2. Direct lookup in Dukkanlar
      if (shopId.isNotEmpty) {
        final doc = await FirebaseFirestore.instance.collection('Dukkanlar').doc(shopId).get();
        if (doc.exists && doc.data() != null) {
          final data = doc.data()!;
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

