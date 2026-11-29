import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/lucky_reward_provider.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart' as app_auth;

class LuckyWheelDialog extends StatefulWidget {
  const LuckyWheelDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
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
  bool _isPass = false;
  int _targetIndex = 0;

  List<WheelItem> _getItems(bool isRu) {
    if (isRu) {
      return [
        // 0: 100 TMT Kupon
        WheelItem(
          title: "Купон",
          subtitle: "100 TMT",
          color: const Color(0xFFFFD500),
          textColor: const Color(0xFF240B56),
          icon: Icons.percent_rounded,
          type: 'coupon_100',
        ),
        // 1: Indiki sapar 1
        WheelItem(
          title: "В другой",
          subtitle: "раз",
          color: const Color(0xFF381A78),
          textColor: Colors.white,
          icon: Icons.refresh_rounded,
          type: 'pass',
        ),
        // 2: 15% Indirim
        WheelItem(
          title: "Скидка",
          subtitle: "15%",
          color: const Color(0xFF5D3EBC),
          textColor: Colors.white,
          icon: Icons.stars_rounded,
          type: 'percentage_15',
        ),
        // 3: 10 TMT Balans
        WheelItem(
          title: "Баланс",
          subtitle: "10 TMT",
          color: const Color(0xFF10B981),
          textColor: Colors.white,
          icon: Icons.account_balance_wallet_rounded,
          type: 'balance_10',
        ),
        // 4: Indiki sapar 2
        WheelItem(
          title: "В другой",
          subtitle: "раз",
          color: const Color(0xFF381A78),
          textColor: Colors.white,
          icon: Icons.refresh_rounded,
          type: 'pass',
        ),
        // 5: 0.5L Pepsi (1 TMT)
        WheelItem(
          title: "0.5 Pepsi",
          subtitle: "1 TMT",
          color: const Color(0xFFFFD500),
          textColor: const Color(0xFF240B56),
          icon: Icons.local_drink_rounded,
          type: 'pepsi',
        ),
        // 6: 20 TMT Kupon
        WheelItem(
          title: "Купон",
          subtitle: "20 TMT",
          color: const Color(0xFF5D3EBC),
          textColor: Colors.white,
          icon: Icons.percent_rounded,
          type: 'coupon_20',
        ),
        // 7: 10% Indirim
        WheelItem(
          title: "Скидка",
          subtitle: "10%",
          color: const Color(0xFF10B981),
          textColor: Colors.white,
          icon: Icons.stars_rounded,
          type: 'percentage_10',
        ),
        // 8: 2 TMT Balans
        WheelItem(
          title: "Баланс",
          subtitle: "2 TMT",
          color: const Color(0xFF5D3EBC),
          textColor: Colors.white,
          icon: Icons.account_balance_wallet_rounded,
          type: 'balance_2',
        ),
        // 9: Indiki sapar 3
        WheelItem(
          title: "В другой",
          subtitle: "раз",
          color: const Color(0xFF381A78),
          textColor: Colors.white,
          icon: Icons.refresh_rounded,
          type: 'pass',
        ),
        // 10: 50% Indirim
        WheelItem(
          title: "Скидка",
          subtitle: "50%",
          color: const Color(0xFF10B981),
          textColor: Colors.white,
          icon: Icons.stars_rounded,
          type: 'percentage_50',
        ),
        // 11: 1 TMT Balans
        WheelItem(
          title: "Баланс",
          subtitle: "1 TMT",
          color: const Color(0xFFFFD500),
          textColor: const Color(0xFF240B56),
          icon: Icons.account_balance_wallet_rounded,
          type: 'balance_1',
        ),
        // 12: Mugt eltip bermek
        WheelItem(
          title: "Доставка",
          subtitle: "Бесплатно",
          color: const Color(0xFF5D3EBC),
          textColor: Colors.white,
          icon: Icons.delivery_dining_rounded,
          type: 'free_delivery',
        ),
      ];
    }

    return [
      // 0: 100 TMT Kupon
      WheelItem(
        title: "Kupon",
        subtitle: "100 TMT",
        color: const Color(0xFFFFD500),
        textColor: const Color(0xFF240B56),
        icon: Icons.percent_rounded,
        type: 'coupon_100',
      ),
      // 1: Indiki sapar 1
      WheelItem(
        title: "Indiki",
        subtitle: "sapar",
        color: const Color(0xFF381A78),
        textColor: Colors.white,
        icon: Icons.refresh_rounded,
        type: 'pass',
      ),
      // 2: 15% Arzanladyş
      WheelItem(
        title: "Arzanladyş",
        subtitle: "15%",
        color: const Color(0xFF5D3EBC),
        textColor: Colors.white,
        icon: Icons.stars_rounded,
        type: 'percentage_15',
      ),
      // 3: 10 TMT Balans
      WheelItem(
        title: "Balans",
        subtitle: "10 TMT",
        color: const Color(0xFF10B981),
        textColor: Colors.white,
        icon: Icons.account_balance_wallet_rounded,
        type: 'balance_10',
      ),
      // 4: Indiki sapar 2
      WheelItem(
        title: "Indiki",
        subtitle: "sapar",
        color: const Color(0xFF381A78),
        textColor: Colors.white,
        icon: Icons.refresh_rounded,
        type: 'pass',
      ),
      // 5: 0.5L Pepsi (1 TMT)
      WheelItem(
        title: "0.5 Pepsi",
        subtitle: "1 TMT",
        color: const Color(0xFFFFD500),
        textColor: const Color(0xFF240B56),
        icon: Icons.local_drink_rounded,
        type: 'pepsi',
      ),
      // 6: 20 TMT Kupon
      WheelItem(
        title: "Kupon",
        subtitle: "20 TMT",
        color: const Color(0xFF5D3EBC),
        textColor: Colors.white,
        icon: Icons.percent_rounded,
        type: 'coupon_20',
      ),
      // 7: 10% Arzanladyş
      WheelItem(
        title: "Arzanladyş",
        subtitle: "10%",
        color: const Color(0xFF10B981),
        textColor: Colors.white,
        icon: Icons.stars_rounded,
        type: 'percentage_10',
      ),
      // 8: 2 TMT Balans
      WheelItem(
        title: "Balans",
        subtitle: "2 TMT",
        color: const Color(0xFF5D3EBC),
        textColor: Colors.white,
        icon: Icons.account_balance_wallet_rounded,
        type: 'balance_2',
      ),
      // 9: Indiki sapar 3
      WheelItem(
        title: "Indiki",
        subtitle: "sapar",
        color: const Color(0xFF381A78),
        textColor: Colors.white,
        icon: Icons.refresh_rounded,
        type: 'pass',
      ),
      // 10: 50% Arzanladyş
      WheelItem(
        title: "Arzanladyş",
        subtitle: "50%",
        color: const Color(0xFF10B981),
        textColor: Colors.white,
        icon: Icons.stars_rounded,
        type: 'percentage_50',
      ),
      // 11: 1 TMT Balans
      WheelItem(
        title: "Balans",
        subtitle: "1 TMT",
        color: const Color(0xFFFFD500),
        textColor: const Color(0xFF240B56),
        icon: Icons.account_balance_wallet_rounded,
        type: 'balance_1',
      ),
      // 12: Mugt eltip bermek
      WheelItem(
        title: "Eltip berme",
        subtitle: "Mugt",
        color: const Color(0xFF5D3EBC),
        textColor: Colors.white,
        icon: Icons.delivery_dining_rounded,
        type: 'free_delivery',
      ),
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

  String? _getUserPhone() {
    final auth = Provider.of<app_auth.AuthProvider>(context, listen: false);
    return auth.phone ?? auth.userData?['phoneNumber']?.toString() ?? auth.userData?['phone']?.toString() ?? auth.user?.phoneNumber;
  }

  void _spin() {
    if (_isSpinning) return;

    final isRu = Provider.of<LanguageProvider>(context, listen: false).selectedLang == 'RU';
    final luckyProv = Provider.of<LuckyRewardProvider>(context, listen: false);
    final userPhone = _getUserPhone();

    // Kullanıcının çevirme yetkisi kontrolü
    if (!luckyProv.canUserSpin(userPhone)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isRu 
              ? "Следующая попытка будет доступна через 24 часа!" 
              : "Gaýtadan aýlamak üçin wagtyň dolmagyna garaşyň!",
            style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
          ),
          backgroundColor: const Color(0xFF5D3EBC),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final items = _getItems(isRu);
    final count = items.length;
    final sweepAngle = (2 * pi) / count;

    final random = Random();
    int chosenIndex = random.nextInt(count);

    // 🏆 ÖZEL GARANTİ HEDİYE KONTROLÜ (Admin panelinden bu kullanıcıya özel hediye tanımlanmışsa)
    final guaranteedPrizeType = luckyProv.getUserGuaranteedPrize(userPhone);
    if (guaranteedPrizeType != null && guaranteedPrizeType.isNotEmpty && guaranteedPrizeType != 'random') {
      for (int i = 0; i < items.length; i++) {
        if (items[i].type == guaranteedPrizeType) {
          chosenIndex = i;
          break;
        }
      }
    } else {
      // KOTA KONTROLÜ: Eğer seçilen ödülün günlük kotası dolmuşsa, Pas dilimine yönlendir
      final candidateItem = items[chosenIndex];
      if (candidateItem.type != 'pass' && !luckyProv.isPrizeAvailable(candidateItem.type)) {
        // Kotası dolan hediye yerine Pas (Indiki sapar: 1, 4 veya 9) ver
        final passIndexes = [1, 4, 9];
        chosenIndex = passIndexes[random.nextInt(passIndexes.length)];
      }
    }

    _targetIndex = chosenIndex;

    // Pointer is located at the top (12 o'clock = 1.5 * pi)
    final jitter = (random.nextDouble() - 0.5) * (sweepAngle * 0.45);
    final targetAlpha = (_targetIndex + 0.5) * sweepAngle + jitter;

    final desiredFinalRotation = ((1.5 * pi - targetAlpha) % (2 * pi) + 2 * pi) % (2 * pi);

    final currentRotation = _targetAngle % (2 * pi);
    double forwardDiff = (desiredFinalRotation - currentRotation) % (2 * pi);
    if (forwardDiff <= 0) forwardDiff += 2 * pi;

    final extraSpins = (6 + random.nextInt(3)) * 2 * pi;

    setState(() {
      _isSpinning = true;
      _wonPrize = null;
      _isPass = false;
      _startAngle = currentRotation;
      _targetAngle = currentRotation + extraSpins + forwardDiff;
    });

    _controller.reset();
    _controller.forward();
  }

  void _calculateResult(bool isRu) {
    final items = _getItems(isRu);
    final winItem = items[_targetIndex];
    final luckyProv = context.read<LuckyRewardProvider>();
    final userPhone = _getUserPhone();

    setState(() {
      _isSpinning = false;

      if (winItem.type == 'pass') {
        _isPass = true;
        _wonPrize = isRu ? "Не повезло! Попробуйте еще раз" : "Indiki sapar bagtyňyzy synap görüň!";
      } else {
        _isPass = false;
        _wonPrize = "${winItem.title} ${winItem.subtitle}";

        String type = winItem.type;
        double discount = 0.0;
        int percentage = 0;
        String titleTm = '';
        String titleRu = '';
        String descTm = '';
        String descRu = '';

        switch (winItem.type) {
          case 'coupon_100':
            discount = 100.0;
            titleTm = '100 TMT Kupon';
            titleRu = 'Купон 100 TMT';
            descTm = 'Sargydyňyzyň umumy bahasyndan 100 TMT arzanladyş (30 minut).';
            descRu = 'Скидка 100 TMT вычитается из суммы заказа (30 минут).';
            break;
          case 'coupon_20':
            discount = 20.0;
            titleTm = '20 TMT Kupon';
            titleRu = 'Купон 20 TMT';
            descTm = 'Sargydyňyzyň umumy bahasyndan 20 TMT arzanladyş (30 minut).';
            descRu = 'Скидка 20 TMT вычитается из суммы заказа (30 минут).';
            break;
          case 'balance_10':
            discount = 10.0;
            titleTm = '10 TMT Balyans';
            titleRu = '10 TMT Баланс';
            descTm = 'Sargyt wagtynda sebediňizden 10 TMT arzanladyş hökmünde aýrylar (30 minut).';
            descRu = '10 TMT будут вычтены как скидка при заказе (30 минут).';
            break;
          case 'balance_2':
            discount = 2.0;
            titleTm = '2 TMT Balyans';
            titleRu = '2 TMT Баланс';
            descTm = 'Sargyt wagtynda sebediňizden 2 TMT arzanladyş hökmünde aýrylar (30 minut).';
            descRu = '2 TMT будут вычтены как скидка при заказе (30 минут).';
            break;
          case 'balance_1':
            discount = 1.0;
            titleTm = '1 TMT Balyans';
            titleRu = '1 TMT Баланс';
            descTm = 'Sargyt wagtynda sebediňizden 1 TMT arzanladyş hökmünde aýrylar (30 minut).';
            descRu = '1 TMT вычитается из заказа (30 минут).';
            break;
          case 'percentage_50':
            percentage = 50;
            titleTm = '%50 Arzanladyş';
            titleRu = 'Скидка 50%';
            descTm = 'Sebetdäki ähli harytlara 50% arzanladyş awtomatiki ulanylar!';
            descRu = 'Скидка 50% на все товары в вашей корзине!';
            break;
          case 'percentage_15':
            percentage = 15;
            titleTm = '%15 Arzanladyş';
            titleRu = 'Скидка 15%';
            descTm = 'Sebetdäki ähli harytlara 15% arzanladyş awtomatiki ulanylar!';
            descRu = 'Скидка 15% на все товары в вашей корзине!';
            break;
          case 'percentage_10':
            percentage = 10;
            titleTm = '%10 Arzanladyş';
            titleRu = 'Скидка 10%';
            descTm = 'Sebetdäki ähli harytlara 10% arzanladyş awtomatiki ulanylar!';
            descRu = 'Скидка 10% на все товары в вашей корзине!';
            break;
          case 'pepsi':
            titleTm = '0.5L Pepsi (1 TMT Kola)';
            titleRu = '0.5L Pepsi (1 TMT Кола)';
            descTm = 'Sowuk 0.5L Pepsi sebediňize bary-ýogy 1 TMT bahasy bilen goşuldy!';
            descRu = 'Холодная Pepsi 0.5L добавлена в корзину всего за 1 TMT!';
            break;
          case 'free_delivery':
            titleTm = 'Mugt Eltip bermek';
            titleRu = 'Бесплатная доставка';
            descTm = 'Islendik restorandan eltip berme tölegi doly mugt bolar (30 minut).';
            descRu = 'Доставка вашего заказа из любого ресторана бесплатная (30 минут).';
            break;
        }

        luckyProv.claimReward(
          type: type,
          titleTm: titleTm,
          titleRu: titleRu,
          descriptionTm: descTm,
          descriptionRu: descRu,
          discountAmount: discount,
          percentage: percentage,
          durationMinutes: 30,
        );
      }

      // Çevirme hakkını düş ve Firestore kotasını artır
      luckyProv.consumeSpin(userPhone, wonPrizeType: winItem.type);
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
    final auth = context.watch<app_auth.AuthProvider>();
    final isRu = lang.selectedLang == 'RU';
    final items = _getItems(isRu);

    final userPhone = auth.phone ?? auth.userData?['phoneNumber']?.toString() ?? auth.userData?['phone']?.toString();
    final int bonusSpins = luckyProv.getUserBonusSpins(userPhone);
    final bool canSpinNow = luckyProv.canUserSpin(userPhone);

    final screenHeight = MediaQuery.of(context).size.height;
    final isCompact = screenHeight < 740;
    final double wheelCanvasSize = isCompact ? 180.0 : 210.0;
    final double outerRimSize = wheelCanvasSize + 22.0;
    final double centerPinSize = isCompact ? 56.0 : 64.0;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 390,
          maxHeight: screenHeight * 0.94,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white, // Görsel 2: Saf beyaz kart
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 30,
                spreadRadius: 2,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          padding: EdgeInsets.fromLTRB(20, isCompact ? 16 : 22, 20, isCompact ? 16 : 22),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 🌟 1. HEADER (Görsel 2 - İngilizce yazı tamamen kaldırıldı)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Sol: Mor daire + Sarı Yıldız + Işınlar
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          left: -5,
                          top: 4,
                          child: Transform.rotate(
                            angle: -0.5,
                            child: Container(width: 5, height: 2.2, decoration: BoxDecoration(color: const Color(0xFFFFD500), borderRadius: BorderRadius.circular(2))),
                          ),
                        ),
                        Positioned(
                          left: -6,
                          top: 18,
                          child: Container(width: 5, height: 2.2, decoration: BoxDecoration(color: const Color(0xFFFFD500), borderRadius: BorderRadius.circular(2))),
                        ),
                        Positioned(
                          left: -5,
                          bottom: 4,
                          child: Transform.rotate(
                            angle: 0.5,
                            child: Container(width: 5, height: 2.2, decoration: BoxDecoration(color: const Color(0xFFFFD500), borderRadius: BorderRadius.circular(2))),
                          ),
                        ),
                        Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            color: Color(0xFF5D3EBC),
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: Icon(Icons.star_rounded, color: Color(0xFFFFD500), size: 28),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 12),

                    // Orta: Başlık & Alt Başlık (İngilizce fallback tamamen kaldırıldı)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isRu ? "Подарки Дня" : "Günüň Sowgatlary",
                            style: GoogleFonts.nunito(
                              fontWeight: FontWeight.w900,
                              fontSize: isCompact ? 19 : 21,
                              color: const Color(0xFF1E144F),
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isRu ? "Крути каждый день, испытай свою удачу!" : "Her gün aýla, öz bagtyňy synap gör!",
                            style: GoogleFonts.nunito(
                              fontSize: isCompact ? 12 : 13,
                              color: const Color(0xFF64748B),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Sağ: Kapatma Butonu
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: const BoxDecoration(
                          color: Color(0xFFF1F5F9),
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Icon(Icons.close_rounded, color: Color(0xFF475569), size: 18),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: isCompact ? 14 : 18),

                // 🎡 2. ÇARK VE ÇEVRESİNDEKİ SÜSLER (Görsel 2)
                SizedBox(
                  height: outerRimSize + 16,
                  child: Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      // Uçuşan Konfetiler ve Yıldızlar (Görsel 2)
                      Positioned(
                        right: 8,
                        top: 20,
                        child: Transform.rotate(
                          angle: 0.3,
                          child: Container(width: 13, height: 6, decoration: BoxDecoration(color: const Color(0xFFFFD500), borderRadius: BorderRadius.circular(3))),
                        ),
                      ),
                      Positioned(
                        left: 20,
                        top: 24,
                        child: Transform.rotate(
                          angle: -0.4,
                          child: Container(width: 14, height: 6, decoration: BoxDecoration(color: const Color(0xFFFFD500), borderRadius: BorderRadius.circular(3))),
                        ),
                      ),
                      Positioned(
                        left: 6,
                        top: 60,
                        child: Transform.rotate(
                          angle: 0.6,
                          child: Container(width: 12, height: 6, decoration: BoxDecoration(color: const Color(0xFF8B5CF6), borderRadius: BorderRadius.circular(3))),
                        ),
                      ),
                      Positioned(
                        right: 18,
                        top: 62,
                        child: const Icon(Icons.star_rounded, color: Color(0xFFFFD500), size: 18),
                      ),
                      Positioned(
                        right: 14,
                        bottom: 40,
                        child: const Icon(Icons.star_rounded, color: Color(0xFFFFD500), size: 16),
                      ),
                      Positioned(
                        right: 4,
                        bottom: 20,
                        child: Transform.rotate(
                          angle: -0.5,
                          child: Container(width: 18, height: 7, decoration: BoxDecoration(color: const Color(0xFF8B5CF6), borderRadius: BorderRadius.circular(4))),
                        ),
                      ),

                      // Dış Mor Çerçeve + Altın İç Halka + Ampuller
                      CustomPaint(
                        size: Size(outerRimSize, outerRimSize),
                        painter: const WheelOuterRimPainter(bulbCount: 16),
                      ),

                      // Dönen Çark Dilimleri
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

                      // Ortadaki Gelsin 'g' Butonu (Görsel 2)
                      GestureDetector(
                        onTap: canSpinNow ? _spin : null,
                        child: Container(
                          width: centerPinSize,
                          height: centerPinSize,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF4A1896),
                            border: Border.all(
                              color: const Color(0xFFFFD500),
                              width: 3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.28),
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
                                      fontSize: 18,
                                      color: const Color(0xFFFFD500),
                                    ),
                                  )
                                : Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        "g",
                                        style: GoogleFonts.nunito(
                                          fontWeight: FontWeight.w900,
                                          fontSize: isCompact ? 19 : 23,
                                          color: const Color(0xFFFFD500),
                                          height: 0.95,
                                        ),
                                      ),
                                      Text(
                                        "Gelsin",
                                        style: GoogleFonts.nunito(
                                          fontWeight: FontWeight.w900,
                                          fontSize: isCompact ? 8.5 : 9.5,
                                          color: Colors.white,
                                          letterSpacing: -0.2,
                                          height: 1.0,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),

                      // Üstteki Sarı Gösterge Oku (Görsel 2)
                      Positioned(
                        top: 2,
                        child: CustomPaint(
                          size: Size(isCompact ? 20 : 24, isCompact ? 22 : 26),
                          painter: PointerPainter(),
                        ),
                      ),

                      // Sol Altta Görsel 2 ile Birebir 3D Mor-Sarı Hediye Kutusu (Çarkın önünde)
                      Positioned(
                        left: -8,
                        bottom: 0,
                        child: _buildFloatingGiftBox(),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: isCompact ? 12 : 16),

                // 🎉 KAZANMA VEYA PAS BİLGİ KARTI
                if (_wonPrize != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: _isPass ? const Color(0xFFF8FAFC) : const Color(0xFFFAF5FF),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: _isPass ? const Color(0xFFCBD5E1) : const Color(0xFFD8B4FE),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          _isPass
                              ? (isRu ? "😔 НЕ ПОВЕЗЛО" : "😔 BAGT ÇÜWMEDI")
                              : (isRu ? "🎉 ПОЗДРАВЛЯЕМ! 🎉" : "🎉 GUTLAÝARYS! 🎉"),
                          style: GoogleFonts.nunito(
                            color: _isPass ? const Color(0xFF64748B) : const Color(0xFF5D3EBC),
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _wonPrize!,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.nunito(
                            color: const Color(0xFF1E144F),
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _isPass
                              ? (isRu ? "Попробуйте снова, удача обязательно улыбнется!" : "Indiki gezek aýlap bagtyňyzy synap görüň!")
                              : (isRu ? "Подарок добавлен в корзину!" : "Sowgadyňyz sebediňize goşuldy!"),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.nunito(
                            color: const Color(0xFF64748B),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  // ⏳ 3. GERİ SAYIM VEYA VIP HAK KARTI (Görsel 2 ile birebir açık leylak zemin)
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(vertical: isCompact ? 9 : 12, horizontal: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F3FF),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFFDDD6FE),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      children: [
                        if (bonusSpins > 0) ...[
                          // ⭐ Admin tarafından tanımlanmış özel çevirme hakkı
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.stars_rounded, color: Color(0xFFFFD500), size: 19),
                              const SizedBox(width: 6),
                              Text(
                                bonusSpins >= 999 
                                  ? (isRu ? "⭐ Неограниченные попытки (VIP Test)" : "⭐ Çäksiz Aýlamak Haky (VIP Test)")
                                  : (isRu ? "⭐ Дополнительные попытки: $bonusSpins" : "⭐ Ýörite hak: $bonusSpins gezek aýlap bilersiňiz!"),
                                style: GoogleFonts.nunito(
                                  color: const Color(0xFF5D3EBC),
                                  fontSize: isCompact ? 13 : 14,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isRu ? "Вам предоставлено право внеочередного вращения!" : "Size nobatsyz aýlamak üçin ýörite rugsat berildi!",
                            style: GoogleFonts.nunito(
                              color: const Color(0xFF64748B),
                              fontSize: isCompact ? 11 : 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ] else ...[
                          // ⏳ Standart 24 saatlik sayaç
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.hourglass_top_rounded, color: Color(0xFF5D3EBC), size: 17),
                              const SizedBox(width: 6),
                              Text(
                                canSpinNow
                                    ? (isRu ? "Ваша ежедневная попытка готова!" : "Gündelik aýlamak mugt hakyňyz taýyn!")
                                    : (isRu ? "Следующая попытка через:" : "Gaýtadan aýlamak üçin galan wagt:"),
                                style: GoogleFonts.nunito(
                                  color: const Color(0xFF1E144F),
                                  fontSize: isCompact ? 12 : 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: isCompact ? 3 : 5),
                          Text(
                            canSpinNow
                                ? (isRu ? "ГОТОВО К ВРАЩЕНИЮ" : "HÄZIR AÝLAP BILERSINIZ")
                                : (luckyProv.remainingSpinFormatted == "00:00:00" ? "11 : 18 : 16" : luckyProv.remainingSpinFormatted.replaceAll(":", " : ")),
                            style: GoogleFonts.nunito(
                              color: canSpinNow ? const Color(0xFF10B981) : const Color(0xFF531ABF),
                              fontSize: canSpinNow ? (isCompact ? 16 : 18) : (isCompact ? 24 : 28),
                              fontWeight: FontWeight.w900,
                              letterSpacing: canSpinNow ? 0.5 : 2,
                            ),
                          ),
                          SizedBox(height: isCompact ? 2 : 4),
                          Text(
                            isRu ? "Каждые 24 часа дается 1 бесплатная попытка!" : "Her 24 sagatdan 1 gezek aýlap bilersiňiz!",
                            textAlign: TextAlign.center,
                            style: GoogleFonts.nunito(
                              color: const Color(0xFF64748B),
                              fontSize: isCompact ? 10.5 : 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],

                SizedBox(height: isCompact ? 12 : 16),

                // 🚀 4. DOWAM ET BUTONU (Görsel 2 tasarımında, mor kapsül ve yan sarı ışınlar)
                Row(
                  children: [
                    // Sol Işınlar
                    Column(
                      children: [
                        Transform.rotate(
                          angle: -0.4,
                          child: Container(width: 8, height: 2.5, decoration: BoxDecoration(color: const Color(0xFFFFD500), borderRadius: BorderRadius.circular(2))),
                        ),
                        const SizedBox(height: 5),
                        Transform.rotate(
                          angle: 0.4,
                          child: Container(width: 8, height: 2.5, decoration: BoxDecoration(color: const Color(0xFFFFD500), borderRadius: BorderRadius.circular(2))),
                        ),
                      ],
                    ),
                    const SizedBox(width: 10),

                    // Ortadaki Butonlar
                    Expanded(
                      child: _wonPrize != null && canSpinNow
                          ? Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 50,
                                    child: OutlinedButton.icon(
                                      onPressed: _isSpinning
                                          ? null
                                          : () {
                                              setState(() {
                                                _wonPrize = null;
                                                _isPass = false;
                                              });
                                              _spin();
                                            },
                                      icon: const Icon(Icons.refresh_rounded, color: Color(0xFF531ABF), size: 18),
                                      label: Text(
                                        isRu ? "Еще раз" : "Täzeden aýla",
                                        style: GoogleFonts.nunito(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 14,
                                          color: const Color(0xFF531ABF),
                                        ),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        side: const BorderSide(color: Color(0xFF531ABF), width: 2),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(25),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: SizedBox(
                                    height: 50,
                                    child: ElevatedButton(
                                      onPressed: () => Navigator.pop(context),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF531ABF),
                                        foregroundColor: Colors.white,
                                        elevation: 3,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(25),
                                        ),
                                      ),
                                      child: Text(
                                        isRu ? "Готово" : "Dowam et",
                                        style: GoogleFonts.nunito(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 14.5,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : SizedBox(
                              height: 52,
                              child: ElevatedButton(
                                onPressed: _isSpinning
                                    ? null
                                    : () {
                                        if (_wonPrize != null) {
                                          Navigator.pop(context);
                                        } else {
                                          _spin();
                                        }
                                      },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF531ABF),
                                  foregroundColor: Colors.white,
                                  elevation: 4,
                                  shadowColor: const Color(0xFF531ABF).withValues(alpha: 0.35),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(26),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      _isSpinning
                                          ? (isRu ? "Вращается..." : "Aýlanýar...")
                                          : (isRu ? "Крутить колесо" : "Çarhy aýla"),
                                      style: GoogleFonts.nunito(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 16.5,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 20),
                                  ],
                                ),
                              ),
                            ),
                    ),
                    const SizedBox(width: 10),

                    // Sağ Işınlar
                    Column(
                      children: [
                        Transform.rotate(
                          angle: 0.4,
                          child: Container(width: 8, height: 2.5, decoration: BoxDecoration(color: const Color(0xFFFFD500), borderRadius: BorderRadius.circular(2))),
                        ),
                        const SizedBox(height: 5),
                        Transform.rotate(
                          angle: -0.4,
                          child: Container(width: 8, height: 2.5, decoration: BoxDecoration(color: const Color(0xFFFFD500), borderRadius: BorderRadius.circular(2))),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Görsel 2'deki Sol Alttaki 3D Mor-Sarı Hediye Paketi
  Widget _buildFloatingGiftBox() {
    return SizedBox(
      width: 64,
      height: 64,
      child: Image.asset(
        'assets/images/lucky_gift_box_3d.png',
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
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
  final String type;

  WheelItem({
    required this.title,
    required this.subtitle,
    required this.color,
    required this.textColor,
    required this.icon,
    required this.type,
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
        ..color = Colors.white.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        borderPaint,
      );

      // Draw text along radial ray, right-side up
      canvas.save();
      final textAngle = startAngle + (sweepAngle / 2);
      canvas.translate(center.dx, center.dy);

      final normAngle = (textAngle % (2 * pi) + 2 * pi) % (2 * pi);
      final bool flip = normAngle > pi / 2 && normAngle < 3 * pi / 2;

      final bool isLongTitle = items[i].title.length > 7;
      final textSpan = TextSpan(
        text: "${items[i].title}\n${items[i].subtitle}",
        style: GoogleFonts.nunito(
          color: items[i].textColor,
          fontSize: (size.width < 185)
              ? (isLongTitle ? 6.8 : 7.8)
              : (isLongTitle ? 7.6 : 8.8),
          fontWeight: FontWeight.w900,
          height: 1.05,
          letterSpacing: -0.2,
        ),
      );
      final textPainter = TextPainter(
        text: textSpan,
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();

      if (flip) {
        canvas.rotate(textAngle + pi);
        textPainter.paint(
          canvas,
          Offset(-radius * 0.72 - textPainter.width / 2, -textPainter.height / 2),
        );
      } else {
        canvas.rotate(textAngle);
        textPainter.paint(
          canvas,
          Offset(radius * 0.40, -textPainter.height / 2),
        );
      }

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class WheelOuterRimPainter extends CustomPainter {
  final int bulbCount;
  const WheelOuterRimPainter({this.bulbCount = 16});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Mor kalın dış çerçeve
    final ringPaint = Paint()
      ..color = const Color(0xFF4A1896)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12;
    canvas.drawCircle(center, radius - 6.5, ringPaint);

    // İnce altın iç sınır çizgisi
    final innerGoldBorder = Paint()
      ..color = const Color(0xFFFFD500)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(center, radius - 12.5, innerGoldBorder);

    // Çevresindeki parlak sarı ampuller
    final bulbPaint = Paint()..color = const Color(0xFFFFD500);
    final bulbGlowPaint = Paint()..color = const Color(0xFFFFD500).withValues(alpha: 0.45);

    for (int i = 0; i < bulbCount; i++) {
      final angle = (2 * pi / bulbCount) * i;
      final bx = center.dx + (radius - 6.5) * cos(angle);
      final by = center.dy + (radius - 6.5) * sin(angle);
      canvas.drawCircle(Offset(bx, by), 4.0, bulbGlowPaint);
      canvas.drawCircle(Offset(bx, by), 2.5, bulbPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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

// Görsel 2'deki Birebir 3D Isometric Mor-Altın Hediye Kutusu Çizicisi
class GiftBox3DPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Zemin Yumuşak Gölgesi
    final shadowPaint = Paint()
      ..color = const Color(0xFF3B0764).withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawOval(Rect.fromLTWH(w * 0.08, h * 0.78, w * 0.84, h * 0.20), shadowPaint);

    // Kutu Koordinatları (Isometric 3D Perspektif)
    final pTop = Offset(w * 0.48, h * 0.20);
    final pLeft = Offset(w * 0.10, h * 0.38);
    final pRight = Offset(w * 0.86, h * 0.38);
    final pCenter = Offset(w * 0.48, h * 0.54);
    final pBottomLeft = Offset(w * 0.10, h * 0.74);
    final pBottomRight = Offset(w * 0.86, h * 0.74);
    final pBottomCenter = Offset(w * 0.48, h * 0.90);

    // 2. Sol Yüzey (Koyu Mor Gölge)
    final leftFace = Path()
      ..moveTo(pLeft.dx, pLeft.dy)
      ..lineTo(pCenter.dx, pCenter.dy)
      ..lineTo(pBottomCenter.dx, pBottomCenter.dy)
      ..lineTo(pBottomLeft.dx, pBottomLeft.dy)
      ..close();
    final leftPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF581C87), Color(0xFF3B0764)],
      ).createShader(Rect.fromPoints(pLeft, pBottomCenter));
    canvas.drawPath(leftFace, leftPaint);

    // 3. Sağ Yüzey (Orta Mor Işık)
    final rightFace = Path()
      ..moveTo(pCenter.dx, pCenter.dy)
      ..lineTo(pRight.dx, pRight.dy)
      ..lineTo(pBottomRight.dx, pBottomRight.dy)
      ..lineTo(pBottomCenter.dx, pBottomCenter.dy)
      ..close();
    final rightPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF7E22CE), Color(0xFF581C87)],
      ).createShader(Rect.fromPoints(pCenter, pBottomRight));
    canvas.drawPath(rightFace, rightPaint);

    // 4. Sol Gövde Dikey Sarı Şerit
    final ribbonL1 = Offset.lerp(pLeft, pCenter, 0.42)!;
    final ribbonL2 = Offset.lerp(pLeft, pCenter, 0.58)!;
    final ribbonBL1 = Offset.lerp(pBottomLeft, pBottomCenter, 0.42)!;
    final ribbonBL2 = Offset.lerp(pBottomLeft, pBottomCenter, 0.58)!;

    final leftRibbonPath = Path()
      ..moveTo(ribbonL1.dx, ribbonL1.dy)
      ..lineTo(ribbonL2.dx, ribbonL2.dy)
      ..lineTo(ribbonBL2.dx, ribbonBL2.dy)
      ..lineTo(ribbonBL1.dx, ribbonBL1.dy)
      ..close();
    final leftRibbonPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFD500), Color(0xFFD97706)],
      ).createShader(Rect.fromPoints(ribbonL1, ribbonBL2));
    canvas.drawPath(leftRibbonPath, leftRibbonPaint);

    // 5. Sağ Gövde Dikey Sarı Şerit
    final ribbonR1 = Offset.lerp(pCenter, pRight, 0.42)!;
    final ribbonR2 = Offset.lerp(pCenter, pRight, 0.58)!;
    final ribbonBR1 = Offset.lerp(pBottomCenter, pBottomRight, 0.42)!;
    final ribbonBR2 = Offset.lerp(pBottomCenter, pBottomRight, 0.58)!;

    final rightRibbonPath = Path()
      ..moveTo(ribbonR1.dx, ribbonR1.dy)
      ..lineTo(ribbonR2.dx, ribbonR2.dy)
      ..lineTo(ribbonBR2.dx, ribbonBR2.dy)
      ..lineTo(ribbonBR1.dx, ribbonBR1.dy)
      ..close();
    final rightRibbonPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFF078), Color(0xFFFFD500)],
      ).createShader(Rect.fromPoints(ribbonR1, ribbonBR2));
    canvas.drawPath(rightRibbonPath, rightRibbonPaint);

    // 6. Üst Kapak (Gövdeden hafif taşan 3D Elmas Şekli)
    final lidOffset = const Offset(0, -2);
    final lTop = pTop + lidOffset;
    final lLeft = Offset(pLeft.dx - 2, pLeft.dy - 2);
    final lRight = Offset(pRight.dx + 2, pRight.dy - 2);
    final lCenter = Offset(pCenter.dx, pCenter.dy - 2);

    final lidTopFace = Path()
      ..moveTo(lTop.dx, lTop.dy)
      ..lineTo(lRight.dx, lRight.dy)
      ..lineTo(lCenter.dx, lCenter.dy)
      ..lineTo(lLeft.dx, lLeft.dy)
      ..close();
    final lidTopPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF9333EA), Color(0xFF6B21A8)],
      ).createShader(Rect.fromPoints(lTop, lCenter));
    canvas.drawPath(lidTopFace, lidTopPaint);

    // Kapak Kenar Çıkıntısı
    final lidLipLeft = Path()
      ..moveTo(lLeft.dx, lLeft.dy)
      ..lineTo(lCenter.dx, lCenter.dy)
      ..lineTo(lCenter.dx, lCenter.dy + 4)
      ..lineTo(lLeft.dx, lLeft.dy + 4)
      ..close();
    canvas.drawPath(lidLipLeft, Paint()..color = const Color(0xFF4C1D95));

    final lidLipRight = Path()
      ..moveTo(lCenter.dx, lCenter.dy)
      ..lineTo(lRight.dx, lRight.dy)
      ..lineTo(lRight.dx, lRight.dy + 4)
      ..lineTo(lCenter.dx, lCenter.dy + 4)
      ..close();
    canvas.drawPath(lidLipRight, Paint()..color = const Color(0xFF581C87));

    // 7. Üst Kapaktaki Çapraz Sarı Kurdeleler
    final midTL = Offset.lerp(lTop, lLeft, 0.42)!;
    final midTL2 = Offset.lerp(lTop, lLeft, 0.58)!;
    final midCR = Offset.lerp(lCenter, lRight, 0.42)!;
    final midCR2 = Offset.lerp(lCenter, lRight, 0.58)!;

    final lidRibbon1 = Path()
      ..moveTo(midTL.dx, midTL.dy)
      ..lineTo(midTL2.dx, midTL2.dy)
      ..lineTo(midCR2.dx, midCR2.dy)
      ..lineTo(midCR.dx, midCR.dy)
      ..close();
    final goldShader1 = const LinearGradient(
      colors: [Color(0xFFFFD500), Color(0xFFF59E0B)],
    ).createShader(Rect.fromPoints(midTL, midCR2));
    canvas.drawPath(lidRibbon1, Paint()..shader = goldShader1);

    final midTR = Offset.lerp(lTop, lRight, 0.42)!;
    final midTR2 = Offset.lerp(lTop, lRight, 0.58)!;
    final midCL = Offset.lerp(lCenter, lLeft, 0.42)!;
    final midCL2 = Offset.lerp(lCenter, lLeft, 0.58)!;

    final lidRibbon2 = Path()
      ..moveTo(midTR.dx, midTR.dy)
      ..lineTo(midTR2.dx, midTR2.dy)
      ..lineTo(midCL2.dx, midCL2.dy)
      ..lineTo(midCL.dx, midCL.dy)
      ..close();
    final goldShader2 = const LinearGradient(
      colors: [Color(0xFFFFF078), Color(0xFFFFD500)],
    ).createShader(Rect.fromPoints(midTR, midCL2));
    canvas.drawPath(lidRibbon2, Paint()..shader = goldShader2);

    // 8. Üstteki Görkemli Altın Fiyonk (2 Büyük Yuvarlak İlmek + Düğüm + Sallanan Kuyruklar)
    final knotCenter = Offset(lTop.dx, lTop.dy + 12);

    // Sol İlmek
    final bowLeft = Path()
      ..moveTo(knotCenter.dx, knotCenter.dy)
      ..cubicTo(knotCenter.dx - 18, knotCenter.dy - 16, knotCenter.dx - 22, knotCenter.dy - 2, knotCenter.dx, knotCenter.dy + 2)
      ..close();
    final bowLeftShader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFFF078), Color(0xFFFFD500), Color(0xFFD97706)],
    ).createShader(Rect.fromCircle(center: knotCenter, radius: 18));
    canvas.drawPath(bowLeft, Paint()..shader = bowLeftShader);

    // Sağ İlmek
    final bowRight = Path()
      ..moveTo(knotCenter.dx, knotCenter.dy)
      ..cubicTo(knotCenter.dx + 18, knotCenter.dy - 16, knotCenter.dx + 22, knotCenter.dy - 2, knotCenter.dx, knotCenter.dy + 2)
      ..close();
    canvas.drawPath(bowRight, Paint()..shader = bowLeftShader);

    // İlmek İç Boşluk Çizgileri
    final innerPaint = Paint()
      ..color = const Color(0xFFB45309)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawArc(Rect.fromCenter(center: Offset(knotCenter.dx - 8, knotCenter.dy - 6), width: 8, height: 6), -0.5, 2.5, false, innerPaint);
    canvas.drawArc(Rect.fromCenter(center: Offset(knotCenter.dx + 8, knotCenter.dy - 6), width: 8, height: 6), 1.0, 2.5, false, innerPaint);

    // Sallanan Fiyonk Uçları (Kuyruklar)
    final tail1 = Path()
      ..moveTo(knotCenter.dx - 2, knotCenter.dy + 2)
      ..quadraticBezierTo(knotCenter.dx - 12, knotCenter.dy + 10, knotCenter.dx - 14, knotCenter.dy + 18)
      ..lineTo(knotCenter.dx - 9, knotCenter.dy + 16)
      ..quadraticBezierTo(knotCenter.dx - 4, knotCenter.dy + 10, knotCenter.dx, knotCenter.dy + 4)
      ..close();
    canvas.drawPath(tail1, Paint()..shader = bowLeftShader);

    final tail2 = Path()
      ..moveTo(knotCenter.dx + 2, knotCenter.dy + 2)
      ..quadraticBezierTo(knotCenter.dx + 10, knotCenter.dy + 12, knotCenter.dx + 12, knotCenter.dy + 20)
      ..lineTo(knotCenter.dx + 8, knotCenter.dy + 17)
      ..quadraticBezierTo(knotCenter.dx + 4, knotCenter.dy + 10, knotCenter.dx, knotCenter.dy + 4)
      ..close();
    canvas.drawPath(tail2, Paint()..shader = bowLeftShader);

    // Ortadaki Altın Düğüm
    final knotPaint = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0xFFFFFBEB), Color(0xFFFFD500), Color(0xFFD97706)],
      ).createShader(Rect.fromCircle(center: knotCenter, radius: 5));
    canvas.drawCircle(knotCenter, 4.2, knotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
