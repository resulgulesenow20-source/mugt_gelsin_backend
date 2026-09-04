import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AnimatedCartMascot extends StatefulWidget {
  final double size;

  const AnimatedCartMascot({super.key, this.size = 240});

  @override
  State<AnimatedCartMascot> createState() => _AnimatedCartMascotState();
}

class _AnimatedCartMascotState extends State<AnimatedCartMascot>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _floatAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _floatAnimation = Tween<double>(begin: -8.0, end: 8.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine),
    );

    _scaleAnimation = Tween<double>(begin: 0.97, end: 1.03).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _pulseAnimation = Tween<double>(begin: 0.15, end: 0.4).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // 1. Soft pulsing glow circles behind
              Container(
                width: widget.size * 0.9,
                height: widget.size * 0.9,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF2B0F6B).withValues(alpha: _pulseAnimation.value),
                      const Color(0xFFFFD500).withValues(alpha: 0.08 * _pulseAnimation.value),
                      Colors.transparent,
                    ],
                    stops: const [0.2, 0.6, 1.0],
                  ),
                ),
              ),

              // 2. Floating Sparkle / Food Elements
              _buildFloatingItem(
                top: 15 + _floatAnimation.value * 0.5,
                left: 20 - _floatAnimation.value * 0.3,
                text: "✨",
                size: 20,
              ),
              _buildFloatingItem(
                top: 30 - _floatAnimation.value * 0.6,
                right: 25 + _floatAnimation.value * 0.4,
                text: "🍔",
                size: 24,
              ),
              _buildFloatingItem(
                bottom: 35 + _floatAnimation.value * 0.5,
                left: 15 + _floatAnimation.value * 0.3,
                text: "🍟",
                size: 22,
              ),
              _buildFloatingItem(
                bottom: 25 - _floatAnimation.value * 0.4,
                right: 20 - _floatAnimation.value * 0.5,
                text: "🛵",
                size: 24,
              ),
              _buildFloatingItem(
                top: 5 + _floatAnimation.value * 0.8,
                right: widget.size * 0.45,
                text: "💛",
                size: 16,
              ),

              // 3. Floating Animated Mascot Sticker
              Transform.translate(
                offset: Offset(0, _floatAnimation.value),
                child: Transform.scale(
                  scale: _scaleAnimation.value,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2B0F6B), // Deep Mugt Gelsin Purple
                      borderRadius: BorderRadius.circular(44),
                      border: Border.all(color: Colors.white, width: 3.5),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF2B0F6B).withValues(alpha: 0.35),
                          blurRadius: 22,
                          offset: const Offset(0, 10),
                        ),
                        BoxShadow(
                          color: const Color(0xFFFFD500).withValues(alpha: 0.25),
                          blurRadius: 15,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Burger Mascot Graphic with Large 'M'
                        SizedBox(
                          width: 86,
                          height: 70,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Burger Layers
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Top Bun
                                  Container(
                                    width: 74,
                                    height: 24,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFFFC107), // Golden Bun
                                      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                      children: [
                                        _buildSesameSeed(),
                                        _buildSesameSeed(),
                                        _buildSesameSeed(),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 2.5),
                                  // Green Lettuce Layer
                                  Container(
                                    width: 80,
                                    height: 5.5,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF4CAF50),
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                  ),
                                  const SizedBox(height: 2.5),
                                  // Red Tomato Layer
                                  Container(
                                    width: 76,
                                    height: 5.5,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE53935),
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                  ),
                                  const SizedBox(height: 2.5),
                                  // Bottom Bun
                                  Container(
                                    width: 74,
                                    height: 14,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFFFC107),
                                      borderRadius: BorderRadius.vertical(bottom: Radius.circular(10)),
                                    ),
                                  ),
                                ],
                              ),

                              // Big Bold Yellow 'M' Mascot Mark
                              Positioned(
                                top: 2,
                                child: Text(
                                  "M",
                                  style: GoogleFonts.sniglet(
                                    fontSize: 52,
                                    fontWeight: FontWeight.w900,
                                    color: const Color(0xFFFFC107),
                                    shadows: [
                                      const Shadow(
                                        color: Color(0xFF2B0F6B),
                                        offset: Offset(0, 2),
                                        blurRadius: 4,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 6),

                        // "Mugt Gelsin" Sticker Text
                        Text(
                          "Mugt",
                          style: GoogleFonts.sniglet(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFFFFC107),
                            height: 0.95,
                            letterSpacing: -0.5,
                          ),
                        ),
                        Text(
                          "Gelsin",
                          style: GoogleFonts.sniglet(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFFFFC107),
                            height: 0.95,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSesameSeed() {
    return Container(
      width: 3.5,
      height: 3.5,
      decoration: const BoxDecoration(
        color: Color(0xFF2B0F6B),
        shape: BoxShape.circle,
      ),
    );
  }

  Widget _buildFloatingItem({
    double? top,
    double? bottom,
    double? left,
    double? right,
    required String text,
    required double size,
  }) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: IgnorePointer(
        child: Text(
          text,
          style: TextStyle(fontSize: size),
        ),
      ),
    );
  }
}
