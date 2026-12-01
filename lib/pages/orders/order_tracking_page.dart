import 'package:mugut_gelsin/utils/cancel_reason_translator.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:mugut_gelsin/models/order_model.dart';
import 'package:mugut_gelsin/providers/order_tracking_provider.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/pages/orders/widgets/premium_review_dialog.dart';
import 'package:mugut_gelsin/pages/profile/live_support_page.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/services/analytics_service.dart';
import 'package:mugut_gelsin/providers/address_provider.dart';
import 'package:mugut_gelsin/pages/profile/location_picker_page.dart';
import 'package:intl/intl.dart';

class OrderTrackingPage extends StatefulWidget {
  final String orderId;
  final double? earnedReward;

  const OrderTrackingPage({super.key, required this.orderId, this.earnedReward});

  @override
  State<OrderTrackingPage> createState() => _OrderTrackingPageState();
}

class _OrderTrackingPageState extends State<OrderTrackingPage> {
  bool _dialogShown = false;
  final ScrollController _scrollController = ScrollController();
  final MapController _mapController = MapController();
  LatLng? _lastMapPosition;
  String? _shopDeliveryTime;
  String? _checkedShopId;

  void _fetchShopDeliveryTimeIfNeeded(String shopId) {
    if (shopId.isEmpty || _checkedShopId == shopId) return;
    _checkedShopId = shopId;

    FirebaseFirestore.instance
        .collection('Dukkanlar')
        .doc(shopId)
        .get()
        .then((doc) {
      if (doc.exists && mounted) {
        final data = doc.data();
        final dt = data?['deliveryTime']?.toString() ?? data?['delivery_time']?.toString();
        if (dt != null && dt.trim().isNotEmpty) {
          setState(() {
            _shopDeliveryTime = dt.trim();
          });
          return;
        }
      }
      FirebaseFirestore.instance
          .collection('Restoranlar')
          .doc(shopId)
          .get()
          .then((rDoc) {
        if (rDoc.exists && mounted) {
          final rData = rDoc.data();
          final rDt = rData?['deliveryTime']?.toString() ??
              rData?['delivery_time']?.toString() ??
              (rData?['preparation_time'] != null ? "${rData!['preparation_time']} dk" : null);
          if (rDt != null && rDt.trim().isNotEmpty) {
            setState(() {
              _shopDeliveryTime = rDt.trim();
            });
          }
        }
      }).catchError((_) {});
    }).catchError((_) {});
  }

  (int, int) _parseDeliveryRange(String raw) {
    final numbers = RegExp(r'\d+')
        .allMatches(raw)
        .map((m) => int.tryParse(m.group(0)!))
        .whereType<int>()
        .toList();
    if (numbers.length >= 2) {
      final a = numbers[0];
      final b = numbers[1];
      final minVal = a <= b ? a : b;
      final maxVal = a <= b ? b : a;
      return (minVal, maxVal);
    } else if (numbers.length == 1) {
      final a = numbers[0];
      return ((a - 5).clamp(5, 120), a + 5);
    }
    return (25, 35);
  }

  @override
  void initState() {
    super.initState();
    AnalyticsService.trackScreen("Sipariş Takibi", detail: "Sipariş #${widget.orderId} canlı takip ediliyor");
  }

  @override
  void dispose() {
    _mapController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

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
    final addressProvider = context.watch<AddressProvider>();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F7FA),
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

            return Column(
              children: [
                // Top Purple Status Bar (pilin ve saatin olduğu yerdeki morluk aynen durur)
                Container(
                  height: MediaQuery.of(context).padding.top,
                  color: const Color(0xFF531ABF),
                ),

                // Main body content (Map + Floating Buttons + Card)
                Expanded(
                  child: Stack(
                    children: [
                      // 1. Live Customer Location Map Banner
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: 250,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: _buildCustomerLocationMap(order, addressProvider),
                            ),
                            // Gradient overlay at bottom
                            Positioned(
                              bottom: 0,
                              left: 0,
                              right: 0,
                              height: 60,
                              child: IgnorePointer(
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.transparent,
                                        const Color(0xFFF8F9FB).withValues(alpha: 0.35),
                                        const Color(0xFFF8F9FB),
                                      ],
                                    ),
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
                                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: order.status == OrderStatus.cancelled ? const Color(0xFFDC2626) : const Color(0xFF5D3EBC),
                                    borderRadius: BorderRadius.circular(18),
                                    boxShadow: [
                                      BoxShadow(
                                        color: (order.status == OrderStatus.cancelled ? const Color(0xFFDC2626) : const Color(0xFF5D3EBC)).withValues(alpha: 0.35),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      )
                                    ],
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _getStatusTitle(order.status, langProvider),
                                        style: GoogleFonts.nunito(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 16,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        (order.status == OrderStatus.cancelled && order.cancelReason != null && order.cancelReason!.trim().isNotEmpty)
                                            ? CancelReasonTranslator.translate(order.cancelReason!, langProvider.selectedLang)
                                            : _getStatusSubtitle(order.status, langProvider, order.courierName),
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.nunito(
                                          color: Colors.white.withValues(alpha: 0.9),
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500,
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

                      // Floating Back Button (Top Left over Map)
                      Positioned(
                        top: 12,
                        left: 14,
                        child: InkWell(
                          onTap: () => Navigator.pop(context),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.14),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1E0A45), size: 18),
                          ),
                        ),
                      ),

                      // Floating Support Button (Top Right over Map)
                      Positioned(
                        top: 12,
                        right: 14,
                        child: InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const LiveSupportPage()),
                            );
                          },
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.14),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Icon(Icons.headset_mic_rounded, color: Color(0xFF5D3EBC), size: 20),
                          ),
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
                            color: Color(0xFFF6F7FA),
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
                            controller: _scrollController,
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 20, 16, 120),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // 1. Sipariş Başlığı, Kalan Süre ve Zaman Çizelgesi Kartı (Beyaz Kare)
                                _buildOrderTrackingHeroCard(order, langProvider),

                                if ((order.earnedReward ?? widget.earnedReward ?? 0) > 0 || order.totalPrice >= 100.0) ...[
                                  const SizedBox(height: 14),
                                  _buildCashbackCelebrationBanner(langProvider),
                                ],

                                const SizedBox(height: 14),

                                // 2. Operator Kartı (Beyaz Kare)
                                _buildOperatorCard(order, langProvider),

                                const SizedBox(height: 14),

                                // Courier Card (if on way and courier assigned)
                                if (order.status.index >= OrderStatus.onWay.index && order.courierName != null) ...[
                                  _buildCourierCard(order, langProvider),
                                  const SizedBox(height: 14),
                                ],

                                // 3. Teslimat Adresi Kartı (Beyaz Kare)
                                _buildDeliveryAddressCard(order, langProvider, addressProvider),

                                const SizedBox(height: 14),

                                // 4. Restoran & Sipariş Edilen Yemekler Kartı (Beyaz Kare)
                                _buildOrderItemsCard(order, langProvider),

                                const SizedBox(height: 14),

                                // 5. Ödeme & Hesap Özeti Kartı (Beyaz Kare)
                                _buildPaymentSummaryCard(order, langProvider),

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

  Widget _buildOperatorCard(OrderModel order, LanguageProvider langProvider) {
    final isRu = langProvider.selectedLang == 'RU';
    final isTm = langProvider.selectedLang == 'TM';

    final title = isRu ? "Оператор" : (isTm ? "Operator" : "Operatör");
    final subtitle = isRu
        ? "Онлайн поддержка по заказу"
        : (isTm ? "Sargyt boýunça onlaýn kömek" : "Sipariş hakkında canlı destek");

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const LiveSupportPage()),
        );
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE5E7EB), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF5D3EBC).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.headset_mic_rounded, color: Color(0xFF5D3EBC), size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                      color: const Color(0xFF1E0A45),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      color: const Color(0xFF6B7280),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFF5D3EBC).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.chevron_right_rounded, color: Color(0xFF5D3EBC), size: 18),
            ),
          ],
        ),
      ),
    );
  }

  LatLng _getDefaultCityCoords(String city) {
    final c = city.toLowerCase();
    if (c.contains('aşgabat') || c.contains('asgabat')) {
      return const LatLng(37.96, 58.32);
    } else if (c.contains('türkmenbaşy') || c.contains('turkmenbasy') || c.contains('awaza')) {
      return const LatLng(40.02, 52.96);
    } else if (c.contains('mary')) {
      return const LatLng(37.60, 61.83);
    } else if (c.contains('türkmenabat') || c.contains('turkmenabat')) {
      return const LatLng(39.07, 63.58);
    } else if (c.contains('daşoguz') || c.contains('dasoguz')) {
      return const LatLng(41.83, 59.96);
    } else if (c.contains('änew') || c.contains('anew')) {
      return const LatLng(37.89, 58.53);
    }
    return const LatLng(39.51, 54.36); // Default: Balkanabat
  }

  LatLng _resolveOrderCoordinates(OrderModel order, AddressProvider addressProvider) {
    // 1. Order coordinates if valid (> 0)
    if (order.latitude != null && order.latitude != 0.0 &&
        order.longitude != null && order.longitude != 0.0) {
      return LatLng(order.latitude!, order.longitude!);
    }

    // 2. Check user's saved addresses for matching address
    for (final addr in addressProvider.addresses) {
      if (addr.latitude != null && addr.latitude != 0.0 &&
          addr.longitude != null && addr.longitude != 0.0) {
        if (order.deliveryAddress.isNotEmpty &&
            (addr.fullAddress.toLowerCase().contains(order.deliveryAddress.toLowerCase()) ||
             order.deliveryAddress.toLowerCase().contains(addr.fullAddress.toLowerCase()))) {
          return LatLng(addr.latitude!, addr.longitude!);
        }
        if (order.street != null && order.street!.isNotEmpty &&
            addr.street.isNotEmpty &&
            addr.street.toLowerCase() == order.street!.toLowerCase()) {
          return LatLng(addr.latitude!, addr.longitude!);
        }
      }
    }

    // 3. Fallback to default address if it has valid coordinates
    final defaultAddr = addressProvider.defaultAddress;
    if (defaultAddr != null && defaultAddr.latitude != null && defaultAddr.latitude != 0.0 &&
        defaultAddr.longitude != null && defaultAddr.longitude != 0.0) {
      return LatLng(defaultAddr.latitude!, defaultAddr.longitude!);
    }

    // 4. Fallback to city detection
    final combined = "${order.city ?? ''} ${order.district ?? ''} ${order.deliveryAddress}".toLowerCase();
    return _getDefaultCityCoords(combined);
  }

  Widget _buildCustomerLocationMap(OrderModel order, AddressProvider addressProvider) {
    final position = _resolveOrderCoordinates(order, addressProvider);

    // If map position changed or initial position, smoothly move camera
    if (_lastMapPosition == null ||
        (_lastMapPosition!.latitude - position.latitude).abs() > 0.0001 ||
        (_lastMapPosition!.longitude - position.longitude).abs() > 0.0001) {
      _lastMapPosition = position;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          try {
            _mapController.move(position, 16.0);
          } catch (_) {}
        }
      });
    }

    return Stack(
      children: [
        Positioned.fill(
          child: FlutterMap(
            key: ValueKey('map_${order.id}_${position.latitude.toStringAsFixed(4)}_${position.longitude.toStringAsFixed(4)}'),
            mapController: _mapController,
            options: MapOptions(
              initialCenter: position,
              initialZoom: 16.0,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://a.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.mugut.gelsin.app',
                tileDisplay: const TileDisplay.fadeIn(),
                maxZoom: 19,
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: position,
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Soft halo around house pin
                        Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF531ABF).withValues(alpha: 0.22),
                          ),
                        ),
                        // Circular card with house icon
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.18),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: const BoxDecoration(
                                color: Color(0xFF531ABF),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.home_rounded,
                                color: Color(0xFFFFD500),
                                size: 20,
                              ),
                            ),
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
        // Re-center button on top right of map (stacked cleanly below support button)
        Positioned(
          top: 56,
          right: 14,
          child: InkWell(
            onTap: () {
              _mapController.move(position, 16.0);
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(7.5),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.my_location_rounded,
                color: Color(0xFF531ABF),
                size: 18,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOrderTrackingHeroCard(OrderModel order, LanguageProvider langProvider) {
    final isRu = langProvider.selectedLang == 'RU';
    final isTm = langProvider.selectedLang == 'TM';

    _fetchShopDeliveryTimeIfNeeded(order.shopId);

    final rawDeliveryTime = (order.deliveryTime != null &&
            order.deliveryTime!.trim().isNotEmpty &&
            order.deliveryTime != '30-45 dk')
        ? order.deliveryTime!.trim()
        : (_shopDeliveryTime ??
            (order.deliveryTime?.trim().isNotEmpty == true
                ? order.deliveryTime!.trim()
                : '25-35 min'));

    final (minMinutes, maxMinutes) = _parseDeliveryRange(rawDeliveryTime);
    final minuteSuffix = isRu ? "мин" : (isTm ? "min" : "dk");

    // 1. ETA Information & Theme Colors
    String etaTitle;
    String etaValue;
    String etaWindow;
    IconData etaIcon;
    Color etaBgColor;
    Color etaIconColor;

    String badgeText;
    Color badgeBgColor;
    Color badgeTextColor;
    Color badgeDotColor;

    IconData statusBoxIcon;
    Color statusBoxBg;
    Color statusBoxBorder;
    Color statusBoxTextColor;
    Color statusBoxIconColor;

    switch (order.status) {
      case OrderStatus.pending:
        etaTitle = isRu ? "Ожидаемое время доставки" : (isTm ? "Garaşylýan gowşuryş wagty" : "Tahmini Teslimat Süresi");
        etaValue = "$minMinutes - $maxMinutes $minuteSuffix";
        etaWindow = "${DateFormat('HH:mm').format(order.timestamp.add(Duration(minutes: minMinutes)))} - ${DateFormat('HH:mm').format(order.timestamp.add(Duration(minutes: maxMinutes)))}";
        etaIcon = Icons.timer_outlined;
        etaBgColor = const Color(0xFFFFFBEB);
        etaIconColor = const Color(0xFFD97706);

        badgeText = isRu ? "Принят" : (isTm ? "Alyndy" : "Alındı");
        badgeBgColor = const Color(0xFFFEF3C7);
        badgeTextColor = const Color(0xFF92400E);
        badgeDotColor = const Color(0xFFF59E0B);

        statusBoxIcon = Icons.receipt_long_rounded;
        statusBoxBg = const Color(0xFFFFFBEB);
        statusBoxBorder = const Color(0xFFFDE68A);
        statusBoxTextColor = const Color(0xFF92400E);
        statusBoxIconColor = const Color(0xFFD97706);
        break;

      case OrderStatus.preparing:
        etaTitle = isRu ? "Ожидаемое время доставки" : (isTm ? "Garaşylýan gowşuryş wagty" : "Tahmini Teslimat Süresi");
        final elapsed = DateTime.now().difference(order.timestamp).inMinutes;
        final prepMinRemaining = (minMinutes - elapsed).clamp((minMinutes * 0.4).round().clamp(5, 15), minMinutes);
        final prepMaxRemaining = (maxMinutes - elapsed).clamp((maxMinutes * 0.5).round().clamp(10, 25), maxMinutes);
        etaValue = "$prepMinRemaining - $prepMaxRemaining $minuteSuffix";
        etaWindow = "${DateFormat('HH:mm').format(order.timestamp.add(Duration(minutes: minMinutes)))} - ${DateFormat('HH:mm').format(order.timestamp.add(Duration(minutes: maxMinutes)))}";
        etaIcon = Icons.soup_kitchen_rounded;
        etaBgColor = const Color(0xFFFFF7ED);
        etaIconColor = const Color(0xFFEA580C);

        badgeText = isRu ? "Готовится" : (isTm ? "Taýynlanýar" : "Hazırlanıyor");
        badgeBgColor = const Color(0xFFFFEDD5);
        badgeTextColor = const Color(0xFF9A3412);
        badgeDotColor = const Color(0xFFF97316);

        statusBoxIcon = Icons.restaurant_rounded;
        statusBoxBg = const Color(0xFFFFF7ED);
        statusBoxBorder = const Color(0xFFFED7AA);
        statusBoxTextColor = const Color(0xFF9A3412);
        statusBoxIconColor = const Color(0xFFEA580C);
        break;

      case OrderStatus.onWay:
        etaTitle = isRu ? "Ожидаемое время прибытия" : (isTm ? "Garaşylýan gowşuryş wagty" : "Tahmini Varış Süresi");
        final onWayMin = (minMinutes * 0.25).round().clamp(5, 15);
        final onWayMax = (maxMinutes * 0.35).round().clamp(10, 25);
        etaValue = "$onWayMin - $onWayMax $minuteSuffix";
        etaWindow = "${DateFormat('HH:mm').format(order.timestamp.add(Duration(minutes: minMinutes)))} - ${DateFormat('HH:mm').format(order.timestamp.add(Duration(minutes: maxMinutes)))}";
        etaIcon = Icons.moped_rounded;
        etaBgColor = const Color(0xFFF5F3FF);
        etaIconColor = const Color(0xFF5D3EBC);

        badgeText = isRu ? "В пути" : (isTm ? "Ýolda" : "Yolda");
        badgeBgColor = const Color(0xFFEDE9FE);
        badgeTextColor = const Color(0xFF5B21B6);
        badgeDotColor = const Color(0xFF5D3EBC);

        statusBoxIcon = Icons.delivery_dining_rounded;
        statusBoxBg = const Color(0xFFF5F3FF);
        statusBoxBorder = const Color(0xFFDDD6FE);
        statusBoxTextColor = const Color(0xFF5B21B6);
        statusBoxIconColor = const Color(0xFF5D3EBC);
        break;

      case OrderStatus.delivered:
        etaTitle = isRu ? "Статус заказа" : (isTm ? "Sargyt ýagdaýy" : "Sipariş Durumu");
        etaValue = isRu ? "Доставлен" : (isTm ? "Gowşuryldy" : "Teslim Edildi");
        etaWindow = DateFormat('HH:mm').format(order.timestamp.add(Duration(minutes: (minMinutes + maxMinutes) ~/ 2)));
        etaIcon = Icons.check_circle_rounded;
        etaBgColor = const Color(0xFFECFDF5);
        etaIconColor = const Color(0xFF059669);

        badgeText = isRu ? "Доставлен" : (isTm ? "Gowşuryldy" : "Teslim Edildi");
        badgeBgColor = const Color(0xFFD1FAE5);
        badgeTextColor = const Color(0xFF065F46);
        badgeDotColor = const Color(0xFF10B981);

        statusBoxIcon = Icons.task_alt_rounded;
        statusBoxBg = const Color(0xFFECFDF5);
        statusBoxBorder = const Color(0xFFA7F3D0);
        statusBoxTextColor = const Color(0xFF065F46);
        statusBoxIconColor = const Color(0xFF059669);
        break;

      case OrderStatus.cancelled:
        etaTitle = isRu ? "Статус заказа" : (isTm ? "Sargyt ýagdaýy" : "Sipariş Durumu");
        etaValue = isRu ? "Отменен" : (isTm ? "Ýatyryldy" : "İptal Edildi");
        etaWindow = "--:--";
        etaIcon = Icons.cancel_outlined;
        etaBgColor = const Color(0xFFFEF2F2);
        etaIconColor = const Color(0xFFDC2626);

        badgeText = isRu ? "Отменен" : (isTm ? "Ýatyryldy" : "İptal Edildi");
        badgeBgColor = const Color(0xFFFEE2E2);
        badgeTextColor = const Color(0xFF991B1B);
        badgeDotColor = const Color(0xFFEF4444);

        statusBoxIcon = Icons.error_outline_rounded;
        statusBoxBg = const Color(0xFFFEF2F2);
        statusBoxBorder = const Color(0xFFFECACA);
        statusBoxTextColor = const Color(0xFF991B1B);
        statusBoxIconColor = const Color(0xFFDC2626);
        break;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Order ID, Timestamp & Badge
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF5D3EBC).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.shopping_bag_outlined, color: Color(0xFF5D3EBC), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "${isRu ? 'Заказ № #' : (isTm ? 'Sargyt № #' : 'Sipariş No #')}${order.id.length >= 5 ? order.id.substring(0, 5).toUpperCase() : order.id.toUpperCase()}",
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5,
                        color: const Color(0xFF1E0A45),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DateFormat('dd/MM/yyyy • HH:mm').format(order.timestamp),
                      style: GoogleFonts.nunito(
                        color: Colors.black54,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: badgeBgColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: badgeDotColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      badgeText,
                      style: GoogleFonts.nunito(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: badgeTextColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFFF0F1F5)),
          const SizedBox(height: 16),

          // Row 2: ETA Display (Kalan Süre)
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: etaBgColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(etaIcon, color: etaIconColor, size: 23),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      etaTitle,
                      style: GoogleFonts.nunito(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          etaValue,
                          style: GoogleFonts.nunito(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1E0A45),
                            letterSpacing: -0.2,
                          ),
                        ),
                        if (order.status != OrderStatus.delivered && order.status != OrderStatus.cancelled) ...[
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              "($etaWindow)",
                              style: GoogleFonts.nunito(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF5D3EBC),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          // Row 3: Modern 4-Step Stepper Timeline
          _buildModernTimeline(order, langProvider, minMinutes, maxMinutes),

          const SizedBox(height: 16),

          // Row 4: Live Informative Status Box
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: statusBoxBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: statusBoxBorder),
            ),
            child: Row(
              children: [
                Icon(statusBoxIcon, size: 18, color: statusBoxIconColor),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _getStatusSubtitle(order.status, langProvider, order.courierName),
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: statusBoxTextColor,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Cancellation Reason Box (if cancelled and has reason)
          if (order.status == OrderStatus.cancelled && order.cancelReason != null && order.cancelReason!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFCA5A5), width: 1.2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDC2626).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.info_outline_rounded, size: 16, color: Color(0xFFDC2626)),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isRu ? "Причина отмены рестораном:" : (isTm ? "Restoranyň ýatyrmak sebäbi:" : "Restoran İptal Gerekçesi:"),
                        style: GoogleFonts.nunito(
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                          color: const Color(0xFF991B1B),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.only(left: 30),
                    child: Text(
                      CancelReasonTranslator.translate(order.cancelReason!, langProvider.selectedLang),
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: const Color(0xFF7F1D1D),
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Review / Rate button for delivered order
          if (order.status == OrderStatus.delivered) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF5D3EBC), Color(0xFF4F28D9)],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF5D3EBC).withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (context) => PremiumReviewDialog(order: order),
                    );
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.star_rounded, color: Color(0xFFFFD500), size: 22),
                        const SizedBox(width: 8),
                        Text(
                          order.isRated
                              ? (isRu ? "Отзыв отправлен" : (isTm ? "Bahalandyryldy" : "Değerlendirildi"))
                              : (isRu ? "Оценить заказ" : (isTm ? "Bahalandyrmak" : "Değerlendir")),
                          style: GoogleFonts.nunito(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70, size: 13),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildModernTimeline(OrderModel order, LanguageProvider langProvider, int minMinutes, int maxMinutes) {
    final isRu = langProvider.selectedLang == 'RU';
    final isTm = langProvider.selectedLang == 'TM';

    final prepMinutes = (minMinutes * 0.35).round().clamp(5, 20);
    final onWayMinutes = (minMinutes * 0.75).round().clamp(15, 45);
    final deliveredMinutes = maxMinutes;

    final steps = [
      {
        'title': isRu ? "Принят" : (isTm ? "Alyndy" : "Alındı"),
        'time': DateFormat('HH:mm').format(order.timestamp),
        'icon': Icons.receipt_long_rounded,
      },
      {
        'title': isRu ? "Готовится" : (isTm ? "Taýynlanýar" : "Hazırlanıyor"),
        'time': DateFormat('HH:mm').format(order.timestamp.add(Duration(minutes: prepMinutes))),
        'icon': Icons.soup_kitchen_rounded,
      },
      {
        'title': isRu ? "В пути" : (isTm ? "Ýolda" : "Yolda"),
        'time': DateFormat('HH:mm').format(order.timestamp.add(Duration(minutes: onWayMinutes))),
        'icon': Icons.moped_rounded,
      },
      {
        'title': isRu ? "Доставлен" : (isTm ? "Gowşuryldy" : "Teslim Edildi"),
        'time': order.status == OrderStatus.delivered
            ? DateFormat('HH:mm').format(order.timestamp.add(Duration(minutes: deliveredMinutes)))
            : "--:--",
        'icon': Icons.home_rounded,
      },
    ];

    final currentStepIndex = order.status.index.clamp(0, 3);

    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;

        return Column(
          children: [
            // Nodes and connecting progress lines
            Row(
              children: [
                for (int i = 0; i < 4; i++) ...[
                  // Step node
                  _buildTimelineNode(
                    stepIndex: i,
                    currentStep: currentStepIndex,
                    icon: steps[i]['icon'] as IconData,
                  ),
                  // Progress line between nodes
                  if (i < 3)
                    Expanded(
                      child: Container(
                        height: 3.5,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: currentStepIndex > i
                              ? const Color(0xFFFFB800)
                              : const Color(0xFFE5E7EB),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            // Step labels and time
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (int i = 0; i < 4; i++)
                  SizedBox(
                    width: width / 4,
                    child: Column(
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            steps[i]['title'] as String,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.nunito(
                              fontSize: 11.5,
                              fontWeight: i <= currentStepIndex ? FontWeight.w600 : FontWeight.w500,
                              color: i <= currentStepIndex
                                  ? const Color(0xFF1E0A45)
                                  : const Color(0xFF9CA3AF),
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          steps[i]['time'] as String,
                          style: GoogleFonts.nunito(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                            color: i <= currentStepIndex
                                ? const Color(0xFF5D3EBC)
                                : const Color(0xFFD1D5DB),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildTimelineNode({
    required int stepIndex,
    required int currentStep,
    required IconData icon,
  }) {
    final bool isCompleted = currentStep > stepIndex;
    final bool isActive = currentStep == stepIndex;

    if (isCompleted) {
      // Completed step: Rich Golden Yellow circle with checkmark
      return Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: const Color(0xFFFFB800),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFFB800).withValues(alpha: 0.35),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: const Icon(Icons.check_rounded, color: Color(0xFF1E0A45), size: 20),
      );
    } else if (isActive) {
      // Active step: Deep Brand Purple circle with active white icon
      return Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: const Color(0xFF5D3EBC),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF5D3EBC).withValues(alpha: 0.4),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 19),
      );
    } else {
      // Upcoming step: White circle with subtle grey border
      return Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
        ),
        child: Icon(icon, color: const Color(0xFF9CA3AF), size: 17),
      );
    }
  }

  Widget _buildDeliveryAddressCard(OrderModel order, LanguageProvider langProvider, AddressProvider addressProvider) {
    final isRu = langProvider.selectedLang == 'RU';
    final isTm = langProvider.selectedLang == 'TM';

    final title = isRu ? "Адрес доставки" : (isTm ? "Gowşuryljak salgy" : "Teslimat Adresi");
    final noteTitle = isRu ? "Примечание" : (isTm ? "Sargyt belligi" : "Sipariş Notu");

    String fullAddress = order.deliveryAddress.trim();
    if (fullAddress.isEmpty) {
      final parts = <String>[];
      if (order.district != null && order.district!.isNotEmpty) parts.add(order.district!);
      if (order.city != null && order.city!.isNotEmpty) parts.add(order.city!);
      fullAddress = parts.isNotEmpty ? parts.join(", ") : (isRu ? "Адрес не указан" : (isTm ? "Salgy bellenmedik" : "Adres belirtilmedi"));
    }

    final extraDetails = <String>[];
    if (order.buildingNo != null && order.buildingNo!.isNotEmpty) {
      extraDetails.add("${isRu ? 'Дом' : (isTm ? 'Jaý' : 'Bina')}: ${order.buildingNo}");
    }
    if (order.floor != null && order.floor!.isNotEmpty) {
      extraDetails.add("${isRu ? 'Этаж' : (isTm ? 'Gat' : 'Kat')}: ${order.floor}");
    }
    if (order.doorNo != null && order.doorNo!.isNotEmpty) {
      extraDetails.add("${isRu ? 'Кв' : (isTm ? 'Gapy' : 'Kapı')}: ${order.doorNo}");
    }

    final bool canEdit = order.status != OrderStatus.delivered && order.status != OrderStatus.cancelled;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFF5D3EBC).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.location_on_rounded, color: Color(0xFF5D3EBC), size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w600,
                    fontSize: 14.5,
                    color: const Color(0xFF1E0A45),
                  ),
                ),
              ),
              if (canEdit)
                InkWell(
                  onTap: () => _showChangeAddressBottomSheet(context, order, langProvider, addressProvider),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF5D3EBC).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.edit_location_alt_rounded, size: 14, color: Color(0xFF5D3EBC)),
                        const SizedBox(width: 4),
                        Text(
                          isRu ? "Изменить" : (isTm ? "Üýtget" : "Değiştir"),
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF5D3EBC),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            fullAddress,
            style: GoogleFonts.nunito(
              fontWeight: FontWeight.w500,
              fontSize: 13.5,
              color: const Color(0xFF1F2937),
              height: 1.4,
            ),
          ),
          if (extraDetails.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              extraDetails.join(" • "),
              style: GoogleFonts.nunito(
                fontWeight: FontWeight.w500,
                fontSize: 12,
                color: const Color(0xFF6B7280),
              ),
            ),
          ],
          if (order.note != null && order.note!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.notes_rounded, size: 16, color: Color(0xFFD97706)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "$noteTitle: ${order.note!.trim()}",
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF92400E),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showChangeAddressBottomSheet(
    BuildContext context,
    OrderModel order,
    LanguageProvider langProvider,
    AddressProvider addressProvider,
  ) {
    final isRu = langProvider.selectedLang == 'RU';
    final isTm = langProvider.selectedLang == 'TM';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.75,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.only(
            top: 20,
            left: 20,
            right: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF5D3EBC).withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.edit_location_alt_rounded, color: Color(0xFF5D3EBC), size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isRu ? "Изменить адрес доставки" : (isTm ? "Gowşuryş salgysyny üýtget" : "Teslimat Adresini Değiştir"),
                          style: GoogleFonts.nunito(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1E0A45),
                          ),
                        ),
                        Text(
                          isRu ? "Выберите адрес или укажите точку на карте" : (isTm ? "Salgy saýlaň ýa-da kartadan nokady belläň" : "Adres seçin veya haritadan işaretleyin"),
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1, color: Color(0xFFE5E7EB)),
              const SizedBox(height: 12),

              // Kartadan saýla duwmesi
              InkWell(
                onTap: () async {
                  Navigator.pop(sheetContext);
                  final LatLng currentPos = _resolveOrderCoordinates(order, addressProvider);
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => LocationPickerPage(initialLocation: currentPos),
                    ),
                  );

                  if (result != null && result is Map<String, dynamic>) {
                    final double lat = (result['lat'] as num).toDouble();
                    final double lng = (result['lng'] as num).toDouble();
                    final String street = result['street'] ?? '';
                    final String buildingNo = result['buildingNo'] ?? '';
                    final String fullAddr = result['address'] ?? result['fullAddress'] ?? (street.isNotEmpty ? "$street $buildingNo" : "Täze salgy");
                    final String city = result['city'] ?? order.city ?? 'Balkanabat';

                    await _updateOrderAddressInFirestore(
                      orderId: order.id,
                      deliveryAddress: fullAddr,
                      latitude: lat,
                      longitude: lng,
                      city: city,
                      street: street,
                      buildingNo: buildingNo,
                    );

                    if (mounted) {
                      _mapController.move(LatLng(lat, lng), 16.0);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: const Color(0xFF10B981),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          content: Text(
                            isRu ? "Адрес доставки успешно обновлен!" : (isTm ? "Gowşuryş salgysy üstünlikli täzelendi!" : "Teslimat adresi güncellendi!"),
                            style: GoogleFonts.nunito(fontWeight: FontWeight.w600, color: Colors.white),
                          ),
                        ),
                      );
                    }
                  }
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD500).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFFFD500), width: 1.2),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.map_rounded, color: Color(0xFF5D3EBC), size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          isRu ? "Указать точку на карте" : (isTm ? "Kartadan täze nokat saýla" : "Haritadan yeni nokta seç"),
                          style: GoogleFonts.nunito(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1E0A45),
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: Color(0xFF5D3EBC), size: 20),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              Text(
                isRu ? "Ваши сохраненные адреса" : (isTm ? "Ýazga alnan salgylaryňyz" : "Kayıtlı Adresleriniz"),
                style: GoogleFonts.nunito(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF6B7280),
                ),
              ),
              const SizedBox(height: 8),

              Flexible(
                child: addressProvider.addresses.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: Text(
                            isRu ? "Сохраненных адресов пока нет" : (isTm ? "Ýazga alnan salgy ýok" : "Kayıtlı adres yok"),
                            style: GoogleFonts.nunito(fontSize: 13, color: Colors.grey),
                          ),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: addressProvider.addresses.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final addr = addressProvider.addresses[index];
                          final isCurrent = order.deliveryAddress.isNotEmpty &&
                              (addr.fullAddress.contains(order.deliveryAddress) || order.deliveryAddress.contains(addr.fullAddress));

                          return InkWell(
                            onTap: () async {
                              Navigator.pop(sheetContext);
                              final double lat = (addr.latitude != null && addr.latitude != 0.0)
                                  ? addr.latitude!
                                  : _getDefaultCityCoords(addr.city).latitude;
                              final double lng = (addr.longitude != null && addr.longitude != 0.0)
                                  ? addr.longitude!
                                  : _getDefaultCityCoords(addr.city).longitude;

                              await _updateOrderAddressInFirestore(
                                orderId: order.id,
                                deliveryAddress: addr.fullAddress,
                                latitude: lat,
                                longitude: lng,
                                city: addr.city,
                                district: addr.district,
                                street: addr.street,
                                buildingNo: addr.buildingNo,
                                floor: addr.floor,
                                doorNo: addr.doorNo,
                              );

                              if (mounted) {
                                _mapController.move(LatLng(lat, lng), 16.0);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: const Color(0xFF10B981),
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    content: Text(
                                      isRu ? "Адрес доставки успешно обновлен!" : (isTm ? "Gowşuryş salgysy üstünlikli täzelendi!" : "Teslimat adresi güncellendi!"),
                                      style: GoogleFonts.nunito(fontWeight: FontWeight.w600, color: Colors.white),
                                    ),
                                  ),
                                );
                              }
                            },
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isCurrent ? const Color(0xFF5D3EBC).withValues(alpha: 0.06) : const Color(0xFFF9FAFB),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isCurrent ? const Color(0xFF5D3EBC) : const Color(0xFFE5E7EB),
                                  width: isCurrent ? 1.5 : 1.0,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: isCurrent ? const Color(0xFF5D3EBC) : Colors.grey.shade200,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      addr.type == 'home' ? Icons.home_rounded : (addr.type == 'work' ? Icons.work_rounded : Icons.location_on_rounded),
                                      size: 16,
                                      color: isCurrent ? Colors.white : Colors.grey.shade700,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          addr.title,
                                          style: GoogleFonts.nunito(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13.5,
                                            color: const Color(0xFF1E0A45),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          addr.fullAddress,
                                          style: GoogleFonts.nunito(
                                            fontWeight: FontWeight.w500,
                                            fontSize: 12,
                                            color: const Color(0xFF6B7280),
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isCurrent)
                                    const Icon(Icons.check_circle_rounded, color: Color(0xFF5D3EBC), size: 20),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _updateOrderAddressInFirestore({
    required String orderId,
    required String deliveryAddress,
    required double latitude,
    required double longitude,
    String? city,
    String? district,
    String? street,
    String? buildingNo,
    String? floor,
    String? doorNo,
  }) async {
    try {
      final updateData = <String, dynamic>{
        'deliveryAddress': deliveryAddress,
        'addressDescription': deliveryAddress,
        'latitude': latitude,
        'longitude': longitude,
      };
      if (city != null && city.isNotEmpty) updateData['city'] = city;
      if (district != null && district.isNotEmpty) updateData['district'] = district;
      if (street != null && street.isNotEmpty) {
        updateData['street'] = street;
        updateData['koche'] = street;
      }
      if (buildingNo != null && buildingNo.isNotEmpty) {
        updateData['buildingNo'] = buildingNo;
        updateData['jay'] = buildingNo;
      }
      if (floor != null && floor.isNotEmpty) {
        updateData['floor'] = floor;
        updateData['kat'] = floor;
      }
      if (doorNo != null && doorNo.isNotEmpty) {
        updateData['doorNo'] = doorNo;
        updateData['daire'] = doorNo;
      }

      await FirebaseFirestore.instance
          .collection('Emirler')
          .doc(orderId)
          .update(updateData);
    } catch (e) {
      debugPrint("Sipariş adresi güncelleme hatası: $e");
    }
  }

  Widget _buildOrderItemsCard(OrderModel order, LanguageProvider langProvider) {
    final isRu = langProvider.selectedLang == 'RU';
    final isTm = langProvider.selectedLang == 'TM';

    final itemsTitle = isRu ? "Состав заказа" : (isTm ? "Sargyt edilen tagamlar" : "Sipariş İçeriği");
    final restName = order.shopName.isNotEmpty ? order.shopName : (isRu ? "Ресторан" : (isTm ? "Restoran" : "Restoran"));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Restaurant Name Header
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD500).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.storefront_rounded, color: Color(0xFFB45309), size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      itemsTitle,
                      style: GoogleFonts.nunito(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                    Text(
                      restName,
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5,
                        color: const Color(0xFF1E0A45),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0xFFE5E7EB)),
          const SizedBox(height: 12),

          // Items List
          if (order.items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                isRu ? "Детали заказа уточняются" : (isTm ? "Sargydyň düzümi taýynlanýar" : "Sipariş içeriği hazırlanıyor"),
                style: GoogleFonts.nunito(color: Colors.black54, fontSize: 13, fontWeight: FontWeight.w500),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: order.items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = order.items[index];
                final itemTotal = item.price * (item.quantity > 0 ? item.quantity : 1);

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Quantity badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF5D3EBC).withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        "${item.quantity}x",
                        style: GoogleFonts.nunito(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                          color: const Color(0xFF5D3EBC),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Name & Note
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            style: GoogleFonts.nunito(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: const Color(0xFF1F2937),
                            ),
                          ),
                          if (item.note != null && item.note!.trim().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                "(${item.note!.trim()})",
                                style: GoogleFonts.nunito(
                                  fontSize: 11.5,
                                  color: const Color(0xFF6B7280),
                                  fontStyle: FontStyle.italic,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Price
                    Text(
                      "${itemTotal.toStringAsFixed(itemTotal % 1 == 0 ? 0 : 1)} TMT",
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: const Color(0xFF111827),
                      ),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildPaymentSummaryCard(OrderModel order, LanguageProvider langProvider) {
    final isRu = langProvider.selectedLang == 'RU';
    final isTm = langProvider.selectedLang == 'TM';

    final billTitle = isRu ? "Оплата и чек" : (isTm ? "Töleg we hasap maglumaty" : "Ödeme ve Fiyat Özeti");
    final subtotalLabel = isRu ? "Товары" : (isTm ? "Tagamlar jemi" : "Ürünler Toplamı");
    final deliveryLabel = isRu ? "Доставка" : (isTm ? "Eltip bermek" : "Teslimat");
    final freeDeliveryText = isRu ? "Бесплатно" : (isTm ? "Mugt" : "Ücretsiz");
    final discountLabel = isRu ? "Скидка / Баланс" : (isTm ? "Arzanladyş / Balans" : "İndirim / Bakiye");
    final totalLabel = isRu ? "Итого к оплате" : (isTm ? "Jemi töleg" : "Toplam Tutar");
    final paymentMethodLabel = isRu ? "Способ оплаты" : (isTm ? "Töleg usuly" : "Ödeme Yöntemi");

    final subtotal = (order.originalPrice != null && order.originalPrice! > 0)
        ? order.originalPrice!
        : (order.items.isNotEmpty
            ? order.items.fold(0.0, (sum, i) => sum + (i.price * (i.quantity > 0 ? i.quantity : 1)))
            : order.totalPrice);

    final discount = order.discountAmount ?? 0.0;
    final total = order.totalPrice;

    String paymentText = order.payment ?? order.paymentMethod ?? (isRu ? "Наличными курьеру" : (isTm ? "Gapda nagt" : "Kapıda Nakit"));
    if (paymentText == 'online_kart') paymentText = isRu ? "Онлайн картой" : (isTm ? "Onlaýn töleg" : "Online Kart");
    if (paymentText == 'kapida_nakit') paymentText = isRu ? "Наличными курьеру" : (isTm ? "Gapda nagt" : "Kapıda Nakit");
    if (paymentText == 'kapida_kart') paymentText = isRu ? "Картой курьеру" : (isTm ? "Gapda bank karty" : "Kapıda Kart");

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.receipt_long_rounded, color: Color(0xFF059669), size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                billTitle,
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w600,
                  fontSize: 14.5,
                  color: const Color(0xFF1E0A45),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Subtotal Row
          _buildSummaryRow(subtotalLabel, "${subtotal.toStringAsFixed(subtotal % 1 == 0 ? 0 : 1)} TMT"),
          const SizedBox(height: 8),

          // Delivery Fee Row (Free!)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                deliveryLabel,
                style: GoogleFonts.nunito(fontSize: 12.5, color: const Color(0xFF4B5563), fontWeight: FontWeight.w500),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  freeDeliveryText,
                  style: GoogleFonts.nunito(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF15803D),
                  ),
                ),
              ),
            ],
          ),

          // Discount Row (if any)
          if (discount > 0) ...[
            const SizedBox(height: 8),
            _buildSummaryRow(
              discountLabel,
              "-${discount.toStringAsFixed(discount % 1 == 0 ? 0 : 1)} TMT",
              textColor: const Color(0xFF059669),
              isBold: true,
            ),
          ],

          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFE5E7EB)),
          const SizedBox(height: 12),

          // Total Price Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                totalLabel,
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: const Color(0xFF1E0A45),
                ),
              ),
              Text(
                "${total.toStringAsFixed(total % 1 == 0 ? 0 : 1)} TMT",
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w700,
                  fontSize: 16.5,
                  color: const Color(0xFF5D3EBC),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Payment Method Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Row(
              children: [
                const Icon(Icons.payment_rounded, size: 16, color: Color(0xFF6B7280)),
                const SizedBox(width: 8),
                Text(
                  "$paymentMethodLabel: ",
                  style: GoogleFonts.nunito(fontSize: 12, color: const Color(0xFF6B7280), fontWeight: FontWeight.w500),
                ),
                Text(
                  paymentText,
                  style: GoogleFonts.nunito(fontSize: 12, color: const Color(0xFF1F2937), fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),

          // Mugt Gapjyk 100 TMT Kazanç Rozeti
          if (((order.earnedReward ?? widget.earnedReward ?? 0) > 0) || order.totalPrice >= 100.0) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFDE68A), width: 1.2),
              ),
              child: Row(
                children: [
                  const Icon(Icons.stars_rounded, color: Color(0xFFD97706), size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isRu
                              ? "Вам начислено +${((order.earnedReward ?? widget.earnedReward ?? 0) > 0 ? (order.earnedReward ?? widget.earnedReward!) : 2.0).toStringAsFixed(2)} TMT!"
                              : (isTm
                                  ? "Ine, siz +${((order.earnedReward ?? widget.earnedReward ?? 0) > 0 ? (order.earnedReward ?? widget.earnedReward!) : 2.0).toStringAsFixed(2)} TMT gazandyňyz!"
                                  : "İşte +${((order.earnedReward ?? widget.earnedReward ?? 0) > 0 ? (order.earnedReward ?? widget.earnedReward!) : 2.0).toStringAsFixed(2)} TMT kazandınız!"),
                          style: GoogleFonts.nunito(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF92400E),
                          ),
                        ),
                        Text(
                          isRu
                              ? "За заказ от 100 TMT начислено в Mugt Gapjyk"
                              : (isTm
                                  ? "100 TMT-den geçen sargydyňyz üçin Mugt Gapjyk-a goşuldy"
                                  : "100 TMT üzeri siparişiniz için Mugt Gapjyk'a eklendi"),
                          style: GoogleFonts.nunito(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFFB45309),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCashbackCelebrationBanner(LanguageProvider langProvider) {
    final isRu = langProvider.selectedLang == 'RU';
    final isTm = langProvider.selectedLang == 'TM';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.5), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: Color(0xFFF59E0B),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.stars_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isRu
                      ? "🎉 Вы получили +2.00 TMT!"
                      : (isTm
                          ? "🎉 Ine, siz +2.00 TMT gazandyňyz!"
                          : "🎉 İşte +2.00 TMT Kazandınız!"),
                  style: GoogleFonts.nunito(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF92400E),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  isRu
                      ? "За заказ от 100 TMT вам начислен подарочный баланс в Mugt Gapjyk."
                      : (isTm
                          ? "100 TMT-den geçen sargydyňyz üçin Mugt Gapjyk hasabyňyza sowgat balans goşuldy."
                          : "100 TMT ve üzeri sipariş verdiğiniz için Mugt Gapjyk hesabınıza hediye bakiye eklendi."),
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFFB45309),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {Color? textColor, bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.nunito(fontSize: 12.5, color: const Color(0xFF4B5563), fontWeight: FontWeight.w500),
        ),
        Text(
          value,
          style: GoogleFonts.nunito(
            fontSize: 12.5,
            fontWeight: isBold ? FontWeight.w600 : FontWeight.w500,
            color: textColor ?? const Color(0xFF1F2937),
          ),
        ),
      ],
    );
  }

  Widget _buildCourierCard(OrderModel order, LanguageProvider langProvider) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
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
                  style: GoogleFonts.nunito(fontSize: 12, color: Colors.black54, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 2),
                Text(
                  order.courierName ?? langProvider.translate('courier'),
                  style: GoogleFonts.nunito(fontWeight: FontWeight.w600, fontSize: 15),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.star, color: Colors.amber, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      "4.9",
                      style: GoogleFonts.nunito(fontWeight: FontWeight.w600, fontSize: 13),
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
