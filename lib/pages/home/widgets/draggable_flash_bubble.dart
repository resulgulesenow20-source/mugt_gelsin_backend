import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../models/flash_discount_model.dart';
import '../../../models/restaurant_model.dart';
import '../../../providers/language_provider.dart';
import '../../../providers/navigation_provider.dart';
import '../../flash_discounts/flash_discounts_page.dart';

class DraggableFlashBubble extends StatefulWidget {
  final FlashDiscountCampaign campaign;
  final List<Restaurant> allRestaurants;
  final VoidCallback? onDismiss;

  const DraggableFlashBubble({
    super.key,
    required this.campaign,
    required this.allRestaurants,
    this.onDismiss,
  });

  @override
  State<DraggableFlashBubble> createState() => _DraggableFlashBubbleState();
}

class _DraggableFlashBubbleState extends State<DraggableFlashBubble> {
  late int _remainingSeconds;
  Timer? _timer;
  bool _isDismissed = false;

  // Pozisyon koordinatları
  double? _posX;
  double? _posY;
  bool _isDragging = false;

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

  void _snapToNearestEdge(double screenWidth, double screenHeight, double bubbleWidth) {
    if (_posX == null || _posY == null) return;
    
    // Y ekseni sınır kontrolü
    const double minTop = 80.0;
    final double maxTop = screenHeight - 160.0;
    double targetY = _posY!.clamp(minTop, maxTop);

    // X ekseni kenara yapışma (sağ veya sol)
    double targetX;
    if (_posX! + bubbleWidth / 2 < screenWidth / 2) {
      targetX = 14.0; // Sol kenara yapış
    } else {
      targetX = screenWidth - bubbleWidth - 14.0; // Sağ kenara yapış
    }

    setState(() {
      _posX = targetX;
      _posY = targetY;
      _isDragging = false;
    });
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

    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final screenHeight = mediaQuery.size.height;
    const double bubbleWidth = 68.0;
    const double bubbleHeight = 70.0;

    // Başlangıç konumu: Ekranın sağ kenarında, orta yükseklikte (kartların üzerine binmez!)
    _posX ??= screenWidth - bubbleWidth - 10.0;
    _posY ??= (screenHeight * 0.45).clamp(100.0, screenHeight - 200.0);

    final mins = _remainingSeconds ~/ 60;
    final secs = _remainingSeconds % 60;
    final timeStr = '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';

    return Positioned(
      left: _posX,
      top: _posY,
      child: GestureDetector(
        onPanStart: (_) {
          setState(() {
            _isDragging = true;
          });
        },
        onPanUpdate: (details) {
          setState(() {
            _posX = (_posX! + details.delta.dx).clamp(4.0, screenWidth - bubbleWidth - 4.0);
            _posY = (_posY! + details.delta.dy).clamp(50.0, screenHeight - bubbleHeight - 40.0);
          });
        },
        onPanEnd: (_) {
          _snapToNearestEdge(screenWidth, screenHeight, bubbleWidth);
        },
        onPanCancel: () {
          _snapToNearestEdge(screenWidth, screenHeight, bubbleWidth);
        },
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
        child: AnimatedScale(
          scale: _isDragging ? 1.08 : 1.0,
          duration: const Duration(milliseconds: 150),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Ana Mor Baloncuk Gövdesi
              Container(
                width: bubbleWidth,
                height: bubbleHeight,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF5D3EBC), // Canlı Mor
                      Color(0xFF4C1D95), // Koyu Mor
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFFC084FC).withOpacity(0.85),
                    width: 2.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF5D3EBC).withOpacity(0.45),
                      blurRadius: 14,
                      spreadRadius: 1,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Şimşek + FLAŞ Başlığı
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.flash_on_rounded,
                          color: Color(0xFFFDE047), // Canlı Sarı
                          size: 15,
                        ),
                        Flexible(
                          child: Text(
                            "FLAŞ",
                            style: GoogleFonts.poppins(
                              color: const Color(0xFFFDE047),
                              fontWeight: FontWeight.w900,
                              fontSize: 10,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    // Koyu Kapsül İçinde Geri Sayım Süresi
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.45),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        timeStr,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 11,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Sağ Üstte Kapatma / Dismiss (X) Butonu
              Positioned(
                top: -5,
                right: -5,
                child: GestureDetector(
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
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1B4B),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 12,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
