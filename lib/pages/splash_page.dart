import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/main.dart';
import 'package:mugut_gelsin/services/alert_service.dart';
import 'package:mugut_gelsin/services/api_service.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/models/campaign_model.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  Timer? _safetyTimer;
  bool _navigated = false;
  bool _assetsPrecached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_assetsPrecached) return;
    _assetsPrecached = true;
    final List<ImageProvider> imagesToCache = [
      ResizeImage(const AssetImage('assets/images/clean_hd_market.png'), width: 480),
      ResizeImage(const AssetImage('assets/images/clean_hd_food.png'), width: 480),
      ResizeImage(const AssetImage('assets/images/clean_hd_su.png'), width: 480),
      ResizeImage(const AssetImage('assets/images/clean_hd_taxi.png'), width: 480),
      ResizeImage(const AssetImage('assets/images/lucky_wheel_3d_hd.png'), width: 420),
      const AssetImage('assets/images/nav_g_purple_button.png'),
    ];
    for (final provider in imagesToCache) {
      precacheImage(provider, context).catchError((_) {});
    }
  }

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1850),
    );
    _controller.forward();

    // Arka plan veri ön yüklemesini beklemeden başlat
    ApiService().fetchRestaurants().catchError((e) {
      debugPrint("Pre-fetch restaurants error: $e");
      return <Restaurant>[];
    });
    ApiService().fetchCampaigns().catchError((e) {
      debugPrint("Pre-fetch campaigns error: $e");
      return <Campaign>[];
    });

    // Web'de açılış animasyonu biter bitmez bekletmeden ana sayfaya geç
    final int waitMs = kIsWeb
        ? AlertService.getSplashRemainingMs().clamp(40, 2160)
        : 2050;
    _safetyTimer = Timer(Duration(milliseconds: waitMs), () {
      _navigateToMain();
    });
  }

  void _navigateToMain() {
    if (_navigated || !mounted) return;
    _navigated = true;
    _safetyTimer?.cancel();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const AuthWrapper(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 180),
      ),
    );
    if (kIsWeb) {
      Future.delayed(const Duration(milliseconds: 240), () {
        AlertService.finishWebSplash();
      });
    }
  }

  @override
  void dispose() {
    _safetyTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Widget _buildStaggeredLetters({
    required List<String> chars,
    required List<List<double>> spec,
    required TextStyle style,
    required EdgeInsetsGeometry padding,
    double spaceWidth = 10.0,
    int? fullFadeIndex,
  }) {
    return Padding(
      padding: padding,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: List.generate(chars.length, (i) {
          if (chars[i] == ' ') {
            return SizedBox(width: spaceWidth);
          }
          final row = spec[i];
          final letterAnim = CurvedAnimation(
            parent: _controller,
            curve: Interval(row[0], row[1], curve: Curves.easeOutQuart),
          );
          return AnimatedBuilder(
            animation: letterAnim,
            builder: (context, child) {
              final double v = letterAnim.value.clamp(0.0, 1.0);
              final double inv = 1.0 - v;
              final double dx = row[2] * inv;
              final double dy = row[3] * inv;
              final double scale = row[4] + (1.0 - row[4]) * v;
              final double opacity =
                  (i == fullFadeIndex ? v : (v * 1.35)).clamp(0.0, 1.0);
              return Transform.translate(
                offset: Offset(dx, dy),
                child: Transform.scale(
                  scale: scale,
                  child: Opacity(opacity: opacity, child: child),
                ),
              );
            },
            child: Text(chars[i], style: style),
          );
        }),
      ),
    );
  }

  Widget _buildCenterLogo() {
    const List<String> chars = ['g', 'e', 'l', 's', 'i', 'n'];
    const List<List<double>> spec = [
      [0.16, 0.45, -22.0, 10.0, 0.84], // g
      [0.23, 0.53, 44.0, 2.0, 0.82],   // e
      [0.30, 0.59, -16.0, 10.0, 0.82], // l
      [0.36, 0.68, -2.0, -58.0, 0.76], // s
      [0.43, 0.73, 46.0, 4.0, 0.82],   // i
      [0.50, 0.80, -14.0, 16.0, 0.82], // n
    ];
    return _buildStaggeredLetters(
      chars: chars,
      spec: spec,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      fullFadeIndex: 3,
      style: GoogleFonts.nunito(
        color: const Color(0xFFFFD000),
        fontWeight: FontWeight.w900,
        fontSize: 62,
        height: 1.18,
        shadows: [
          Shadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomSlogan() {
    const List<String> chars = ['S', 'e', 'n', 'i', 'ň', ' ', 'ü', 'ç', 'i', 'n'];
    const List<List<double>> spec = [
      [0.48, 0.72, -16.0, 8.0, 0.84],  // S
      [0.51, 0.75, 20.0, 2.0, 0.84],   // e
      [0.54, 0.78, -10.0, 8.0, 0.84],  // n
      [0.57, 0.81, 0.0, -24.0, 0.80],  // i
      [0.60, 0.84, 22.0, 4.0, 0.84],   // ň
      [0.0, 0.0, 0.0, 0.0, 1.0],       // space
      [0.63, 0.87, -12.0, 12.0, 0.84], // ü
      [0.66, 0.90, 18.0, -18.0, 0.82], // ç
      [0.69, 0.93, -10.0, 10.0, 0.84], // i
      [0.72, 0.96, 16.0, 8.0, 0.84],   // n
    ];
    return _buildStaggeredLetters(
      chars: chars,
      spec: spec,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      style: GoogleFonts.dancingScript(
        color: Colors.white.withValues(alpha: 0.96),
        fontWeight: FontWeight.w600,
        fontSize: 38,
        height: 1.25,
        shadows: [
          Shadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: kIsWeb ? Colors.transparent : const Color(0xFF2F1076),
        body: kIsWeb
            ? const SizedBox.expand()
            : Container(
                width: double.infinity,
                height: double.infinity,
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0.0, -0.12),
                    radius: 0.95,
                    colors: [
                      Color(0xFF4B1CB5),
                      Color(0xFF3A158E),
                      Color(0xFF2F1076),
                    ],
                    stops: [0.0, 0.56, 1.0],
                  ),
                ),
                child: Stack(
                  children: [
                    const Positioned.fill(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: _SplashLinePatternPainter(),
                        ),
                      ),
                    ),
                    Center(
                      child: _buildCenterLogo(),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 20,
                      child: SafeArea(
                        top: false,
                        child: _buildBottomSlogan(),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _SplashLinePatternPainter extends CustomPainter {
  const _SplashLinePatternPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const double tileW = 270.0;
    const double tileH = 180.0;
    const double iconScale = 1.18;
    const double degToRad = 3.141592653589793 / 180.0;

    final iconPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final accentPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.35
      ..strokeCap = StrokeCap.round;

    final int cols = (size.width / tileW).ceil() + 1;
    final int rows = (size.height / tileH).ceil() + 1;

    for (int r = 0; r < rows; r++) {
      final double ty = r * tileH;
      for (int c = 0; c < cols; c++) {
        final double tx = c * tileW;

        _drawTileIcon(canvas, tx + 45.0, ty + 44.0, -10.0 * degToRad, iconScale, () => _drawMarketCart(canvas, iconPaint));
        _drawTileIcon(canvas, tx + 135.0, ty + 44.0, 8.0 * degToRad, iconScale, () => _drawFoodBurger(canvas, iconPaint));
        _drawTileIcon(canvas, tx + 225.0, ty + 44.0, -8.0 * degToRad, iconScale, () => _drawWaterBottle19L(canvas, iconPaint));

        _drawTileIcon(canvas, tx + 68.0, ty + 134.0, -9.0 * degToRad, iconScale, () => _drawTaxiCar(canvas, iconPaint));
        _drawTileIcon(canvas, tx + 158.0, ty + 134.0, 10.0 * degToRad, iconScale, () => _drawPizzaSlice(canvas, iconPaint));
        _drawTileIcon(canvas, tx + 246.0, ty + 134.0, 7.0 * degToRad, iconScale, () => _drawWaterDrop(canvas, iconPaint));

        canvas.drawLine(Offset(tx + 86.0, ty + 88.0), Offset(tx + 94.0, ty + 88.0), accentPaint);
        canvas.drawLine(Offset(tx + 90.0, ty + 84.0), Offset(tx + 90.0, ty + 92.0), accentPaint);
        canvas.drawCircle(Offset(tx + 180.0, ty + 90.0), 2.1, accentPaint);
        canvas.drawLine(Offset(tx + 252.0, ty + 86.0), Offset(tx + 258.0, ty + 86.0), accentPaint);
        canvas.drawLine(Offset(tx + 255.0, ty + 83.0), Offset(tx + 255.0, ty + 89.0), accentPaint);
      }
    }
  }

  void _drawTileIcon(
    Canvas canvas,
    double cx,
    double cy,
    double radians,
    double scale,
    VoidCallback drawer,
  ) {
    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(scale);
    canvas.rotate(radians);
    drawer();
    canvas.restore();
  }

  void _drawMarketCart(Canvas canvas, Paint paint) {
    final frame = Path()
      ..moveTo(-12.5, -8.5)
      ..lineTo(-8.5, -8.5)
      ..lineTo(-5.0, 4.5)
      ..lineTo(9.0, 4.5)
      ..lineTo(12.0, -4.0)
      ..lineTo(-7.2, -4.0);
    canvas.drawPath(frame, paint);
    canvas.drawLine(const Offset(-6.2, 0.2), const Offset(10.6, 0.2), paint);
    canvas.drawLine(const Offset(-1.8, -4.0), const Offset(-1.2, 4.5), paint);
    canvas.drawLine(const Offset(3.8, -4.0), const Offset(3.4, 4.5), paint);
    canvas.drawCircle(const Offset(-4.0, 8.6), 2.1, paint);
    canvas.drawCircle(const Offset(7.2, 8.6), 2.1, paint);
  }

  void _drawFoodBurger(Canvas canvas, Paint paint) {
    final topBun = Path()
      ..moveTo(-11.0, -2.5)
      ..quadraticBezierTo(-11.0, -11.0, 0, -11.0)
      ..quadraticBezierTo(11.0, -11.0, 11.0, -2.5)
      ..close();
    canvas.drawPath(topBun, paint);
    canvas.drawCircle(const Offset(-3.8, -6.8), 0.7, paint);
    canvas.drawCircle(const Offset(0.5, -8.0), 0.7, paint);
    canvas.drawCircle(const Offset(4.2, -6.4), 0.7, paint);
    final lettuce = Path()
      ..moveTo(-11.5, 0.5)
      ..quadraticBezierTo(-7.5, 2.6, -3.8, 0.5)
      ..quadraticBezierTo(0, -1.6, 3.8, 0.5)
      ..quadraticBezierTo(7.5, 2.6, 11.5, 0.5);
    canvas.drawPath(lettuce, paint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-10.8, 2.8, 21.6, 3.4),
        const Radius.circular(1.7),
      ),
      paint,
    );
    final bottomBun = Path()
      ..moveTo(-10.0, 7.6)
      ..lineTo(10.0, 7.6)
      ..quadraticBezierTo(10.0, 11.2, 6.0, 11.2)
      ..lineTo(-6.0, 11.2)
      ..quadraticBezierTo(-10.0, 11.2, -10.0, 7.6);
    canvas.drawPath(bottomBun, paint);
  }

  void _drawPizzaSlice(Canvas canvas, Paint paint) {
    final slice = Path()
      ..moveTo(-9.0, -7.5)
      ..quadraticBezierTo(0, -11.5, 9.5, -7.5)
      ..lineTo(0.2, 11.5)
      ..close();
    canvas.drawPath(slice, paint);
    final crust = Path()
      ..moveTo(-7.6, -5.0)
      ..quadraticBezierTo(0, -8.2, 8.0, -5.0);
    canvas.drawPath(crust, paint);
    canvas.drawCircle(const Offset(-2.2, -2.0), 1.6, paint);
    canvas.drawCircle(const Offset(2.8, -1.5), 1.5, paint);
    canvas.drawCircle(const Offset(0.0, 3.8), 1.6, paint);
  }

  void _drawWaterBottle19L(Canvas canvas, Paint paint) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-3.0, -12.0, 6.0, 2.8),
        const Radius.circular(1.0),
      ),
      paint,
    );
    final jug = Path()
      ..moveTo(-3.2, -9.2)
      ..lineTo(-7.5, -4.5)
      ..lineTo(-7.5, 9.5)
      ..quadraticBezierTo(-7.5, 11.5, -5.5, 11.5)
      ..lineTo(5.5, 11.5)
      ..quadraticBezierTo(7.5, 11.5, 7.5, 9.5)
      ..lineTo(7.5, -4.5)
      ..lineTo(3.2, -9.2);
    canvas.drawPath(jug, paint);
    canvas.drawLine(const Offset(-7.2, -0.5), const Offset(7.2, -0.5), paint);
    final wave = Path()
      ..moveTo(-7.2, 4.8)
      ..quadraticBezierTo(-3.6, 2.8, 0, 4.8)
      ..quadraticBezierTo(3.6, 6.8, 7.2, 4.8);
    canvas.drawPath(wave, paint);
  }

  void _drawWaterDrop(Canvas canvas, Paint paint) {
    final drop = Path()
      ..moveTo(0, -11.5)
      ..cubicTo(6.8, -3.2, 8.8, 1.2, 8.8, 4.2)
      ..arcToPoint(const Offset(-8.8, 4.2), radius: const Radius.circular(8.8))
      ..cubicTo(-8.8, 1.2, -6.8, -3.2, 0, -11.5)
      ..close();
    canvas.drawPath(drop, paint);
    final shine = Path()
      ..moveTo(-4.4, 2.4)
      ..quadraticBezierTo(-4.4, 6.8, -1.0, 7.8);
    canvas.drawPath(shine, paint);
    final ripple = Path()
      ..moveTo(-10.5, 10.8)
      ..quadraticBezierTo(0, 13.5, 10.5, 10.8);
    canvas.drawPath(ripple, paint);
  }

  void _drawTaxiCar(Canvas canvas, Paint paint) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-3.6, -10.8, 7.2, 3.4),
        const Radius.circular(1.2),
      ),
      paint,
    );
    final body = Path()
      ..moveTo(-8.2, -1.6)
      ..lineTo(-5.5, -7.4)
      ..lineTo(5.5, -7.4)
      ..lineTo(8.2, -1.6)
      ..lineTo(11.6, -1.6)
      ..quadraticBezierTo(13.0, -1.6, 13.0, 0.0)
      ..lineTo(13.0, 5.2)
      ..lineTo(-13.0, 5.2)
      ..lineTo(-13.0, 0.0)
      ..quadraticBezierTo(-13.0, -1.6, -11.6, -1.6)
      ..close();
    canvas.drawPath(body, paint);
    canvas.drawLine(const Offset(0, -7.4), const Offset(0, -1.6), paint);
    canvas.drawLine(const Offset(-8.2, -1.6), const Offset(8.2, -1.6), paint);
    canvas.drawCircle(const Offset(-7.2, 7.8), 2.4, paint);
    canvas.drawCircle(const Offset(7.2, 7.8), 2.4, paint);
  }

  @override
  bool shouldRepaint(covariant _SplashLinePatternPainter oldDelegate) => false;
}
