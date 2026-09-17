import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mugut_gelsin/main.dart';
import 'package:mugut_gelsin/services/api_service.dart';
import 'package:google_fonts/google_fonts.dart';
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

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _controller.forward();

    // Start background data loading without blocking navigation
    ApiService().fetchRestaurants().catchError((e) {
      debugPrint("Pre-fetch restaurants error: $e");
      return <Restaurant>[];
    });
    ApiService().fetchCampaigns().catchError((e) {
      debugPrint("Pre-fetch campaigns error: $e");
      return <Campaign>[];
    });

    // Smooth navigation after graceful animation (2.8s)
    _safetyTimer = Timer(const Duration(milliseconds: 2800), () {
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
        transitionDuration: const Duration(milliseconds: 400),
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
  }) {
    final anim = CurvedAnimation(
      parent: _controller,
      curve: Interval(beginInterval, endInterval, curve: Curves.easeOutBack),
    );

    return AnimatedBuilder(
      animation: anim,
      builder: (context, child) {
        double dx = 0;
        double dy = 0;
        double rot = 0;

        if (fromTop) {
          dy = (1.0 - anim.value) * -60.0;
          dx = (1.0 - anim.value) * 10.0;
        } else {
          dx = (1.0 - anim.value) * (fromLeft ? -50.0 : 50.0);
          dy = (1.0 - anim.value) * 20.0;
          rot = (1.0 - anim.value) * (fromLeft ? -0.15 : 0.15);
        }

        final double opacity = anim.value.clamp(0.0, 1.0);
        final double scale = (0.4 + (0.6 * anim.value)).clamp(0.0, 1.15);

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
                    fontWeight: FontWeight.w900,
                    fontSize: 42,
                    height: 0.9,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF2B0F6B),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Unified Brand Logo: "gelsin" on Purple Background
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _buildWalkingLetter(
                  char: "g",
                  color: const Color(0xFFFFD500),
                  beginInterval: 0.10,
                  endInterval: 0.45,
                  fromLeft: true,
                ),
                _buildWalkingLetter(
                  char: "e",
                  color: const Color(0xFFFFD500),
                  beginInterval: 0.20,
                  endInterval: 0.55,
                  fromLeft: false,
                ),
                _buildWalkingLetter(
                  char: "l",
                  color: const Color(0xFFFFD500),
                  beginInterval: 0.30,
                  endInterval: 0.65,
                  fromLeft: true,
                ),
                _buildWalkingLetter(
                  char: "s",
                  color: const Color(0xFFFFD500),
                  beginInterval: 0.40,
                  endInterval: 0.75,
                  fromLeft: false,
                  fromTop: true,
                ),
                _buildWalkingLetter(
                  char: "i",
                  color: const Color(0xFFFFD500),
                  beginInterval: 0.50,
                  endInterval: 0.85,
                  fromLeft: false,
                ),
                _buildWalkingLetter(
                  char: "n",
                  color: const Color(0xFFFFD500),
                  beginInterval: 0.60,
                  endInterval: 0.95,
                  fromLeft: true,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
