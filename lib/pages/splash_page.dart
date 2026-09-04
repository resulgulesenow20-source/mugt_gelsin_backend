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
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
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

    // Seamless navigation right after animation completes (2.4s)
    _safetyTimer = Timer(const Duration(milliseconds: 2500), () {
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
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: SystemUiOverlay.values);
    super.dispose();
  }

  Widget _buildDash(double beginInterval, double endInterval, double width) {
    final anim = CurvedAnimation(
      parent: _controller,
      curve: Interval(beginInterval, endInterval, curve: Curves.easeOutBack),
    );

    return AnimatedBuilder(
      animation: anim,
      builder: (context, child) {
        final double offsetX = (1.0 - anim.value) * -60.0;
        final double opacity = anim.value.clamp(0.0, 1.0);
        return Transform.translate(
          offset: Offset(offsetX, 0),
          child: Opacity(
            opacity: opacity,
            child: Container(
              width: width,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFFFC824),
                borderRadius: BorderRadius.circular(3),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFFC824).withValues(alpha: 0.4),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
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
      curve: Interval(beginInterval, endInterval, curve: Curves.elasticOut),
    );

    return AnimatedBuilder(
      animation: anim,
      builder: (context, child) {
        double dx = 0;
        double dy = 0;
        double rot = 0;

        if (fromTop) {
          dy = (1.0 - anim.value) * -70.0;
          dx = (1.0 - anim.value) * 10.0;
        } else {
          dx = (1.0 - anim.value) * (fromLeft ? -60.0 : 60.0);
          dy = (1.0 - anim.value) * 25.0;
          rot = (1.0 - anim.value) * (fromLeft ? -0.2 : 0.2);
        }

        final double opacity = anim.value.clamp(0.0, 1.0);
        final double scale = (0.3 + (0.7 * anim.value)).clamp(0.0, 1.2);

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
                    fontSize: 38,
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

  Widget _buildBigM() {
    final anim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.18, 0.58, curve: Curves.elasticOut),
    );

    return AnimatedBuilder(
      animation: anim,
      builder: (context, child) {
        final double dx = (1.0 - anim.value) * 70.0;
        final double dy = (1.0 - anim.value) * -50.0;
        final double opacity = anim.value.clamp(0.0, 1.0);
        final double scale = (0.2 + (0.8 * anim.value)).clamp(0.0, 1.15);

        return Transform.translate(
          offset: Offset(dx, dy),
          child: Transform.scale(
            scale: scale,
            child: Opacity(
              opacity: opacity,
              child: Text(
                "m",
                style: GoogleFonts.nunito(
                  color: const Color(0xFF6BCC5E),
                  fontWeight: FontWeight.w900,
                  fontSize: 62,
                  height: 0.9,
                  letterSpacing: -2.0,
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
            // Top part: 3 Dashes + Big "m"
            Transform.translate(
              offset: const Offset(-8.0, 0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8.0, top: 14.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _buildDash(0.00, 0.32, 16),
                        const SizedBox(height: 5),
                        _buildDash(0.08, 0.40, 11),
                        const SizedBox(height: 5),
                        _buildDash(0.16, 0.48, 22),
                      ],
                    ),
                  ),
                  _buildBigM(),
                ],
              ),
            ),

            const SizedBox(height: 2),

            // Bottom part: Walking letters "g - e - l - s - i - n"
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _buildWalkingLetter(
                  char: "g",
                  color: const Color(0xFF6BCC5E),
                  beginInterval: 0.32,
                  endInterval: 0.62,
                  fromLeft: true,
                ),
                _buildWalkingLetter(
                  char: "e",
                  color: const Color(0xFF6BCC5E),
                  beginInterval: 0.40,
                  endInterval: 0.70,
                  fromLeft: false,
                ),
                _buildWalkingLetter(
                  char: "l",
                  color: const Color(0xFF6BCC5E),
                  beginInterval: 0.48,
                  endInterval: 0.78,
                  fromLeft: true,
                ),
                _buildWalkingLetter(
                  char: "s",
                  color: const Color(0xFFFFC824),
                  beginInterval: 0.56,
                  endInterval: 0.86,
                  fromLeft: false,
                  fromTop: true, // Special playful drop for the yellow 's'!
                ),
                _buildWalkingLetter(
                  char: "i",
                  color: const Color(0xFF6BCC5E),
                  beginInterval: 0.64,
                  endInterval: 0.92,
                  fromLeft: false,
                ),
                _buildWalkingLetter(
                  char: "n",
                  color: const Color(0xFF6BCC5E),
                  beginInterval: 0.72,
                  endInterval: 0.98,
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
