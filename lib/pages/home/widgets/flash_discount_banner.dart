import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../models/flash_discount_model.dart';
import '../../../models/restaurant_model.dart';
import '../../../providers/language_provider.dart';
import '../../flash_discounts/flash_discounts_page.dart';

class FlashDiscountBanner extends StatefulWidget {
  final FlashDiscountCampaign campaign;
  final List<Restaurant> allRestaurants;

  const FlashDiscountBanner({
    super.key,
    required this.campaign,
    required this.allRestaurants,
  });

  @override
  State<FlashDiscountBanner> createState() => _FlashDiscountBannerState();
}

class _FlashDiscountBannerState extends State<FlashDiscountBanner> {
  late int _remainingSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = widget.campaign.getRemainingSeconds();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        if (_remainingSeconds > 0) {
          _remainingSeconds--;
        } else {
          _remainingSeconds = widget.campaign.durationMinutes * 60;
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.campaign.isActive) return const SizedBox.shrink();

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
                Color(0xFF4C1D95), // Koyu Mor
                Color(0xFF6D28D9), // Parlak Mor
                Color(0xFF7C3AED),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.zero,
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF6D28D9).withValues(alpha: 0.25),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              // Sol: Şimşek ikonu ve Logo
              Container(
                width: 44,
                height: 44,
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
                    color: Color(0xFF4C1D95),
                    size: 30,
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Orta: Başlık ve İndirim Vurgusu
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text(
                          titleText,
                          style: GoogleFonts.poppins(
                            color: const Color(0xFFFDE047),
                            fontWeight: FontWeight.w900,
                            fontSize: 13.5,
                            letterSpacing: 0.5,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            upToWord,
                            style: GoogleFonts.poppins(
                              color: const Color(0xFF4C1D95),
                              fontWeight: FontWeight.w900,
                              fontSize: 9,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subText,
                      style: GoogleFonts.inter(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              // Sağ: Mini Canlı Sayaç
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
                        fontSize: 13,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: Colors.white,
                      size: 11,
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
