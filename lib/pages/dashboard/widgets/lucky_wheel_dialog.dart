import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';

class LuckyWheelDialog extends StatefulWidget {
  const LuckyWheelDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => const LuckyWheelDialog(),
    );
  }

  @override
  State<LuckyWheelDialog> createState() => _LuckyWheelDialogState();
}

class _LuckyWheelDialogState extends State<LuckyWheelDialog> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  double _startAngle = 0;
  double _targetAngle = 0;
  bool _isSpinning = false;
  String? _wonPrize;

  List<WheelItem> _getItems(bool isRu) {
    if (isRu) {
      return [
        WheelItem(title: "15 TMT", subtitle: "Купон", color: const Color(0xFFFFD500), textColor: const Color(0xFF2B0F6B), icon: Icons.card_giftcard),
        WheelItem(title: "Бесплатно", subtitle: "Кола", color: const Color(0xFFE53935), textColor: Colors.white, icon: Icons.local_drink),
        WheelItem(title: "%20", subtitle: "Скидка", color: const Color(0xFF2B0F6B), textColor: Colors.white, icon: Icons.percent),
        WheelItem(title: "Бесплатно", subtitle: "Доставка", color: const Color(0xFF00B4D8), textColor: Colors.white, icon: Icons.delivery_dining),
        WheelItem(title: "10 TMT", subtitle: "Баланс", color: const Color(0xFF2EC4B6), textColor: Colors.white, icon: Icons.account_balance_wallet),
        WheelItem(title: "5 TMT", subtitle: "Подарок", color: const Color(0xFFFF9F1C), textColor: Colors.white, icon: Icons.stars),
      ];
    }
    return [
      WheelItem(title: "15 TMT", subtitle: "Kupon", color: const Color(0xFFFFD500), textColor: const Color(0xFF2B0F6B), icon: Icons.card_giftcard),
      WheelItem(title: "Mugt", subtitle: "Kola", color: const Color(0xFFE53935), textColor: Colors.white, icon: Icons.local_drink),
      WheelItem(title: "%20", subtitle: "Arzanladyş", color: const Color(0xFF2B0F6B), textColor: Colors.white, icon: Icons.percent),
      WheelItem(title: "Mugt", subtitle: "Eltip bermek", color: const Color(0xFF00B4D8), textColor: Colors.white, icon: Icons.delivery_dining),
      WheelItem(title: "10 TMT", subtitle: "Balans", color: const Color(0xFF2EC4B6), textColor: Colors.white, icon: Icons.account_balance_wallet),
      WheelItem(title: "5 TMT", subtitle: "Sowgat", color: const Color(0xFFFF9F1C), textColor: Colors.white, icon: Icons.stars),
    ];
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );

    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() {
          _isSpinning = false;
          final isRu = Provider.of<LanguageProvider>(context, listen: false).selectedLang == 'RU';
          _calculateResult(isRu);
        });
      }
    });
  }

  void _spin() {
    if (_isSpinning) return;

    setState(() {
      _isSpinning = true;
      _wonPrize = null;
      _startAngle = _targetAngle % (2 * pi);
      
      // Rotate 5 to 8 full spins + random offset
      final random = Random();
      final extraRounds = 5 + random.nextInt(4);
      final randomSegment = random.nextDouble() * 2 * pi;
      _targetAngle = _startAngle + (extraRounds * 2 * pi) + randomSegment;
    });

    _controller.reset();
    _controller.forward();
  }

  void _calculateResult(bool isRu) {
    final items = _getItems(isRu);
    final normalized = (2 * pi - (_targetAngle % (2 * pi))) % (2 * pi);
    final segmentAngle = (2 * pi) / items.length;
    final index = (normalized / segmentAngle).floor() % items.length;
    _wonPrize = "${items[index].title} ${items[index].subtitle}";
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2B0F6B).withValues(alpha: 0.2),
              blurRadius: 25,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFD500).withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.stars_rounded, color: Color(0xFF2B0F6B), size: 24),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      lang.get('lucky_wheel_title'),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                        color: Color(0xFF2B0F6B),
                      ),
                    ),
                  ],
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              lang.get('lucky_wheel_desc'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 20),

            // Animated Wheel
            Stack(
              alignment: Alignment.center,
              children: [
                // Glowing outer rim
                Container(
                  width: 250,
                  height: 250,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const RadialGradient(
                      colors: [Color(0xFF2B0F6B), Color(0xFF190647)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFFD500).withValues(alpha: 0.35),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),

                // Spinning canvas
                AnimatedBuilder(
                  animation: _animation,
                  builder: (context, child) {
                    final currentAngle = _startAngle + (_targetAngle - _startAngle) * _animation.value;
                    return Transform.rotate(
                      angle: currentAngle,
                      child: CustomPaint(
                        size: const Size(230, 230),
                        painter: WheelPainter(items: _getItems(lang.selectedLang == 'RU')),
                      ),
                    );
                  },
                ),

                // Center Pin & Spin Button
                GestureDetector(
                  onTap: _spin,
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFFFD500),
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        _isSpinning ? "..." : (lang.selectedLang == 'RU' ? "КРУТИТЬ" : "AÝLA"),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                          color: Color(0xFF2B0F6B),
                        ),
                      ),
                    ),
                  ),
                ),

                // Top Pointer Indicator
                Positioned(
                  top: 0,
                  child: CustomPaint(
                    size: const Size(20, 22),
                    painter: PointerPainter(),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Win Celebration Card or Spin Action Button
            if (_wonPrize != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2B0F6B), Color(0xFF4A159D)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Text(
                      lang.selectedLang == 'RU' ? "🎉 ПОЗДРАВЛЯЕМ! 🎉" : "🎉 GUTLAÝARYS! 🎉", 
                      style: const TextStyle(color: Color(0xFFFFD500), fontWeight: FontWeight.w900, fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _wonPrize!,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      lang.selectedLang == 'RU' ? "Купон добавлен в ваш аккаунт!" : "Kuponyňyz hasabyňyza goşuldy!", 
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isSpinning ? null : _spin,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFD500),
                  foregroundColor: const Color(0xFF2B0F6B),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  _isSpinning ? (lang.selectedLang == 'RU' ? "Вращается..." : "Aýlanýar...") : lang.get('spin_now'),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WheelItem {
  final String title;
  final String subtitle;
  final Color color;
  final Color textColor;
  final IconData icon;

  WheelItem({
    required this.title,
    required this.subtitle,
    required this.color,
    required this.textColor,
    required this.icon,
  });
}

class WheelPainter extends CustomPainter {
  final List<WheelItem> items;

  WheelPainter({required this.items});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final sweepAngle = (2 * pi) / items.length;

    for (int i = 0; i < items.length; i++) {
      final startAngle = i * sweepAngle;
      final paint = Paint()
        ..color = items[i].color
        ..style = PaintingStyle.fill;

      // Draw slice
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        paint,
      );

      // Draw slice outline
      final borderPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        borderPaint,
      );

      // Draw text
      canvas.save();
      final textAngle = startAngle + (sweepAngle / 2);
      canvas.translate(center.dx, center.dy);
      canvas.rotate(textAngle);

      final textSpan = TextSpan(
        text: "${items[i].title}\n${items[i].subtitle}",
        style: TextStyle(
          color: items[i].textColor,
          fontSize: 11,
          fontWeight: FontWeight.w900,
          fontFamily: 'Inter',
          height: 1.1,
        ),
      );
      final textPainter = TextPainter(
        text: textSpan,
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();

      textPainter.paint(
        canvas,
        Offset(radius * 0.45, -textPainter.height / 2),
      );

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class PointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFFFD500)
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(size.width / 2, size.height)
      ..lineTo(0, 0)
      ..lineTo(size.width, 0)
      ..close();

    canvas.drawPath(path, paint);

    final borderPaint = Paint()
      ..color = const Color(0xFF2B0F6B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
