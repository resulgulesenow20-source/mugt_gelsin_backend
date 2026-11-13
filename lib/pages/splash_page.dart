import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mugut_gelsin/main.dart';
import 'package:mugut_gelsin/services/api_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/models/campaign_model.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:provider/provider.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  Timer? _safetyTimer;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    );

    _controller.forward();

    // Arka planda verileri ön yükleme (bekletme veya gecikme olmadan)
    ApiService().fetchRestaurants().catchError((e) {
      debugPrint("Pre-fetch restaurants error: $e");
      return <Restaurant>[];
    });
    ApiService().fetchCampaigns().catchError((e) {
      debugPrint("Pre-fetch campaigns error: $e");
      return <Campaign>[];
    });

    // Animasyon tamamlandıktan sonra ana sayfaya yumuşak geçiş
    _safetyTimer = Timer(const Duration(milliseconds: 2550), () {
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
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }

  @override
  void dispose() {
    _safetyTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Widget _buildWalkingLetter({
    required String char,
    required Color color,
    required double beginInterval,
    required double endInterval,
    required bool fromLeft,
    bool fromTop = false,
    double fontSize = 48,
    FontWeight fontWeight = FontWeight.w900,
    double letterSpacing = -0.5,
  }) {
    final anim = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        beginInterval.clamp(0.0, 1.0),
        endInterval.clamp(0.0, 1.0),
        curve: Curves.easeOutBack,
      ),
    );

    return AnimatedBuilder(
      animation: anim,
      builder: (context, child) {
        double dx = 0;
        double dy = 0;
        double rot = 0;

        final bool isSmall = fontSize < 35;
        final double baseDistY = isSmall ? 26.0 : 60.0;
        final double baseDistX = isSmall ? 22.0 : 45.0;

        if (fromTop) {
          dy = (1.0 - anim.value) * -baseDistY;
          dx = (1.0 - anim.value) * (isSmall ? 4.0 : 8.0);
        } else {
          dx = (1.0 - anim.value) * (fromLeft ? -baseDistX : baseDistX);
          dy = (1.0 - anim.value) * (isSmall ? 10.0 : 18.0);
          rot = (1.0 - anim.value) * (fromLeft ? -0.12 : 0.12);
        }

        final double opacity = anim.value.clamp(0.0, 1.0);
        final double scale = (0.45 + (0.55 * anim.value)).clamp(0.0, 1.15);

        return Transform.translate(
          offset: Offset(dx, dy),
          child: Transform.rotate(
            angle: rot,
            child: Transform.scale(
              scale: scale,
              child: Opacity(
                opacity: opacity,
                child: Text(
                  char,
                  style: GoogleFonts.nunito(
                    color: color,
                    fontWeight: fontWeight,
                    fontSize: fontSize,
                    height: 1.0,
                    letterSpacing: letterSpacing,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSloganLetters(BuildContext context) {
    String word1 = "seniň";
    String word2 = "üçin";
    try {
      final langProvider = Provider.of<LanguageProvider>(context, listen: false);
      if (langProvider.selectedLang == 'TR') {
        word1 = "senin";
        word2 = "için";
      }
    } catch (_) {}

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // 1. Kelime: "seniň" / "senin"
        _buildWalkingLetter(
          char: word1[0], // s
          color: Colors.white,
          beginInterval: 0.38,
          endInterval: 0.64,
          fromLeft: true,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.5,
        ),
        _buildWalkingLetter(
          char: word1[1], // e
          color: Colors.white,
          beginInterval: 0.42,
          endInterval: 0.68,
          fromLeft: false,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.5,
        ),
        _buildWalkingLetter(
          char: word1[2], // n
          color: Colors.white,
          beginInterval: 0.46,
          endInterval: 0.72,
          fromLeft: true,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.5,
        ),
        _buildWalkingLetter(
          char: word1[3], // i
          color: Colors.white,
          beginInterval: 0.50,
          endInterval: 0.76,
          fromLeft: false,
          fromTop: true,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.5,
        ),
        _buildWalkingLetter(
          char: word1[4], // ň / n
          color: Colors.white,
          beginInterval: 0.54,
          endInterval: 0.80,
          fromLeft: false,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.5,
        ),

        const SizedBox(width: 8),

        // 2. Kelime: "üçin" / "için"
        _buildWalkingLetter(
          char: word2[0], // ü / i
          color: Colors.white,
          beginInterval: 0.58,
          endInterval: 0.84,
          fromLeft: true,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.5,
        ),
        _buildWalkingLetter(
          char: word2[1], // ç
          color: Colors.white,
          beginInterval: 0.62,
          endInterval: 0.88,
          fromLeft: false,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.5,
        ),
        _buildWalkingLetter(
          char: word2[2], // i
          color: Colors.white,
          beginInterval: 0.66,
          endInterval: 0.92,
          fromLeft: false,
          fromTop: true,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.5,
        ),
        _buildWalkingLetter(
          char: word2[3], // n
          color: Colors.white,
          beginInterval: 0.70,
          endInterval: 0.96,
          fromLeft: true,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.5,
        ),
      ],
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
        backgroundColor: const Color(0xFF531ABF),
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF531ABF),
                Color(0xFF3B1488),
                Color(0xFF240954),
              ],
              stops: [0.0, 0.55, 1.0],
            ),
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // 1. Üstte: Orijinal Yürüyen 'gelsin' Harfleri (Sarı)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _buildWalkingLetter(
                      char: "g",
                      color: const Color(0xFFFFD500),
                      beginInterval: 0.05,
                      endInterval: 0.35,
                      fromLeft: true,
                    ),
                    _buildWalkingLetter(
                      char: "e",
                      color: const Color(0xFFFFD500),
                      beginInterval: 0.11,
                      endInterval: 0.41,
                      fromLeft: false,
                    ),
                    _buildWalkingLetter(
                      char: "l",
                      color: const Color(0xFFFFD500),
                      beginInterval: 0.17,
                      endInterval: 0.47,
                      fromLeft: true,
                    ),
                    _buildWalkingLetter(
                      char: "s",
                      color: const Color(0xFFFFD500),
                      beginInterval: 0.23,
                      endInterval: 0.53,
                      fromLeft: false,
                      fromTop: true,
                    ),
                    _buildWalkingLetter(
                      char: "i",
                      color: const Color(0xFFFFD500),
                      beginInterval: 0.29,
                      endInterval: 0.59,
                      fromLeft: false,
                    ),
                    _buildWalkingLetter(
                      char: "n",
                      color: const Color(0xFFFFD500),
                      beginInterval: 0.35,
                      endInterval: 0.65,
                      fromLeft: true,
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // 2. Altında: Yürüyen Harflerle 'seniň üçin'
                _buildSloganLetters(context),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
