import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../models/flash_discount_model.dart';
import '../../models/restaurant_model.dart';
import '../../presentation/common/cards/vertical_restaurant_card.dart';
import '../../providers/language_provider.dart';
import '../../utils/region_filter_helper.dart';

class FlashDiscountsPage extends StatefulWidget {
  final FlashDiscountCampaign campaign;
  final List<Restaurant> allRestaurants;

  const FlashDiscountsPage({
    super.key,
    required this.campaign,
    required this.allRestaurants,
  });

  @override
  State<FlashDiscountsPage> createState() => _FlashDiscountsPageState();
}

class _FlashDiscountsPageState extends State<FlashDiscountsPage> {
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

  List<Restaurant> _getEligibleRestaurants(BuildContext context) {
    // 1. Kampanyaya dahil olan restoranlar
    List<Restaurant> sourceList;
    if (widget.campaign.allRestaurants) {
      sourceList = widget.allRestaurants;
    } else {
      sourceList = widget.allRestaurants
          .where((r) => widget.campaign.restaurantIds.contains(r.id))
          .toList();
    }

    // 2. Kullanıcının seçili bölgesine göre filtrele! (Balkanabat, Türkmenbaşı, Aşgabat vb.)
    return RegionFilterHelper.filterRestaurants(
      restaurants: sourceList,
      context: context,
    );
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = context.watch<LanguageProvider>();
    final lang = langProvider.selectedLang; // 'TM', 'RU', 'TR'
    final eligibleRestaurants = _getEligibleRestaurants(context);

    final mins = _remainingSeconds ~/ 60;
    final secs = _remainingSeconds % 60;
    final minsStr = mins.toString().padLeft(2, '0');
    final secsStr = secs.toString().padLeft(2, '0');

    final unitMin = lang == 'RU' ? 'мин' : 'dk';
    final unitSec = lang == 'RU' ? 'сек' : 'sn';
    final shrinkText = lang == 'RU' ? 'Свернуть' : (lang == 'TR' ? 'Küçült' : 'Kiçelt');
    final discountWord = lang == 'RU' ? 'СКИДКА' : (lang == 'TR' ? 'İNDİRİM' : 'ARZANLADYŞ');
    final andAboveWord = lang == 'RU' ? 'и выше' : (lang == 'TR' ? 've üzerine' : 'we ýokary');
    final disclaimText = lang == 'RU'
        ? 'Скидка применяется к заказам, соответствующим минимальной сумме заказа ресторана.'
        : (lang == 'TR'
            ? 'İndirimli sepet tutarının sipariş verilen restoranın minimum sepet tutarına uygun siparişlerde uygulanır.'
            : 'Arzanladyş sebediň jemi restoranyň iň pes sargyt möçberine gabat gelen ýagdaýynda ulanylýar.');
    final restTitle = lang == 'RU' ? 'Рестораны' : 'Restoranlar';
    final flashBadgeText = lang == 'RU' ? 'ФЛЭШ СКИДКА' : (lang == 'TR' ? 'FLAŞ İNDİRİM' : 'FLAŞ ARZANLADYŞ');

    // Başlık bölme (Örn: "TAGAMDA", "FLAŞ")
    final localizedTitle = widget.campaign.getLocalizedTitle(lang);
    String topWord = "TAGAMDA";
    String mainWord = "FLAŞ";
    if (localizedTitle.contains(' ')) {
      final parts = localizedTitle.split(' ');
      topWord = parts[0];
      mainWord = parts.sublist(1).join(' ');
    } else {
      topWord = "GELSIN";
      mainWord = localizedTitle;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: CustomScrollView(
        slivers: [
          // 1. Üst Mor Header (Görseldeki Logo, İndirim Kartları, Geri Sayım)
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF4C1D95), // Koyu Mor
                    Color(0xFF6D28D9), // Canlı Mor
                    Color(0xFF7C3AED), // Açık Mor
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    // Üst Bar: Geri / Kiçelt (Küçült) butonu
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.of(context).pop(),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.1),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    shrinkText,
                                    style: GoogleFonts.inter(
                                      color: const Color(0xFF1E1B4B),
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    color: Color(0xFF1E1B4B),
                                    size: 18,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Büyük Logo: TAGAMDA FLAŞ / YEMEKTE FLAŞ ⚡
                    Column(
                      children: [
                        Text(
                          topWord.toUpperCase(),
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2.0,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              mainWord.toUpperCase(),
                              style: GoogleFonts.poppins(
                                color: const Color(0xFFFDE047), // Parlak Sarı
                                fontSize: 44,
                                fontWeight: FontWeight.w900,
                                fontStyle: FontStyle.italic,
                                letterSpacing: 1.0,
                                shadows: [
                                  const Shadow(
                                    color: Color(0xFF1E1B4B),
                                    offset: Offset(2, 3),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                            ),
                            Transform.rotate(
                              angle: -0.1,
                              child: const Icon(
                                Icons.flash_on_rounded,
                                color: Color(0xFFFDE047),
                                size: 48,
                                shadows: [
                                  Shadow(
                                    color: Color(0xFF1E1B4B),
                                    offset: Offset(2, 3),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Kademeli İndirim Kartları (4 Sarı/Beyaz Kupon)
                    SizedBox(
                      height: 100,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        scrollDirection: Axis.horizontal,
                        itemCount: widget.campaign.tiers.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (context, index) {
                          final tier = widget.campaign.tiers[index];
                          final isHighlight = index == widget.campaign.tiers.length - 1;

                          return Container(
                            width: 96,
                            decoration: BoxDecoration(
                              color: isHighlight ? const Color(0xFFFACC15) : Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFFACC15),
                                width: 2.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.15),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // Üst Tag (Örn: 50 TMT we ýokary)
                                Container(
                                  margin: const EdgeInsets.only(top: 4),
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF2E1065),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    '${tier.min.toInt()} TMT\n$andAboveWord',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.inter(
                                      color: const Color(0xFFFDE047),
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w800,
                                      height: 1.05,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                // İndirim Tutarı (Örn: 15 TMT)
                                Text(
                                  '${tier.discount.toInt()} TMT',
                                  style: GoogleFonts.poppins(
                                    color: const Color(0xFF1E1B4B),
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                Text(
                                  discountWord,
                                  style: GoogleFonts.poppins(
                                    color: const Color(0xFF1E1B4B),
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 6),
                              ],
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Küçük Bilgi Notu
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        disclaimText,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 9.5,
                          height: 1.2,
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Canlı Geri Sayım Kutusu
                    Container(
                      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          // Dakika Kutusu
                          _buildTimeBox(minsStr, unitMin),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              ':',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                          ),
                          // Saniye Kutusu
                          _buildTimeBox(secsStr, unitSec),
                          const SizedBox(width: 12),
                          // Açıklama Metni (Dile göre)
                          Expanded(
                            child: Text(
                              widget.campaign.getLocalizedSubtitle(lang),
                              style: GoogleFonts.inter(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                height: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 2. Başlık: Restoranlar & Filtre Butonları
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '$restTitle (${eligibleRestaurants.length})',
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.filter_list_rounded, size: 18, color: Color(0xFF64748B)),
                        SizedBox(width: 4),
                        Icon(Icons.format_list_bulleted_rounded, size: 18, color: Color(0xFF64748B)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. Flaş İndirimli Restoranlar Listesi
          if (eligibleRestaurants.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(40.0),
                child: Center(
                  child: Text(
                    lang == 'RU' 
                        ? 'В вашем регионе пока нет доступных ресторанов.' 
                        : (lang == 'TR' ? 'Bölgenizde şu an aktif restoran bulunmamaktadır.' : 'Sebitiňizde häzirlikçe elýeterli restoran tapylmady.'),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 14),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final res = eligibleRestaurants[index];
                    return Stack(
                      children: [
                        VerticalRestaurantCard(res: res),
                        // Üzerinde Flaş İndirim Rozeti
                        Positioned(
                          top: 12,
                          right: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF6D28D9), Color(0xFF7C3AED)],
                              ),
                              borderRadius: BorderRadius.circular(6),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.15),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.flash_on_rounded, color: Color(0xFFFACC15), size: 13),
                                const SizedBox(width: 2),
                                Text(
                                  flashBadgeText,
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                  childCount: eligibleRestaurants.length,
                ),
              ),
            ),

          const SliverToBoxAdapter(
            child: SizedBox(height: 40),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeBox(String val, String unit) {
    return Container(
      width: 40,
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            val,
            style: GoogleFonts.poppins(
              color: const Color(0xFF4C1D95),
              fontWeight: FontWeight.w900,
              fontSize: 16,
              height: 1.1,
            ),
          ),
          Text(
            unit,
            style: GoogleFonts.inter(
              color: const Color(0xFF64748B),
              fontSize: 9,
              fontWeight: FontWeight.w700,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}
