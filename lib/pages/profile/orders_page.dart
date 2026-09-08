import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:mugut_gelsin/pages/orders/order_tracking_page.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/providers/cart_provider.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/models/order_model.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';

class _AppBarLogo extends StatelessWidget {
  const _AppBarLogo();

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: GoogleFonts.nunito(
          fontWeight: FontWeight.w900,
          fontSize: 24,
          height: 1.0,
          letterSpacing: -0.5,
        ),
        children: const [
          TextSpan(text: "mugt", style: TextStyle(color: Colors.white)),
          TextSpan(text: "gelsin", style: TextStyle(color: Color(0xFFFFD500))),
        ],
      ),
    );
  }
}

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  String _selectedFilter = "all"; // "all", "30days", "active", "completed"

  Widget _buildFilterChip(String value, String labelText, String langCode) {
    final isSelected = _selectedFilter == value;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedFilter = value;
        });
      },
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFFFD500) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: isSelected ? null : Border.all(color: Colors.grey.withOpacity(0.2)),
          boxShadow: isSelected ? [BoxShadow(color: const Color(0xFFFFD500).withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))] : [],
        ),
        child: Text(
          labelText,
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
            fontSize: 14,
            color: isSelected ? const Color(0xFF130A2A) : const Color(0xFF130A2A),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final langProvider = context.watch<LanguageProvider>();
    final langCode = langProvider.selectedLang;

    return Scaffold(
      backgroundColor: const Color(0xFF2B0F6B),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2B0F6B),
        elevation: 0,
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: const _AppBarLogo(),
      ),
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: Color(0xFFF9F7FC),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        langProvider.translate('orders'),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF130A2A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        langProvider.translate('all_orders_in_one'),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFD500),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.event_note_rounded, color: Color(0xFF130A2A)),
                  ),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  _buildFilterChip('all', langProvider.translate('filter_all'), langCode),
                  _buildFilterChip('30days', langProvider.translate('filter_30days'), langCode),
                  _buildFilterChip('active', langProvider.translate('filter_active'), langCode),
                  _buildFilterChip('completed', langProvider.translate('filter_completed'), langCode),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: currentUser == null
                  ? Center(child: Text(langProvider.translate('login_required')))
                  : StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('Emirler')
                          .where('customerUid', isEqualTo: currentUser.uid)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator(color: Color(0xFF2B0F6B)));
                        }
                        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                          return Center(child: Text(langProvider.translate('no_orders_found')));
                        }

                        final docs = snapshot.data!.docs;
                        var allOrders = docs.map((doc) => OrderModel.fromFirestore(doc.data() as Map<String, dynamic>, doc.id)).toList();
                        allOrders.sort((a, b) => b.timestamp.compareTo(a.timestamp));

                        if (_selectedFilter == '30days') {
                          final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
                          allOrders = allOrders.where((order) => order.timestamp.isAfter(thirtyDaysAgo)).toList();
                        } else if (_selectedFilter == 'active') {
                          allOrders = allOrders.where((order) => 
                            order.status == OrderStatus.pending || 
                            order.status == OrderStatus.preparing || 
                            order.status == OrderStatus.onWay
                          ).toList();
                        } else if (_selectedFilter == 'completed') {
                          allOrders = allOrders.where((order) => order.status == OrderStatus.delivered).toList();
                        }

                        if (allOrders.isEmpty) {
                          return Center(child: Text(langProvider.translate('no_orders_found')));
                        }

                        return ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                          itemCount: allOrders.length,
                          itemBuilder: (context, index) {
                            return _NewOrderCardWidget(order: allOrders[index], langProvider: langProvider);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NewOrderCardWidget extends StatelessWidget {
  final OrderModel order;
  final LanguageProvider langProvider;

  const _NewOrderCardWidget({required this.order, required this.langProvider});

  @override
  Widget build(BuildContext context) {
    Color statusBgColor;
    Color statusTextColor;
    String statusText;
    IconData statusIcon;

    switch (order.status) {
      case OrderStatus.pending:
        statusBgColor = const Color(0xFFEDE7F6);
        statusTextColor = const Color(0xFF2B0F6B);
        statusText = langProvider.translate('order_received');
        statusIcon = Icons.hourglass_top_rounded;
        break;
      case OrderStatus.preparing:
        statusBgColor = const Color(0xFFFEF3C7);
        statusTextColor = const Color(0xFF92400E);
        statusText = langProvider.translate('preparing');
        statusIcon = Icons.soup_kitchen_rounded;
        break;
      case OrderStatus.onWay:
        statusBgColor = const Color(0xFFFFFBEB);
        statusTextColor = const Color(0xFFB45309);
        statusText = langProvider.translate('on_way');
        statusIcon = Icons.delivery_dining_rounded;
        break;
      case OrderStatus.delivered:
        statusBgColor = const Color(0xFFDCFCE7);
        statusTextColor = const Color(0xFF15803D);
        statusText = langProvider.translate('delivered');
        statusIcon = Icons.check_circle_rounded;
        break;
      case OrderStatus.cancelled:
        statusBgColor = const Color(0xFFFEE2E2);
        statusTextColor = const Color(0xFFB91C1C);
        statusText = langProvider.translate('cancelled');
        statusIcon = Icons.cancel_rounded;
        break;
    }

    String itemsSummary;
    if (order.items.isNotEmpty) {
      itemsSummary = order.items.map((e) => "${e.quantity}x ${e.name}").join(', ');
    } else {
      itemsSummary = langProvider.translate('order_items_summary');
    }

    final priceStr = "${order.totalPrice.toStringAsFixed(order.totalPrice % 1 == 0 ? 0 : 2)} TMT";

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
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
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Restaurant info + Status Badge
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2B0F6B),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF2B0F6B).withValues(alpha: 0.2),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          order.shopName.isNotEmpty ? order.shopName[0].toUpperCase() : 'M',
                          style: GoogleFonts.nunito(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            order.shopName.isNotEmpty ? order.shopName : "Mugut Gelsin",
                            style: GoogleFonts.inter(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF130A2A),
                              letterSpacing: -0.3,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(Icons.access_time_rounded, size: 12, color: Colors.grey.shade400),
                              const SizedBox(width: 4),
                              Text(
                                DateFormat('dd MMM yyyy, HH:mm').format(order.timestamp),
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  color: Colors.grey.shade500,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: statusBgColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(statusIcon, size: 14, color: statusTextColor),
                          const SizedBox(width: 4),
                          Text(
                            statusText,
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: statusTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Middle Box: Items summary + Total Price
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9F7FC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade100),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          itemsSummary,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: const Color(0xFF4B435C),
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        priceStr,
                        style: GoogleFonts.inter(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF2B0F6B),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Bottom Action Button: "Giňişleýin gör"
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2B0F6B).withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        langProvider.translate('order_details_btn'),
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF2B0F6B),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 13,
                        color: Color(0xFF2B0F6B),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
