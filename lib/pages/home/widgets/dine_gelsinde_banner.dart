import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/pages/home/dine_gelsinde_page.dart';
import 'package:mugut_gelsin/pages/restaurant/food_detail_page.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:provider/provider.dart';

class DineGelsinBanner extends StatefulWidget {
  final List<FoodWithRestaurant> items;
  final int refreshToken;

  const DineGelsinBanner({
    super.key,
    required this.items,
    this.refreshToken = 0,
  });

  @override
  State<DineGelsinBanner> createState() => _DineGelsinBannerState();
}

class _DineGelsinBannerState extends State<DineGelsinBanner> {
  late ScrollController _scrollController;
  Timer? _autoScrollTimer;
  Timer? _resumeTimer;
  bool _userInteracting = false;
  int _activeDot = 0;

  static const double _cardWidth = 256.0;
  static const double _cardGap = 10.0;
  static const int _loopRepeatFactor = 400;
  static const int _initialCycle = 100;

  double get _step => _cardWidth + _cardGap;

  @override
  void initState() {
    super.initState();
    final double initialOffset = widget.items.length > 1
        ? _initialCycle * widget.items.length * _step
        : 0.0;
    _scrollController = ScrollController(initialScrollOffset: initialOffset);
    _scrollController.addListener(_onScroll);
    _syncAutoScroll();
  }

  @override
  void didUpdateWidget(covariant DineGelsinBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool itemsOrderChanged =
        oldWidget.refreshToken != widget.refreshToken ||
        oldWidget.items.length != widget.items.length;
    if (itemsOrderChanged) {
      _activeDot = 0;
      _syncAutoScroll();
      if (widget.items.length > 1 && _scrollController.hasClients) {
        final target = _initialCycle * widget.items.length * _step;
        _scrollController.jumpTo(target);
      } else if (_scrollController.hasClients) {
        _scrollController.jumpTo(0.0);
      }
    }
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _resumeTimer?.cancel();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _syncAutoScroll() {
    _autoScrollTimer?.cancel();
    if (widget.items.length <= 1) return;
    _autoScrollTimer = Timer.periodic(const Duration(milliseconds: 3000), (_) {
      if (!mounted || _userInteracting || !_scrollController.hasClients) return;
      _scrollNext();
    });
  }

  void _pauseAutoScrollTemporarily() {
    _userInteracting = true;
    _resumeTimer?.cancel();
    _resumeTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) {
        _userInteracting = false;
      }
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients || widget.items.isEmpty) return;
    final int len = widget.items.length;
    if (len <= 1) return;
    final int rawIndex = (_scrollController.offset / _step).round();
    final int modIndex = ((rawIndex % len) + len) % len;
    final int mappedDot = modIndex.clamp(0, _dotCount - 1);
    if (mappedDot != _activeDot && mounted) {
      setState(() => _activeDot = mappedDot);
    }
  }

  int get _dotCount => widget.items.length.clamp(1, 5);

  void _scrollNext() {
    if (!_scrollController.hasClients || widget.items.length <= 1) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentOffset = _scrollController.offset;
    // Keep scrolling forward continuously without rewinding back to start
    if (currentOffset + _step >= maxScroll - _step * 2) {
      final double resetOffset = _initialCycle * widget.items.length * _step;
      _scrollController.jumpTo(resetOffset);
      _scrollController.animateTo(
        resetOffset + _step,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    final nextStepIndex = (currentOffset / _step).round() + 1;
    _scrollController.animateTo(
      nextStepIndex * _step,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
  }

  void _openAllPage() {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => DineGelsindePage(foods: widget.items),
      ),
    );
  }

  void _openFoodDetail(FoodWithRestaurant item) {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => FoodDetailPage(
          food: item.food,
          restaurantId: item.restaurantId,
          restaurantName: item.restaurantName,
          minOrderAmount: item.minOrderAmount,
          deliveryFee: item.deliveryFee,
          restaurantIsOpen: item.restaurantIsOpen,
          deliveryTime: item.deliveryTime,
          goToCartOnAdd: true,
        ),
      ),
    );
  }

  String _formatPrice(double val) {
    return val % 1 == 0 ? val.toInt().toString() : val.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();

    final langProvider = context.watch<LanguageProvider>();
    final lang = langProvider.selectedLang;
    final String sectionTitle = lang == 'RU'
        ? "Только в Gelsin"
        : (lang == 'TR' ? "Sadece Gelsin'de" : "Diňe Gelsin'de");
    final String allLabel = langProvider.translate('all');
    final bool hasMultiple = widget.items.length > 1;
    final int len = widget.items.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Section Header
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.workspace_premium_rounded, color: Color(0xFF531ABF), size: 19),
                  const SizedBox(width: 5),
                  Text(
                    sectionTitle,
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.w700,
                      fontSize: 16.5,
                      height: 1.3,
                      color: const Color(0xFF130A2A),
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: _openAllPage,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "$allLabel ($len)",
                      style: GoogleFonts.nunito(
                        color: const Color(0xFF5D3EBC),
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(Icons.chevron_right_rounded, color: Color(0xFF5D3EBC), size: 17),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Continuous Frosted-Ice Horizontal Cards
        SizedBox(
          height: 118,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final double effectiveCardWidth = hasMultiple
                  ? _cardWidth
                  : (constraints.maxWidth - 32).clamp(220.0, 420.0);
              return Listener(
                onPointerDown: (_) => _pauseAutoScrollTemporarily(),
                onPointerUp: (_) => _pauseAutoScrollTemporarily(),
                child: ListView.separated(
                  controller: _scrollController,
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
                  itemCount: hasMultiple ? len * _loopRepeatFactor : 1,
                  separatorBuilder: (_, _) => const SizedBox(width: _cardGap),
                  itemBuilder: (context, index) {
                    final item = widget.items[index % len];
                    return _buildFrostedCard(
                      item: item,
                      width: effectiveCardWidth,
                      exclusiveLabel: sectionTitle,
                    );
                  },
                ),
              );
            },
          ),
        ),

        if (hasMultiple)
          Padding(
            padding: const EdgeInsets.only(top: 5, bottom: 2),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_dotCount, (i) {
                final active = i == _activeDot;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.symmetric(horizontal: 2.5),
                  width: active ? 12 : 5,
                  height: 4,
                  decoration: BoxDecoration(
                    color: active ? const Color(0xFF531ABF) : const Color(0xFFD8CCFA),
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }

  Widget _buildFrostedCard({
    required FoodWithRestaurant item,
    required double width,
    required String exclusiveLabel,
  }) {
    final food = item.food;
    final int discount = food.discountPercent;
    final double oldPrice = food.oldPrice ?? food.price;

    return GestureDetector(
      onTap: () => _openFoodDetail(item),
      child: Container(
        width: width,
        decoration: BoxDecoration(
          // Frosted-ice glass feel ("buz gibi")
          gradient: const LinearGradient(
            colors: [
              Color(0xFFFFFFFF),
              Color(0xFFF2F8FF),
              Color(0xFFEAF4FF),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: const Color(0xFFBAE6FD).withValues(alpha: 0.85),
            width: 1.3,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF38BDF8).withValues(alpha: 0.14),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
            BoxShadow(
              color: const Color(0xFF4B1BBF).withValues(alpha: 0.05),
              blurRadius: 6,
              offset: const Offset(0, 1.5),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Subtle glossy ice-sheen highlight on top edge
            Positioned(
              left: 8,
              right: 8,
              top: 1,
              height: 18,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.85),
                      Colors.white.withValues(alpha: 0.0),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(6.5),
              child: Row(
                children: [
                  // Square Left Food Photo with crisp ice border
                  AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: Colors.white, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0284C7).withValues(alpha: 0.12),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Container(
                        color: const Color(0xFFF8FAFC),
                        child: _buildImage(food.imageUrl),
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),

                  // Right Details: Badge, Prominent Shop Name, Dish Name, Clear Old/New Price
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // [Crown Diňe Gelsin'de  -%XX] Badge
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF4312A8), Color(0xFF5E23D8)],
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.workspace_premium_rounded, size: 11, color: Color(0xFFFFD500)),
                                  const SizedBox(width: 3),
                                  Flexible(
                                    child: Text(
                                      exclusiveLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.nunito(
                                        color: Colors.white,
                                        fontSize: 9.2,
                                        fontWeight: FontWeight.w800,
                                        height: 1.05,
                                      ),
                                    ),
                                  ),
                                  if (discount > 0) ...[
                                    const SizedBox(width: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFD500),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        "-%$discount",
                                        style: GoogleFonts.nunito(
                                          color: const Color(0xFF2B0F6B),
                                          fontSize: 8.8,
                                          fontWeight: FontWeight.w900,
                                          height: 1.0,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 3.5),
                            // Prominent Restaurant Name
                            Row(
                              children: [
                                const Icon(Icons.storefront_rounded, size: 11.5, color: Color(0xFF531ABF)),
                                const SizedBox(width: 3.5),
                                Expanded(
                                  child: Text(
                                    item.restaurantName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.nunito(
                                      color: const Color(0xFF3B128C),
                                      fontSize: 10.8,
                                      fontWeight: FontWeight.w800,
                                      height: 1.08,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 1.5),
                            // Dish Title
                            Text(
                              food.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.nunito(
                                color: const Color(0xFF0F172A),
                                fontSize: 13.0,
                                fontWeight: FontWeight.w900,
                                height: 1.1,
                              ),
                            ),
                          ],
                        ),
                        // Clear Old Price (crisp slate + bold red strikethrough) & Bold New Price Pill
                        Row(
                          children: [
                            if (oldPrice > food.price)
                              Text(
                                "${_formatPrice(oldPrice)} TMT",
                                style: GoogleFonts.nunito(
                                  color: const Color(0xFF475569),
                                  fontSize: 11.4,
                                  fontWeight: FontWeight.w800,
                                  decoration: TextDecoration.lineThrough,
                                  decorationColor: const Color(0xFFEF4444),
                                  decorationThickness: 2.2,
                                ),
                              ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2.8),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF4B1BBF), Color(0xFF6D28D9)],
                                ),
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF531ABF).withValues(alpha: 0.22),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1.5),
                                  ),
                                ],
                              ),
                              child: Text(
                                "${_formatPrice(food.price)} TMT",
                                style: GoogleFonts.nunito(
                                  color: Colors.white,
                                  fontSize: 11.2,
                                  fontWeight: FontWeight.w900,
                                  height: 1.05,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImage(String rawUrl) {
    final cleanUrl = rawUrl.trim();
    if (cleanUrl.startsWith('http://') || cleanUrl.startsWith('https://')) {
      if (kIsWeb) {
        return Image.network(
          cleanUrl,
          fit: BoxFit.cover,
          cacheWidth: 260,
          errorBuilder: (_, _, _) => _placeholder(),
        );
      }
      return CachedNetworkImage(
        imageUrl: cleanUrl,
        fit: BoxFit.cover,
        memCacheWidth: 240,
        memCacheHeight: 240,
        placeholder: (_, _) => Container(color: const Color(0xFFF3F0FF)),
        errorWidget: (_, _, _) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      color: const Color(0xFFF3E8FF),
      child: const Center(
        child: Icon(Icons.fastfood_rounded, color: Color(0xFF531ABF), size: 24),
      ),
    );
  }
}
