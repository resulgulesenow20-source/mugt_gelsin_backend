import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:mugut_gelsin/providers/cart_provider.dart';
import 'package:mugut_gelsin/services/api_service.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import '../home/notifications_page.dart';
import 'widgets/lucky_wheel_dialog.dart';
import 'widgets/invite_friends_dialog.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  List<Restaurant> _restaurants = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final resList = await ApiService().fetchRestaurants();
      if (mounted) {
        setState(() {
          _restaurants = resList;
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    final authProvider = context.watch<AuthProvider>();
    final userName = authProvider.user?.displayName ?? 'Myhman';

    return Scaffold(
      backgroundColor: const Color(0xFFF7F4FD), // Soft luxury lavender-white background
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Header with "Mugt Gelsin" centered & Notification Bell
              _buildHeader(context, lang, userName),
              const SizedBox(height: 18),

              // 1. Hero 3D Holographic VIP Wallet Card
              _buildHeroVIPWalletCard(context, lang),
              const SizedBox(height: 16),

              // 2. Side-by-Side 2-Column Action Widgets (Bagt Çarhy & Dostuňy Çagyr)
              _buildMiddleActionGrid(context, lang),
              const SizedBox(height: 24),

              // 3. %20 Cashback Restaurants / Menus Section
              _buildCashbackSection(context, lang),
              const SizedBox(height: 100), // Bottom nav bar clearance
            ],
          ),
        ),
      ),
    );
  }

  // --- TOP HEADER (With Centered Mugt Gelsin) ---
  Widget _buildHeader(BuildContext context, LanguageProvider lang, String userName) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // App Bar Row: Centered "Mugt Gelsin" Title + Notification Bell
        Stack(
          alignment: Alignment.center,
          children: [
            // Centered App Name
            const Center(
              child: Text(
                "Mugt Gelsin",
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF2B0F6B),
                  letterSpacing: -0.5,
                ),
              ),
            ),
            // Notification Bell on the Right
            Align(
              alignment: Alignment.centerRight,
              child: InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const NotificationsPage()),
                  );
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF2B0F6B).withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(Icons.notifications_none_rounded, color: Color(0xFF2B0F6B), size: 22),
                      Positioned(
                        right: 1,
                        top: 1,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFFFFD500),
                            shape: BoxShape.circle,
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
        const SizedBox(height: 14),

        // Subtitle & Greeting Row
        Row(
          children: [
            const Icon(Icons.stars_rounded, color: Color(0xFFFFD500), size: 18),
            const SizedBox(width: 6),
            Text(
              (userName.isNotEmpty && userName != 'Myhman') ? "Salam, $userName!" : "Salam!",
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          lang.get('rewards_club_title'),
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 21,
            fontWeight: FontWeight.w900,
            color: Color(0xFF2B0F6B),
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }

  // --- 1. HERO 3D HOLOGRAPHIC VIP WALLET CARD ---
  Widget _buildHeroVIPWalletCard(BuildContext context, LanguageProvider lang) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4A148C).withValues(alpha: 0.35),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: const Color(0xFF80DEEA).withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, 0),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          alignment: Alignment.bottomLeft,
          children: [
            // 3D Ultra-realistic Card Render
            Image.asset(
              'assets/images/vip_wallet_card_3d.png',
              width: double.infinity,
              fit: BoxFit.cover,
            ),

            // Clickable Hotspot on "Sargytda ulan" Button
            Positioned(
              left: 20,
              bottom: 16,
              child: InkWell(
                onTap: () {
                  context.read<NavigationProvider>().setIndex(2);
                },
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  width: 175,
                  height: 46,
                  color: Colors.transparent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- 2. SIDE-BY-SIDE 2-COLUMN ACTION WIDGETS ---
  Widget _buildMiddleActionGrid(BuildContext context, LanguageProvider lang) {
    return Row(
      children: [
        // 🎡 Left Widget: Bagt Çarhy
        Expanded(
          child: InkWell(
            onTap: () => LuckyWheelDialog.show(context),
            borderRadius: BorderRadius.circular(22),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2B0F6B).withValues(alpha: 0.08),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Image.asset(
                  'assets/images/bagt_carhy_card_3d.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),

        // 🎁 Right Widget: Dostuňy Çagyr
        Expanded(
          child: InkWell(
            onTap: () => InviteFriendsDialog.show(context),
            borderRadius: BorderRadius.circular(22),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2B0F6B).withValues(alpha: 0.18),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Image.asset(
                  'assets/images/dostuny_cagyr_card_3d.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // --- 3. %20 BONUS RESTAURANTS / MENUS ---
  Widget _buildCashbackSection(BuildContext context, LanguageProvider lang) {
    List<_DealItem> deals = [];

    // Dynamically extract deals from real restaurants if available
    if (_restaurants.isNotEmpty) {
      for (final res in _restaurants) {
        for (final food in res.menu) {
          if (deals.length >= 6) break;
          double oldP = food.oldPrice ?? (food.price * 1.3);
          String bText;
          if (food.price <= 5.0) {
            bText = "Amatly Baha";
          } else if (food.oldPrice != null && food.oldPrice! > food.price) {
            final discount = ((food.oldPrice! - food.price) / food.oldPrice! * 100).round();
            bText = "%$discount Arzanlaşyk";
          } else {
            bText = "Täze Menýu";
          }
          deals.add(
            _DealItem(
              id: food.id,
              name: food.name,
              restaurantName: res.name,
              restaurantId: res.id,
              oldPrice: oldP,
              price: food.price,
              rating: res.rating.isNotEmpty ? res.rating : '4.8',
              deliveryTime: res.deliveryTime.isNotEmpty ? res.deliveryTime : '30dk',
              bannerText: bText,
              imageUrl: food.imageUrl.isNotEmpty
                  ? food.imageUrl
                  : 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=600&q=80',
            ),
          );
        }
      }
    }

    if (deals.isEmpty) {
      deals = [
        _DealItem(
          id: 'deal_somsa_1',
          name: 'tamdyr somsa 2',
          restaurantName: 'Lezzet Sofrasy',
          restaurantId: 'res_somsa_1',
          oldPrice: 6.0,
          price: 4.0,
          rating: '4.8',
          deliveryTime: '30dk',
          bannerText: 'Amatly Baha',
          imageUrl: 'https://images.unsplash.com/photo-1601050690597-df0568f70950?w=600&q=80',
        ),
        _DealItem(
          id: 'deal_pizza_1',
          name: 'pizza',
          restaurantName: 'Pizza Uno',
          restaurantId: 'res_pizza_1',
          oldPrice: 18.0,
          price: 12.0,
          rating: '4.8',
          deliveryTime: '30dk',
          bannerText: 'Täze Menýu',
          imageUrl: 'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=600&q=80',
        ),
        _DealItem(
          id: 'deal_menu2_1',
          name: 'menü 2',
          restaurantName: 'Burger Palace',
          restaurantId: 'res_burger_1',
          oldPrice: 20.0,
          price: 13.0,
          rating: '4.8',
          deliveryTime: '30dk',
          bannerText: 'Täze Menýu',
          imageUrl: 'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?w=600&q=80',
        ),
        _DealItem(
          id: 'deal_burger_1',
          name: 'Mugt Double Burger Menü',
          restaurantName: 'Burger Palace',
          restaurantId: 'res_burger_1',
          oldPrice: 85.0,
          price: 58.0,
          rating: '4.8',
          deliveryTime: '25dk',
          bannerText: '%20 Arzanlaşyk',
          imageUrl: 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=600&q=80',
        ),
      ];
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.bolt_rounded, color: Color(0xFFFFD500), size: 24),
            const SizedBox(width: 6),
            Text(
              lang.get('cashback_restaurants_title'),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: Color(0xFF2B0F6B),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Horizontal Deals List matching compact food card design
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: deals.map((deal) => _buildHorizontalDealCard(context, deal, lang)).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildHorizontalDealCard(BuildContext context, _DealItem deal, LanguageProvider lang) {
    return Container(
      width: 155,
      margin: const EdgeInsets.only(right: 14, bottom: 6, top: 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.0),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2B0F6B).withValues(alpha: 0.07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            // Quick preview or add
          },
          borderRadius: BorderRadius.circular(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. Food Image Stack with Bottom Purple Badge (NO HEART ICON)
              SizedBox(
                height: 120,
                child: Stack(
                  children: [
                    // Full Top Image with rounded top corners
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                      child: CachedNetworkImage(
                        imageUrl: deal.imageUrl,
                        width: 155,
                        height: 120,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          width: 155,
                          height: 120,
                          color: const Color(0xFFF8FAFC),
                          child: const Center(
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D3EBC)),
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          width: 155,
                          height: 120,
                          color: const Color(0xFFF8FAFC),
                          child: const Icon(Icons.fastfood_rounded, color: Color(0xFF5D3EBC), size: 28),
                        ),
                      ),
                    ),

                    // Purple Rounded Campaign Badge on Bottom of Image (Flush at bottom edge)
                    Positioned(
                      bottom: 0,
                      left: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF7C3AED), // Vibrant purple badge from Visual 2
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
                          "${deal.bannerText}\n(Super Teklip)",
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 2. Card Details & Bottom-Aligned Action Area
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Food Title
                    Text(
                      deal.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w900,
                        fontSize: 13.5,
                        color: Color(0xFF0F172A),
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),

                    // Subtitle / Restaurant Name
                    Text(
                      deal.restaurantName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        color: Color(0xFF94A3B8),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Price & + Ekle / + Goş Button Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Price (Ince / Açık Siyah)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (deal.oldPrice > deal.price)
                              Text(
                                "${deal.oldPrice.toInt()} TMT",
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  decoration: TextDecoration.lineThrough,
                                  color: Colors.grey.shade400,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            Text(
                              "${deal.price.toStringAsFixed(deal.price % 1 == 0 ? 0 : 2)} TMT",
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                color: Color(0xFF64748B), // Açık siyah / gri-siyah (soft slate black)
                                fontWeight: FontWeight.w500, // İnce (slender font)
                                fontSize: 13.0,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ],
                        ),

                        // Dark Navy/Purple + Ekle / + Goş Button
                        InkWell(
                          onTap: () {
                            final cartProvider = context.read<CartProvider>();
                            final food = Food(
                              id: deal.id,
                              name: deal.name,
                              description: "${deal.restaurantName} - %20 Cashback Menüsi",
                              price: deal.price,
                              oldPrice: deal.oldPrice,
                              imageUrl: deal.imageUrl,
                              isCampaign: true,
                            );
                            cartProvider.addToCart(
                              food,
                              restaurantId: deal.restaurantId,
                              restaurantName: deal.restaurantName,
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Row(
                                  children: [
                                    const Icon(Icons.check_circle_outline, color: Color(0xFFFFD500)),
                                    const SizedBox(width: 8),
                                    Expanded(child: Text("${deal.name} sebede goşuldy!")),
                                  ],
                                ),
                                backgroundColor: const Color(0xFF2B0F6B),
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E0A45),
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.15),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              lang.get('quick_add'),
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w900,
                                fontSize: 11.5,
                                color: Colors.white,
                              ),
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
        ),
      ),
    );
  }
}

class _DealItem {
  final String id;
  final String name;
  final String restaurantName;
  final String restaurantId;
  final double oldPrice;
  final double price;
  final String rating;
  final String deliveryTime;
  final String bannerText;
  final String imageUrl;

  _DealItem({
    required this.id,
    required this.name,
    required this.restaurantName,
    required this.restaurantId,
    required this.oldPrice,
    required this.price,
    required this.rating,
    required this.deliveryTime,
    required this.bannerText,
    required this.imageUrl,
  });
}

class FourPointStarPainter extends CustomPainter {
  final Color color;
  FourPointStarPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    path.moveTo(cx, 0);
    path.quadraticBezierTo(cx, cy * 0.8, w, cy);
    path.quadraticBezierTo(cx * 1.2, cy, cx, h);
    path.quadraticBezierTo(cx, cy * 1.2, 0, cy);
    path.quadraticBezierTo(cx * 0.8, cy, cx, 0);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class MiniLuckyWheelGraphic extends StatelessWidget {
  const MiniLuckyWheelGraphic({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 100,
      height: 100,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Ambient back glow
          Container(
            width: 86,
            height: 86,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF80D8FF).withValues(alpha: 0.35),
                  blurRadius: 18,
                  spreadRadius: 4,
                ),
              ],
            ),
          ),
          // Wheel Stand Legs (3D look)
          Positioned(
            bottom: 4,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.rotate(
                  angle: -0.3,
                  child: Container(
                    width: 6,
                    height: 28,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFD500),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(width: 28),
                Transform.rotate(
                  angle: 0.3,
                  child: Container(
                    width: 6,
                    height: 28,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFD500),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Main Wheel Disk
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFFFD500), width: 3),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.4),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipOval(
              child: CustomPaint(
                size: const Size(82, 82),
                painter: _MiniWheelPainter(),
              ),
            ),
          ),
          // Top Pointer Arrow
          Positioned(
            top: 2,
            child: Container(
              width: 10,
              height: 12,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.rectangle,
                borderRadius: BorderRadius.all(Radius.circular(2)),
              ),
              child: const Icon(Icons.arrow_drop_down, color: Color(0xFF1B0745), size: 14),
            ),
          ),
          // Center Star Hub (3D Gold)
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFFFFEA79), Color(0xFFFFB300)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Center(
              child: Icon(Icons.star_rounded, color: Color(0xFF1B0745), size: 15),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniWheelPainter extends CustomPainter {
  final List<Color> colors = const [
    Color(0xFFFF3366), // Pink/Red
    Color(0xFFFF9900), // Orange
    Color(0xFFFFD600), // Yellow
    Color(0xFF00E676), // Emerald
    Color(0xFF00B0FF), // Sky Blue
    Color(0xFF7C4DFF), // Deep Purple
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final sweepAngle = (2 * pi) / colors.length;

    for (int i = 0; i < colors.length; i++) {
      final startAngle = i * sweepAngle;
      final paint = Paint()
        ..color = colors[i]
        ..style = PaintingStyle.fill;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        paint,
      );

      final linePaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.5)
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        linePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class FourPointStarWidget extends StatelessWidget {
  final double size;
  final Color flareColor;

  const FourPointStarWidget({
    super.key,
    this.size = 28.0,
    this.flareColor = const Color(0xFFFFD500),
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Soft glowing yellow radial flare
          Container(
            width: size * 0.9,
            height: size * 0.9,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: flareColor.withValues(alpha: 0.6),
                  blurRadius: size * 0.5,
                  spreadRadius: 2,
                ),
              ],
            ),
          ),
          // 4-Pointed Star
          CustomPaint(
            size: Size(size, size),
            painter: FourPointStarPainter(color: Colors.white),
          ),
          // Inner Diamond Core
          CustomPaint(
            size: Size(size * 0.65, size * 0.65),
            painter: FourPointStarPainter(color: const Color(0xFFFFF176)),
          ),
        ],
      ),
    );
  }
}

class Cute3DGiftBoxGraphic extends StatelessWidget {
  const Cute3DGiftBoxGraphic({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 68,
      height: 64,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Floating Sparkles/Confetti
          Positioned(
            top: 2,
            left: 2,
            child: Container(
              width: 5,
              height: 5,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFFFD500),
              ),
            ),
          ),
          Positioned(
            bottom: 4,
            right: 0,
            child: Container(
              width: 4,
              height: 4,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFFF80AB),
              ),
            ),
          ),
          Positioned(
            top: 6,
            right: 4,
            child: Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF80DEEA),
              ),
            ),
          ),

          // 3D Gift Box Main Body (Pastel Cyan / Lilac)
          Positioned(
            bottom: 2,
            child: Container(
              width: 46,
              height: 38,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFB2EBF2), Color(0xFF80DEEA), Color(0xFF4DD0E1)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                // Vertical Gold Ribbon
                child: Container(
                  width: 8,
                  height: 38,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFFFFEA79), Color(0xFFFFD500), Color(0xFFFFA000)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ),
            ),
          ),

          // 3D Gift Box Lid (Pastel Pink / Peach)
          Positioned(
            top: 14,
            child: Container(
              width: 52,
              height: 16,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFCDD2), Color(0xFFFF8A80), Color(0xFFFF5252)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(6),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                // Vertical Gold Ribbon on Lid
                child: Container(
                  width: 8,
                  height: 16,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFFFFEA79), Color(0xFFFFD500), Color(0xFFFFA000)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ),
            ),
          ),

          // 3D Golden Ribbon Bow Loops on top
          Positioned(
            top: 2,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.rotate(
                  angle: -0.3,
                  child: Container(
                    width: 14,
                    height: 12,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFF9C4), Color(0xFFFFD500), Color(0xFFFFA000)],
                      ),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 0.8),
                    ),
                  ),
                ),
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFFFD500),
                  ),
                ),
                Transform.rotate(
                  angle: 0.3,
                  child: Container(
                    width: 14,
                    height: 12,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFF9C4), Color(0xFFFFD500), Color(0xFFFFA000)],
                      ),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 0.8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DiamondLatticePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.09)
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;

    const spacing = 18.0;
    for (double x = -size.height; x < size.width + size.height; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x + size.height, size.height), paint);
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class IridescentBorderPainter extends CustomPainter {
  final double radius;
  final double strokeWidth;

  IridescentBorderPainter({this.radius = 26.0, this.strokeWidth = 1.8});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final rrect = RRect.fromRectAndRadius(rect.deflate(strokeWidth / 2), Radius.circular(radius));

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = const LinearGradient(
        colors: [
          Color(0xFFFFFFFF),
          Color(0xFFFFF9C4),
          Color(0xFF80DEEA),
          Color(0xFFE1BEE7),
          Color(0xFFFFD54F),
          Color(0xFFFFFFFF),
        ],
        stops: [0.0, 0.2, 0.45, 0.7, 0.88, 1.0],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(rect);

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
