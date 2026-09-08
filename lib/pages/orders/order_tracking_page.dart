import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/models/order_model.dart';
import 'package:mugut_gelsin/providers/order_tracking_provider.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/pages/orders/widgets/premium_review_dialog.dart';
import 'package:mugut_gelsin/pages/profile/live_support_page.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:intl/intl.dart';

class OrderTrackingPage extends StatefulWidget {
  final String orderId;

  const OrderTrackingPage({super.key, required this.orderId});

  @override
  State<OrderTrackingPage> createState() => _OrderTrackingPageState();
}

class _OrderTrackingPageState extends State<OrderTrackingPage> {
  bool _dialogShown = false;

  void _showReviewDialogIfNeeded(OrderModel order) {
    if (order.status == OrderStatus.delivered && !order.isRated && !_dialogShown) {
      _dialogShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => PremiumReviewDialog(order: order),
        );
        if (mounted) {
          Navigator.of(context).pop();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = context.watch<LanguageProvider>();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Color(0xFF2B0F6B),
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFF2B0F6B),
        body: StreamBuilder<OrderModel?>(
          stream: context.read<OrderTrackingProvider>().trackOrder(widget.orderId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: Color(0xFFFFD500)));
            }
            if (!snapshot.hasData || snapshot.data == null) {
              return Center(child: Text(langProvider.get('error'), style: const TextStyle(color: Colors.white)));
            }
            final order = snapshot.data!;
            
            if (order.status == OrderStatus.delivered && !order.isRated) {
              _showReviewDialogIfNeeded(order);
            }

            final topPadding = MediaQuery.of(context).padding.top > 0 ? MediaQuery.of(context).padding.top : 12.0;

            return Column(
              children: [
                // Top Purple Brand Bar (covers status bar seamlessly and displays back button, logo, and support)
                Container(
                  color: const Color(0xFF2B0F6B),
                  padding: EdgeInsets.only(
                    top: topPadding + 4,
                    bottom: 12,
                    left: 16,
                    right: 16,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      InkWell(
                        onTap: () => Navigator.pop(context),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
                        ),
                      ),
                      RichText(
                        text: TextSpan(
                          style: GoogleFonts.nunito(
                            fontWeight: FontWeight.w900,
                            fontSize: 22,
                            height: 1.0,
                            letterSpacing: -0.5,
                          ),
                          children: const [
                            TextSpan(text: "mugt", style: TextStyle(color: Colors.white)),
                            TextSpan(text: "gelsin", style: TextStyle(color: Color(0xFFFFD500))),
                          ],
                        ),
                      ),
                      InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const LiveSupportPage()),
                          );
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.headset_mic_rounded, color: Colors.white, size: 16),
                              const SizedBox(width: 6),
                              Text(
                                langProvider.selectedLang == 'RU'
                                    ? "Поддержка"
                                    : (langProvider.selectedLang == 'TM' ? "Goldaw" : "Destek"),
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Main body content (Map + Card)
                Expanded(
                  child: Stack(
                    children: [
                      // 1. 3D Map Banner
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: 250,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: Image.asset(
                                'assets/images/delivery_map_banner.png',
                                fit: BoxFit.cover,
                              ),
                            ),
                            // Gradient overlay at bottom
                            Positioned(
                              bottom: 0,
                              left: 0,
                              right: 0,
                              height: 80,
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.transparent,
                                      const Color(0xFFF8F9FB).withOpacity(0.5),
                                      const Color(0xFFF8F9FB),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            // Status Chip Overlay
                            Positioned(
                              bottom: 16,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF5D3EBC),
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF5D3EBC).withOpacity(0.35),
                                        blurRadius: 10,
                                        offset: const Offset(0, 5),
                                      )
                                    ],
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _getStatusTitle(order.status, langProvider),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 18,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _getStatusSubtitle(order.status, langProvider, order.courierName),
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // 2. White Card (Order details & Timeline)
                      Positioned(
                        top: 230,
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(30),
                              topRight: Radius.circular(30),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black12,
                                blurRadius: 10,
                                offset: Offset(0, -3),
                              ),
                            ],
                          ),
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Header
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF5D3EBC).withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: const Icon(Icons.shopping_bag_outlined, color: Color(0xFF5D3EBC)),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            "${langProvider.selectedLang == 'RU' ? 'Заказ № #' : (langProvider.selectedLang == 'TM' ? 'Sargyt № #' : 'Sipariş No #')}${order.id.length >= 5 ? order.id.substring(0, 5).toUpperCase() : order.id.toUpperCase()}",
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            DateFormat('dd/MM/yyyy • HH:mm').format(order.timestamp),
                                            style: const TextStyle(
                                              color: Colors.black54,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFDF73), // Yellow button
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        children: [
                                          Text(
                                            langProvider.selectedLang == 'RU' ? 'Детали' : (langProvider.selectedLang == 'TM' ? 'Jikme-jiklikler' : 'Detaylar'),
                                            style: const TextStyle(fontWeight: FontWeight.bold),
                                          ),
                                          const Icon(Icons.chevron_right, size: 18),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                
                                const SizedBox(height: 32),
                                
                                // Horizontal Timeline
                                _buildHorizontalTimeline(order, langProvider),

                                const SizedBox(height: 40),

                                // Courier Card
                                if (order.status.index >= OrderStatus.onWay.index && order.courierName != null)
                                  _buildCourierCard(order, langProvider),
                                  
                                const SizedBox(height: 100),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHorizontalTimeline(OrderModel order, LanguageProvider langProvider) {
    final isRu = langProvider.selectedLang == 'RU';
    final isTm = langProvider.selectedLang == 'TM';

    final textReceived = isRu ? "Заказ принят" : (isTm ? "Sargyt alyndy" : "Sipariş Alındı");
    final textPreparing = isRu ? "Готовится" : (isTm ? "Taýynlanýar" : "Hazırlanıyor");
    final textOnWay = isRu ? "В пути" : (isTm ? "Ýolda" : "Yolda");
    final textDelivered = isRu ? "Доставлен" : (isTm ? "Gowşuryldy" : "Teslim Edildi");

    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        final double stepWidth = (width - 48) / 3; // 4 nodes -> 3 lines

        return Column(
          children: [
            SizedBox(
              height: 50,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Connecting lines
                  Positioned(
                    left: 24,
                    right: 24,
                    child: Row(
                      children: [
                        _buildTimelineLine(stepWidth, order.status.index >= OrderStatus.preparing.index),
                        _buildTimelineLine(stepWidth, order.status.index >= OrderStatus.onWay.index),
                        _buildTimelineLine(stepWidth, order.status.index >= OrderStatus.delivered.index),
                      ],
                    ),
                  ),
                  // Nodes
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildTimelineNode(true, true, Icons.check),
                      _buildTimelineNode(order.status.index >= OrderStatus.preparing.index, order.status.index >= OrderStatus.preparing.index, Icons.check),
                      _buildTimelineNode(order.status.index >= OrderStatus.onWay.index, false, Icons.pedal_bike),
                      _buildTimelineNode(order.status.index >= OrderStatus.delivered.index, false, Icons.home_outlined),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Text labels
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTimelineText(textReceived, "09:30", true, 64),
                _buildTimelineText(textPreparing, "09:35", order.status.index >= OrderStatus.preparing.index, 68),
                _buildTimelineText(textOnWay, "09:45", order.status.index >= OrderStatus.onWay.index, 60),
                _buildTimelineText(textDelivered, "--:--", order.status.index >= OrderStatus.delivered.index, 68),
              ],
            )
          ],
        );
      },
    );
  }

  Widget _buildTimelineLine(double width, bool isCompleted) {
    return Container(
      width: width,
      height: 3,
      color: isCompleted ? const Color(0xFFFFDF73) : Colors.grey.shade300,
    );
  }

  Widget _buildTimelineNode(bool isActive, bool isCheck, IconData icon) {
    if (isActive && isCheck) {
      return Container(
        width: 48,
        height: 48,
        decoration: const BoxDecoration(
          color: Color(0xFFFFDF73),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check, color: Colors.black, size: 24),
      );
    } else if (isActive && !isCheck) {
      return Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primary, width: 2),
        ),
        child: Container(
          margin: const EdgeInsets.all(4),
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      );
    } else {
      return Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.grey.shade300, width: 2),
        ),
        child: Icon(icon, color: Colors.grey.shade400, size: 20),
      );
    }
  }

  Widget _buildTimelineText(String title, String time, bool isActive, double width) {
    return SizedBox(
      width: width,
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              color: isActive ? Colors.black87 : Colors.grey.shade500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            time,
            style: TextStyle(
              fontSize: 11,
              color: isActive ? Colors.black54 : Colors.grey.shade400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCourierCard(OrderModel order, LanguageProvider langProvider) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FB),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 50,
            height: 50,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(25),
              child: Image.asset('assets/images/courier_avatar.png', fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: 16),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  langProvider.translate('courier'),
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
                const SizedBox(height: 2),
                Text(
                  order.courierName ?? langProvider.translate('courier'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.star, color: Colors.amber, size: 16),
                    const SizedBox(width: 4),
                    const Text(
                      "4.9",
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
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

  String _getStatusTitle(OrderStatus status, LanguageProvider langProvider) {
    final isRu = langProvider.selectedLang == 'RU';
    final isTm = langProvider.selectedLang == 'TM';

    switch (status) {
      case OrderStatus.pending:
        return isRu ? "Заказ принят" : (isTm ? "Sargyt alyndy" : "Sipariş Alındı");
      case OrderStatus.preparing:
        return isRu ? "Готовится" : (isTm ? "Taýynlanýar" : "Hazırlanıyor");
      case OrderStatus.onWay:
        return isRu ? "В пути" : (isTm ? "Ýolda" : "Yolda");
      case OrderStatus.delivered:
        return isRu ? "Доставлен" : (isTm ? "Gowşuryldy" : "Teslim Edildi");
      case OrderStatus.cancelled:
        return isRu ? "Отменен" : (isTm ? "Ýatyryldy" : "İptal Edildi");
    }
  }

  String _getStatusSubtitle(OrderStatus status, LanguageProvider langProvider, String? courier) {
    final isRu = langProvider.selectedLang == 'RU';
    final isTm = langProvider.selectedLang == 'TM';

    switch (status) {
      case OrderStatus.pending:
        return isRu ? "Ресторан подтвердил заказ." : (isTm ? "Restoran sargydy tassyklady." : "Restoran siparişi onayladı.");
      case OrderStatus.preparing:
        return isRu ? "Ваш заказ готовится." : (isTm ? "Sargydyňyz taýynlanýar." : "Siparişiniz hazırlanıyor.");
      case OrderStatus.onWay:
        if (courier != null && courier.isNotEmpty) {
          return isRu ? "Курьер $courier в пути к вам." : (isTm ? "Kuryer $courier ýolda gelýär." : "Kurye $courier yolda.");
        }
        return isRu ? "Ваш заказ в пути к вам." : (isTm ? "Sargydyňyz salgyňyza tarap ýolda." : "Siparişiniz adresinize doğru yolda.");
      case OrderStatus.delivered:
        return isRu ? "Ваш заказ доставлен. Приятного аппетита!" : (isTm ? "Sargydyňyz gowşuryldy. Işdäňiz açyk bolsun!" : "Siparişiniz teslim edildi. Afiyet olsun!");
      case OrderStatus.cancelled:
        return isRu ? "Этот заказ отменен." : (isTm ? "Bu sargyt ýatyryldy." : "Bu sipariş iptal edilmiştir.");
    }
  }
}
