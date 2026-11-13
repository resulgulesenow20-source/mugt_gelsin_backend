import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/lucky_reward_provider.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';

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
  int _targetIndex = 0;

  List<WheelItem> _getItems(bool isRu) {
    if (isRu) {
      return [
        WheelItem(title: "100 TMT", subtitle: "Купон", color: const Color(0xFFFFD500), textColor: const Color(0xFF240B56), icon: Icons.card_giftcard),
        WheelItem(title: "Indiki", subtitle: "sapar", color: const Color(0xFF33146E), textColor: Colors.white, icon: Icons.replay_rounded, isPass: true),
        WheelItem(title: "0.5 Pepsi", subtitle: "Бесплатно", color: const Color(0xFFE52535), textColor: Colors.white, icon: Icons.local_drink),
        WheelItem(title: "Indiki", subtitle: "sapar", color: const Color(0xFF270D5C), textColor: Colors.white, icon: Icons.replay_rounded, isPass: true),
        WheelItem(title: "20 TMT", subtitle: "Купон", color: const Color(0xFF8B5CF6), textColor: Colors.white, icon: Icons.confirmation_number_rounded),
        WheelItem(title: "Доставка", subtitle: "Бесплатно", color: const Color(0xFF06B6D4), textColor: Colors.white, icon: Icons.delivery_dining_rounded),
        WheelItem(title: "Indiki", subtitle: "sapar", color: const Color(0xFF33146E), textColor: Colors.white, icon: Icons.replay_rounded, isPass: true),
        WheelItem(title: "10 TMT", subtitle: "Баланс", color: const Color(0xFF10B981), textColor: Colors.white, icon: Icons.account_balance_wallet_rounded),
      ];
    }
    return [
      WheelItem(title: "100 TMT", subtitle: "Kupon", color: const Color(0xFFFFD500), textColor: const Color(0xFF240B56), icon: Icons.card_giftcard),
      WheelItem(title: "Indiki", subtitle: "sapar", color: const Color(0xFF33146E), textColor: Colors.white, icon: Icons.replay_rounded, isPass: true),
      WheelItem(title: "0.5 Pepsi", subtitle: "Mugt sowgat", color: const Color(0xFFE52535), textColor: Colors.white, icon: Icons.local_drink),
      WheelItem(title: "Indiki", subtitle: "sapar", color: const Color(0xFF270D5C), textColor: Colors.white, icon: Icons.replay_rounded, isPass: true),
      WheelItem(title: "20 TMT", subtitle: "Kupon", color: const Color(0xFF8B5CF6), textColor: Colors.white, icon: Icons.confirmation_number_rounded),
      WheelItem(title: "Mugt", subtitle: "Eltip bermek", color: const Color(0xFF06B6D4), textColor: Colors.white, icon: Icons.delivery_dining_rounded),
      WheelItem(title: "Indiki", subtitle: "sapar", color: const Color(0xFF33146E), textColor: Colors.white, icon: Icons.replay_rounded, isPass: true),
      WheelItem(title: "10 TMT", subtitle: "Balans", color: const Color(0xFF10B981), textColor: Colors.white, icon: Icons.account_balance_wallet_rounded),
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
        final isRu = Provider.of<LanguageProvider>(context, listen: false).selectedLang == 'RU';
        _calculateResult(isRu);
      }
    });
  }

  void _spin() {
    if (_isSpinning) return;
    final luckyProv = context.read<LuckyRewardProvider>();
    if (!luckyProv.canSpin) {
      final isRu = Provider.of<LanguageProvider>(context, listen: false).selectedLang == 'RU';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isRu
                ? "Следующая попытка будет доступна через: ${luckyProv.remainingSpinFormatted}"
                : "Gaýtadan aýlamak üçin galan wagt: ${luckyProv.remainingSpinFormatted}",
            style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
          ),
          backgroundColor: const Color(0xFF6D28D9),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // Günüň 1 gezek aýlamak mümkinçiligini ýaz we 24 sagat gerisayym başlat
    luckyProv.recordSpin(cooldownHours: 24);

    final isRu = Provider.of<LanguageProvider>(context, listen: false).selectedLang == 'RU';
    final items = _getItems(isRu);
    final count = items.length;
    final sweepAngle = (2 * pi) / count;

    final random = Random();
    _targetIndex = random.nextInt(count);

    // Pointer is located at the top (12 o'clock = 1.5 * pi)
    // Slices start at angle 0 (3 o'clock).
    // Target slice i spans [i * sweepAngle, (i + 1) * sweepAngle]
    final jitter = (random.nextDouble() - 0.5) * (sweepAngle * 0.45);
    final targetAlpha = (_targetIndex + 0.5) * sweepAngle + jitter;

    // Angle theta required so that: (targetAlpha + theta) % (2*pi) == 1.5 * pi
    final desiredFinalRotation = ((1.5 * pi - targetAlpha) % (2 * pi) + 2 * pi) % (2 * pi);

    final currentRotation = _targetAngle % (2 * pi);
    double forwardDiff = (desiredFinalRotation - currentRotation) % (2 * pi);
    if (forwardDiff <= 0) forwardDiff += 2 * pi;

    final extraSpins = (6 + random.nextInt(3)) * 2 * pi;

    setState(() {
      _isSpinning = true;
      _wonPrize = null;
      _startAngle = currentRotation;
      _targetAngle = currentRotation + extraSpins + forwardDiff;
    });

    _controller.reset();
    _controller.forward();
  }

  void _calculateResult(bool isRu) {
    final items = _getItems(isRu);
    final winItem = items[_targetIndex];
    setState(() {
      _isSpinning = false;
      if (winItem.isPass) {
        _wonPrize = "Indiki sapar";
      } else {
        _wonPrize = "${winItem.title} ${winItem.subtitle}";

        String type = 'coupon_100';
        double discount = 0.0;
        String titleTm = '100 TMT Kupon';
        String titleRu = 'Купон 100 TMT';
        String descTm = '100 TMT arzanladyş sebediňize goşuldy!';
        String descRu = 'Скидка 100 TMT добавлена в вашу корзину!';

        if (_targetIndex == 0) {
          type = 'coupon_100';
          discount = 100.0;
          titleTm = '100 TMT Kupon';
          titleRu = 'Купон 100 TMT';
          descTm = 'Sargydyňyzyň umumy jeminden 100 TMT gös-göni aýyrylýar (30 minut).';
          descRu = 'Скидка 100 TMT автоматически вычитается из суммы заказа (срок 30 минут).';
        } else if (_targetIndex == 2) {
          type = 'pepsi';
          discount = 0.0;
          titleTm = '0.5L Pepsi (Mugt)';
          titleRu = '0.5L Pepsi (Бесплатно)';
          descTm = 'Sargyt eden tagamlaryňyzyň ýanyna sowuk 0.5L Pepsi mugt goşulýar (30 minut).';
          descRu = 'К вашему заказу в подарок бесплатно добавится холодная Pepsi 0.5L (30 минут).';
        } else if (_targetIndex == 4) {
          type = 'coupon_20';
          discount = 20.0;
          titleTm = '20 TMT Kupon';
          titleRu = 'Купон 20 TMT';
          descTm = 'Sargydyňyzda sebediňizden 20 TMT arzanladyş awtomatiki aýyrylýar (30 minut).';
          descRu = 'Скидка 20 TMT автоматически спишется в вашей корзине (срок 30 минут).';
        } else if (_targetIndex == 5) {
          type = 'free_delivery';
          discount = 0.0;
          titleTm = 'Mugt Eltip bermek';
          titleRu = 'Бесплатная доставка';
          descTm = 'Islendik restorandan eltip berme tölegi doly mugt bolar (30 minut).';
          descRu = 'Доставка вашего заказа из любого ресторана бесплатная (срок 30 минут).';
        } else if (_targetIndex == 7) {
          type = 'balance_10';
          discount = 10.0;
          titleTm = '10 TMT Balans';
          titleRu = '10 TMT Баланс';
          descTm = 'Sargyt wagtynda sebediňizden 10 TMT arzanladyş hökmünde aýrylar (30 minut).';
          descRu = '10 TMT будут вычтены как скидка при оформлении заказа (срок 30 минут).';
        }

        context.read<LuckyRewardProvider>().claimReward(
          type: type,
          titleTm: titleTm,
          titleRu: titleRu,
          descriptionTm: descTm,
          descriptionRu: descRu,
          discountAmount: discount,
          durationMinutes: 30,
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    final luckyProv = context.watch<LuckyRewardProvider>();
    final isRu = lang.selectedLang == 'RU';
    final items = _getItems(isRu);

    final screenHeight = MediaQuery.of(context).size.height;
    final isCompact = screenHeight < 740 || !luckyProv.canSpin || _wonPrize != null;
    final double wheelCanvasSize = isCompact ? 160.0 : 204.0;
    final double outerRimSize = wheelCanvasSize + 12.0;
    final double centerPinSize = isCompact ? 52.0 : 62.0;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 380,
          maxHeight: screenHeight * 0.90,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF260C5B),
                    Color(0xFF140533),
                  ],
                ),
                borderRadius: BorderRadius.circular(26),
                border: Border.all(
                  color: const Color(0xFF8B5CF6).withValues(alpha: 0.4),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6D28D9).withValues(alpha: 0.35),
                    blurRadius: 30,
                    spreadRadius: 2,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              padding: EdgeInsets.fromLTRB(16, isCompact ? 12 : 16, 16, isCompact ? 14 : 18),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GestureDetector(
                          onLongPress: () async {
                            // Quick dev/admin testing reset
                            await context.read<LuckyRewardProvider>().resetSpinCooldown();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text("Bagt Çarhy synag üçin nollandy! (Reset)"),
                                  backgroundColor: Color(0xFF10B981),
                                  duration: Duration(seconds: 1),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          },
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFD500).withValues(alpha: 0.18),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFFFFD500).withValues(alpha: 0.4),
                                    width: 1,
                                  ),
                                ),
                                child: const Icon(Icons.stars_rounded, color: Color(0xFFFFD500), size: 20),
                              ),
                              const SizedBox(width: 9),
                              Text(
                                lang.get('lucky_wheel_title'),
                                style: GoogleFonts.nunito(
                                  fontWeight: FontWeight.w900,
                                  fontSize: isCompact ? 17 : 18,
                                  color: Colors.white,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: () => Navigator.pop(context),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.close_rounded, color: Colors.white70, size: 19),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      lang.get('lucky_wheel_desc'),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
                        fontSize: isCompact ? 12 : 13,
                        color: Colors.white.withValues(alpha: 0.72),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: isCompact ? 8 : 12),

                    // Animated Wheel
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        // Glowing outer rim
                        Container(
                          width: outerRimSize,
                          height: outerRimSize,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const RadialGradient(
                              colors: [Color(0xFF3B157D), Color(0xFF160636)],
                            ),
                            border: Border.all(
                              color: const Color(0xFFFFD500).withValues(alpha: 0.6),
                              width: 2.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFFD500).withValues(alpha: 0.3),
                                blurRadius: isCompact ? 16 : 24,
                                spreadRadius: 1,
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
                                size: Size(wheelCanvasSize, wheelCanvasSize),
                                painter: WheelPainter(items: items),
                              ),
                            );
                          },
                        ),

                        // Center Pin & Spin Button
                        GestureDetector(
                          onTap: _spin,
                          child: Container(
                            width: centerPinSize,
                            height: centerPinSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: !luckyProv.canSpin && !_isSpinning
                                    ? [const Color(0xFF4C1D95), const Color(0xFF2E0854)]
                                    : [const Color(0xFFFFF078), const Color(0xFFFFD500), const Color(0xFFF59E0B)],
                              ),
                              border: Border.all(
                                color: !luckyProv.canSpin && !_isSpinning
                                    ? const Color(0xFFFFD500).withValues(alpha: 0.6)
                                    : Colors.white,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.35),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Center(
                              child: _isSpinning
                                  ? Text(
                                      "...",
                                      style: GoogleFonts.nunito(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 16,
                                        color: const Color(0xFF240B56),
                                      ),
                                    )
                                  : (!luckyProv.canSpin
                                      ? Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.lock_clock_rounded, color: const Color(0xFFFFD500), size: isCompact ? 15 : 18),
                                            const SizedBox(height: 1),
                                            Text(
                                              isRu ? "ЖДИТЕ" : "GARAŞ",
                                              style: GoogleFonts.nunito(
                                                fontWeight: FontWeight.w900,
                                                fontSize: isCompact ? 8.5 : 9.5,
                                                color: Colors.white,
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                          ],
                                        )
                                      : Text(
                                          isRu ? "КРУТИ" : "AÝLA",
                                          style: GoogleFonts.nunito(
                                            fontWeight: FontWeight.w900,
                                            fontSize: isCompact ? 12 : 13.5,
                                            letterSpacing: 0.2,
                                            color: const Color(0xFF240B56),
                                          ),
                                        )),
                            ),
                          ),
                        ),

                        // Top Pointer Indicator
                        Positioned(
                          top: 0,
                          child: CustomPaint(
                            size: Size(isCompact ? 18 : 22, isCompact ? 20 : 24),
                            painter: PointerPainter(),
                          ),
                        ),
                      ],
                    ),

                const SizedBox(height: 12),

                // Win Celebration Card or 24-Hour Cooldown Card or Spin Action Button
                if (_wonPrize != null) ...[
                  Builder(
                    builder: (context) {
                      final isPass = items[_targetIndex].isPass;
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isPass
                                ? [const Color(0xFF38157A), const Color(0xFF220A4E)]
                                : [const Color(0xFF5B21B6), const Color(0xFF3B0764)],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isPass
                                ? const Color(0xFF8B5CF6).withValues(alpha: 0.35)
                                : const Color(0xFFFFD500).withValues(alpha: 0.6),
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: (isPass ? const Color(0xFF7C3AED) : const Color(0xFFFFD500)).withValues(alpha: 0.25),
                              blurRadius: 15,
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Text(
                              isPass
                                  ? (isRu ? "🙂 INDIKI SAPAR! 🙂" : "🙂 INDIKI SAPAR! 🙂")
                                  : (isRu ? "🎉 ПОЗДРАВЛЯЕМ! 🎉" : "🎉 GUTLAÝARYS! 🎉"),
                              style: GoogleFonts.nunito(
                                color: isPass ? Colors.white : const Color(0xFFFFD500),
                                fontWeight: FontWeight.w900,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _wonPrize!,
                              style: GoogleFonts.nunito(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 17,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              isPass
                                  ? (isRu
                                      ? "В следующий раз обязательно повезет! Следующая попытка через 24 часа."
                                      : "Indiki sapar hökman düşer! 24 sagatdan soň gaýtadan aýlap bilersiňiz.")
                                  : (isRu
                                      ? "Подарок добавлен в корзину!"
                                      : "Sowgadyňyz sebediňize goşuldy!"),
                              textAlign: TextAlign.center,
                              style: GoogleFonts.nunito(
                                color: Colors.white.withValues(alpha: 0.75),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (!isPass && luckyProv.hasActiveReward) ...[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEF4444).withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color(0xFFF87171).withValues(alpha: 0.5),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.timer_rounded, color: Color(0xFFFFD500), size: 15),
                                    const SizedBox(width: 6),
                                    Text(
                                      isRu
                                          ? "Действует: ${luckyProv.remainingFormatted} (30 мин)"
                                          : "Galan wagt: ${luckyProv.remainingFormatted} (30 minut)",
                                      style: GoogleFonts.nunito(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            // 24H Cooldown indicator
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.hourglass_top_rounded, color: Color(0xFFFFD500), size: 14),
                                  const SizedBox(width: 5),
                                  Text(
                                    isRu
                                        ? "Следующая попытка: ${luckyProv.remainingSpinFormatted}"
                                        : "Gaýtadan aýlamak üçin: ${luckyProv.remainingSpinFormatted}",
                                    style: GoogleFonts.nunito(
                                      color: Colors.white70,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  if (!items[_targetIndex].isPass) ...[
                    // Direct CTA to Cart
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          context.read<NavigationProvider>().setIndex(3); // Sepete geç
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFD500),
                          foregroundColor: const Color(0xFF240B56),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(Icons.shopping_bag_rounded, size: 20),
                        label: Text(
                          isRu ? "Перейти в корзину" : "Sepede git & Ulanyň",
                          style: GoogleFonts.nunito(
                            fontWeight: FontWeight.w900,
                            fontSize: 15.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      height: 38,
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white.withValues(alpha: 0.8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          isRu ? "Закрыть" : "Ýapmak",
                          style: GoogleFonts.nunito(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ] else ...[
                    // Pass Close Button
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF7C3AED),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          alignment: Alignment.center,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Center(
                          child: Text(
                            isRu ? "Продолжить" : "Dowam et",
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'Nunito',
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ] else if (!luckyProv.canSpin) ...[
                  // 24-HOUR COUNTDOWN CARD
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(vertical: isCompact ? 10 : 13, horizontal: 14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF38157A), Color(0xFF220A4E)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFFFD500).withValues(alpha: 0.45),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF6D28D9).withValues(alpha: 0.3),
                          blurRadius: 14,
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.hourglass_top_rounded, color: const Color(0xFFFFD500), size: isCompact ? 16 : 18),
                            const SizedBox(width: 6),
                            Text(
                              isRu ? "Следующая попытка через:" : "Gaýtadan aýlamak üçin galan wagt:",
                              style: GoogleFonts.nunito(
                                color: Colors.white70,
                                fontSize: isCompact ? 12 : 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: isCompact ? 4 : 6),
                        Text(
                          luckyProv.remainingSpinFormatted,
                          style: GoogleFonts.nunito(
                            color: const Color(0xFFFFD500),
                            fontSize: isCompact ? 24 : 28,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                          ),
                        ),
                        SizedBox(height: isCompact ? 3 : 5),
                        Text(
                          isRu ? "Каждые 24 часа дается 1 бесплатная попытка!" : "Her 24 sagatdan 1 gezek aýlap bilersiňiz!",
                          textAlign: TextAlign.center,
                          style: GoogleFonts.nunito(
                            color: Colors.white.withValues(alpha: 0.65),
                            fontSize: isCompact ? 11 : 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: isCompact ? 8 : 10),
                  if (luckyProv.hasActiveReward) ...[
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          context.read<NavigationProvider>().setIndex(3);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFD500),
                          foregroundColor: const Color(0xFF240B56),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(Icons.shopping_bag_rounded, size: 20),
                        label: Text(
                          isRu ? "Перейти в корзину" : "Sepede git & Ulanyň",
                          style: const TextStyle(
                            fontFamily: 'Nunito',
                            color: Color(0xFF240B56),
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      height: 36,
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white.withValues(alpha: 0.8),
                        ),
                        child: Text(
                          isRu ? "Закрыть" : "Ýapmak",
                          style: GoogleFonts.nunito(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ] else ...[
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.16),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          alignment: Alignment.center,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: Colors.white.withValues(alpha: 0.25)),
                          ),
                        ),
                        child: Center(
                          child: Text(
                            isRu ? "Продолжить" : "Dowam et",
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'Nunito',
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ] else ...[
                  // CAN SPIN NOW
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _isSpinning ? null : _spin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFD500),
                        foregroundColor: const Color(0xFF240B56),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        _isSpinning
                            ? (isRu ? "Вращается..." : "Aýlanýar...")
                            : lang.get('spin_now'),
                        style: GoogleFonts.nunito(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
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
  final bool isPass;

  WheelItem({
    required this.title,
    required this.subtitle,
    required this.color,
    required this.textColor,
    required this.icon,
    this.isPass = false,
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

      // Draw slice separator line
      final borderPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        borderPaint,
      );

      // Draw text along slice ray
      canvas.save();
      final textAngle = startAngle + (sweepAngle / 2);
      canvas.translate(center.dx, center.dy);
      canvas.rotate(textAngle);

      final textSpan = TextSpan(
        text: "${items[i].title}\n${items[i].subtitle}",
        style: GoogleFonts.nunito(
          color: items[i].textColor,
          fontSize: (size.width < 180) ? 9.2 : 11.0,
          fontWeight: FontWeight.w900,
          height: 1.1,
          letterSpacing: -0.2,
        ),
      );
      final textPainter = TextPainter(
        text: textSpan,
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();

      textPainter.paint(
        canvas,
        Offset(radius * 0.44, -textPainter.height / 2),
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
    final path = Path()
      ..moveTo(size.width / 2, size.height)
      ..lineTo(0, 0)
      ..lineTo(size.width, 0)
      ..close();

    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFF078), Color(0xFFFFD500), Color(0xFFD97706)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    canvas.drawPath(path, paint);

    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
