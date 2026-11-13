import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import '../../../models/slim_banner_model.dart';
import '../../profile/profile_page.dart';

class SlimPromoBannerSlider extends StatefulWidget {
  final List<SlimBannerItem> banners;

  const SlimPromoBannerSlider({
    super.key,
    required this.banners,
  });

  @override
  State<SlimPromoBannerSlider> createState() => _SlimPromoBannerSliderState();
}

class _SlimPromoBannerSliderState extends State<SlimPromoBannerSlider> {
  late final PageController _pageController;
  int _currentPage = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    if (widget.banners.length > 1) {
      _timer = Timer.periodic(const Duration(seconds: 4), (timer) {
        if (!mounted || !_pageController.hasClients) return;
        try {
          final nav = Provider.of<NavigationProvider>(context, listen: false);
          if (nav.selectedIndex != 2) return;
        } catch (_) {}
        final next = (_currentPage + 1) % widget.banners.length;
        _pageController.animateToPage(
          next,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOutCubic,
        );
      });
    }
  }

  @override
  void didUpdateWidget(covariant SlimPromoBannerSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.banners.length != widget.banners.length) {
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _handleTap(SlimBannerItem item) {
    if (item.couponCode.isNotEmpty) {
      Clipboard.setData(ClipboardData(text: item.couponCode));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Text("🎁", style: TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  "Kupon kody göçürildi: ${item.couponCode}",
                  style: GoogleFonts.nunito(fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF2B0F6B),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 2),
        ),
      );
    }

    if (item.target == 'wallet' || item.target.contains('balans')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const ProfilePage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.banners.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: 60,
          width: double.infinity,
          child: PageView.builder(
            controller: _pageController,
            onPageChanged: (index) {
              _currentPage = index;
            },
            itemCount: widget.banners.length,
            itemBuilder: (context, index) {
              final item = widget.banners[index];
              return InkWell(
                onTap: () => _handleTap(item),
                child: _buildBannerCard(item),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildBannerCard(SlimBannerItem item) {
    // 1. Eğer admin doğrudan resim URL'si yüklediyse direkt afiş görselini göster
    if (item.imageUrl != null && item.imageUrl!.isNotEmpty) {
      if (kIsWeb) {
        return Image.network(
          item.imageUrl!,
          fit: BoxFit.cover,
          width: double.infinity,
          height: 60,
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return Container(
              color: const Color(0xFFF3F2F8),
              child: const Center(
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D24C6)),
                ),
              ),
            );
          },
          errorBuilder: (context, url, error) => _buildGetirStyleLayout(item),
        );
      }
      return CachedNetworkImage(
        imageUrl: item.imageUrl!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: 60,
        memCacheWidth: 600,
        memCacheHeight: 120,
        placeholder: (context, url) => Container(
          color: const Color(0xFFF3F2F8),
          child: const Center(
            child: SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D24C6)),
            ),
          ),
        ),
        errorWidget: (context, url, error) => _buildGetirStyleLayout(item),
      );
    }

    // 2. GetirYemek tarzı şık ve zengin tasarlanmış özel kart
    return _buildGetirStyleLayout(item);
  }

  Widget _buildGetirStyleLayout(SlimBannerItem item) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            item.bgStartColor,
            const Color(0xFF4C1D95),
            item.bgEndColor,
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // SOL ALAN: Başlık, Büyük İndirim Yazısı, Tarih Rozeti
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  item.subtitle,
                  style: GoogleFonts.nunito(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.85),
                    height: 1.1,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 1),
                Row(
                  children: [
                    Text(
                      item.discountTitle,
                      style: GoogleFonts.nunito(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFFFFD500),
                        letterSpacing: -0.3,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: const Color(0xFF5D3EBC).withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.2), width: 0.5),
                  ),
                  child: Text(
                    item.badgeText,
                    style: GoogleFonts.nunito(
                      fontSize: 7.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ORTA ALAN: Lezzetli Yemek Görseli ve İndirim Kuponu Etiketleri
          Expanded(
            flex: 3,
            child: SizedBox(
              height: 52,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  // Küçük İndirim Etiketleri
                  Positioned(
                    top: 1,
                    left: 2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFD500),
                        borderRadius: BorderRadius.circular(3),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 2,
                          ),
                        ],
                      ),
                      child: Text(
                        "25 TMT",
                        style: GoogleFonts.nunito(
                          fontSize: 7.0,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF2B0F6B),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 2,
                    left: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFD500),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Text(
                        "MUGT",
                        style: GoogleFonts.nunito(
                          fontSize: 7.0,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF2B0F6B),
                        ),
                      ),
                    ),
                  ),
                  // Hamburger / Yemek Resmi
                  Positioned(
                    right: -2,
                    child: Image.asset(
                      item.foodAsset,
                      width: 44,
                      height: 44,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.fastfood_rounded,
                        color: Color(0xFFFFD500),
                        size: 32,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 4),

          // SAĞ ALAN: Gurme Lezzetler & Kesikli Kupon Kutusu
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  item.tagTitle,
                  style: GoogleFonts.nunito(
                    fontSize: 9.0,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                // GetirYemek tarzı kesikli / köşeli Kupon Kodu Kutusu
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: const Color(0xFFFFD500).withValues(alpha: 0.8),
                      width: 1.0,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        "Kod: ",
                        style: GoogleFonts.nunito(
                          fontSize: 8.0,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      Text(
                        item.couponCode,
                        style: GoogleFonts.nunito(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFFFFD500),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
