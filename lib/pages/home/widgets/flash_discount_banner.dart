import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../models/flash_discount_model.dart';
import '../../../models/restaurant_model.dart';
import '../../../providers/language_provider.dart';
import '../../../providers/navigation_provider.dart';
import '../../flash_discounts/flash_discounts_page.dart';

class FlashDiscountBanner extends StatefulWidget {
  final FlashDiscountCampaign campaign;
  final List<Restaurant> allRestaurants;
  final VoidCallback? onDismiss;

  const FlashDiscountBanner({
    super.key,
    required this.campaign,
    required this.allRestaurants,
    this.onDismiss,
  });

  @override
  State<FlashDiscountBanner> createState() => _FlashDiscountBannerState();
}

class _FlashDiscountBannerState extends State<FlashDiscountBanner> {
  late int _remainingSeconds;
  Timer? _timer;
  bool _isDismissed = false;

  @override
  void initState() {
    super.initState();
    final nav = Provider.of<NavigationProvider>(context, listen: false);
    _remainingSeconds = nav.getFlashRemainingSeconds(widget.campaign.durationMinutes);
    if (_remainingSeconds <= 0) {
      _isDismissed = true;
    } else {
      _startTimer();
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      final nav = Provider.of<NavigationProvider>(context, listen: false);
      final remaining = nav.getFlashRemainingSeconds(widget.campaign.durationMinutes);
      if (remaining <= 0) {
        _timer?.cancel();
        nav.expireFlashDiscount();
        if (mounted) {
          setState(() {
            _remainingSeconds = 0;
            _isDismissed = true;
          });
        }
        widget.onDismiss?.call();
      } else {
        setState(() {
          _remainingSeconds = remaining;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final navProvider = context.watch<NavigationProvider>();
    if (!widget.campaign.isActive ||
        _isDismissed ||
        navProvider.isFlashDiscountExpired ||
        _remainingSeconds <= 0) {
      return const SizedBox.shrink();
    }

    final langProvider = context.watch<LanguageProvider>();
    final lang = langProvider.selectedLang;

    final mins = _remainingSeconds ~/ 60;
    final secs = _remainingSeconds % 60;
    final minsStr = mins.toString().padLeft(2, '0');
    final secsStr = secs.toString().padLeft(2, '0');

    final maxTier = widget.campaign.tiers.isNotEmpty ? widget.campaign.tiers.last : null;
    final maxDiscountVal = maxTier != null ? '${maxTier.discount.toInt()} TMT' : '70 TMT';

    final upToWord = lang == 'RU' ? 'ДО $maxDiscountVal' : (lang == 'TR' ? '$maxDiscountVal VARAN' : '$maxDiscountVal ÇENLI');
    final titleText = widget.campaign.getLocalizedTitle(lang);
    final subText = lang == 'RU'
        ? 'Закажите за 15 мин, заберите скидку!'
        : (lang == 'TR'
            ? '15 dk içinde sipariş ver, indirimi kap!'
            : '15 minut içinde sargyt et, arzanladyşy kap!');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0.0, vertical: 0.0),
      child: GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => FlashDiscountsPage(
                campaign: widget.campaign,
                allRestaurants: widget.allRestaurants,
              ),
            ),
          );
        },
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF5D3EBC), // Açık / Canlı Mor
                Color(0xFF6D28D9),
                Color(0xFF7C3AED),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.zero,
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF5D3EBC).withValues(alpha: 0.25),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              // Sol: Şimşek ikonu ve Logo
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFFDE047), // Parlak Sarı
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    Icons.flash_on_rounded,
                    color: Color(0xFF5D3EBC),
                    size: 26,
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // Orta: Başlık ve İndirim Vurgusu
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            titleText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              color: const Color(0xFFFDE047),
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                              letterSpacing: 0.5,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            upToWord,
                            style: GoogleFonts.poppins(
                              color: const Color(0xFF5D3EBC),
                              fontWeight: FontWeight.w900,
                              fontSize: 8.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subText,
                      style: GoogleFonts.nunito(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Sağ: Mini Canlı Sayaç ve Kapat Butonu (X)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFFFDE047).withValues(alpha: 0.5),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$minsStr:$secsStr',
                          style: GoogleFonts.poppins(
                            color: const Color(0xFFFDE047),
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(width: 3),
                        const Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: Colors.white,
                          size: 10,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // X Kapat Butonu
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      _timer?.cancel();
                      try {
                        Provider.of<NavigationProvider>(context, listen: false).expireFlashDiscount();
                      } catch (_) {}
                      setState(() {
                        _isDismissed = true;
                      });
                      widget.onDismiss?.call();
                    },
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.35),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
