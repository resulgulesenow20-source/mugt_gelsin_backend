import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/core/utils/app_navigator.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/presentation/common/widgets/hover_wrapper.dart';
import 'package:mugut_gelsin/providers/cart_provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:mugut_gelsin/widgets/cart_dialogs.dart';
import 'package:provider/provider.dart';

class HorizontalFoodList extends StatefulWidget {
  final List<FoodWithRestaurant> items;
  final Function(FoodWithRestaurant)? onItemTap;
  final int refreshToken;

  const HorizontalFoodList({
    super.key,
    required this.items,
    this.onItemTap,
    this.refreshToken = 0,
  });

  @override
  State<HorizontalFoodList> createState() => _HorizontalFoodListState();
}

class _HorizontalFoodListState extends State<HorizontalFoodList> {
  final ScrollController _scrollController = ScrollController();

  @override
  void didUpdateWidget(covariant HorizontalFoodList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken && _scrollController.hasClients) {
      _scrollController.jumpTo(0.0);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 232,
      child: ListView.builder(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
        itemCount: widget.items.length,
        itemBuilder: (context, index) {
          final item = widget.items[index];
          return _SaylananlarFoodCard(
            item: item,
            index: index,
            onTap: widget.onItemTap != null ? () => widget.onItemTap!(item) : null,
          );
        },
      ),
    );
  }
}

class _SaylananlarFoodCard extends StatefulWidget {
  final FoodWithRestaurant item;
  final int index;
  final VoidCallback? onTap;

  const _SaylananlarFoodCard({
    required this.item,
    required this.index,
    this.onTap,
  });

  @override
  State<_SaylananlarFoodCard> createState() => _SaylananlarFoodCardState();
}

class _SaylananlarFoodCardState extends State<_SaylananlarFoodCard> {
  final GlobalKey _imageKey = GlobalKey();

  ({IconData icon, String label}) _getBadgeData(String lang) {
    final slot = widget.index % 3;
    if (slot == 0) {
      return (
        icon: Icons.restaurant_menu_rounded,
        label: lang == 'RU'
            ? 'Традиционный вкус'
            : (lang == 'TR'
                ? 'Geleneksel lezzet'
                : (lang == 'EN' ? 'Traditional taste' : 'Milli tagam')),
      );
    }
    if (slot == 1) {
      return (
        icon: Icons.groups_rounded,
        label: lang == 'RU'
            ? 'Часто выбирают'
            : (lang == 'TR'
                ? 'En çok seçilen'
                : (lang == 'EN' ? 'Most popular' : 'Iň köp saýlanan')),
      );
    }
    return (
      icon: Icons.workspace_premium_rounded,
      label: lang == 'RU'
          ? 'От шеф-повара'
          : (lang == 'TR'
              ? 'Şefin özel tarifi'
              : (lang == 'EN' ? "Chef's special" : 'Aşpeziň tagamy')),
    );
  }

  void _showAddedSnackBar(BuildContext context, LanguageProvider langProvider) {
    final lang = langProvider.selectedLang;
    final messenger = ScaffoldMessenger.of(context);
    final rootNav = Navigator.of(context, rootNavigator: true);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          lang == 'RU'
              ? 'Добавлено в корзину!'
              : (lang == 'TR' ? 'Sepete eklendi!' : 'Sebede goşuldy!'),
        ),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF703DEB),
        action: SnackBarAction(
          label: lang == 'RU'
              ? 'В корзину'
              : (lang == 'TR' ? 'Sepete git' : 'Sebede git'),
          textColor: const Color(0xFFFFD500),
          onPressed: () {
            AppNavigator.openCart(context, rootNavigator: rootNav, messenger: messenger);
          },
        ),
      ),
    );
  }

  Widget _buildFoodPhoto(String url, bool isOpen) {
    final cleanUrl = url.trim();
    final isHttp = cleanUrl.startsWith('http://') || cleanUrl.startsWith('https://');
    final isAsset = cleanUrl.startsWith('assets/');

    Widget placeholder() => Container(
          color: const Color(0xFFF8FAFC),
          child: const Center(
            child: Icon(
              Icons.lunch_dining_rounded,
              color: Color(0xFFCBD5E1),
              size: 38,
            ),
          ),
        );

    final Widget imageWidget = isHttp
        ? (kIsWeb
            ? Image.network(
                cleanUrl,
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.cover,
                alignment: Alignment.center,
                cacheWidth: 360,
                filterQuality: FilterQuality.medium,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return Container(
                    color: const Color(0xFFF8FAFC),
                    child: const Center(
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF703DEB),
                        ),
                      ),
                    ),
                  );
                },
                errorBuilder: (_, _, _) => placeholder(),
              )
            : CachedNetworkImage(
                imageUrl: cleanUrl,
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.cover,
                alignment: Alignment.center,
                memCacheWidth: 360,
                memCacheHeight: 280,
                placeholder: (_, _) => Container(
                  color: const Color(0xFFF8FAFC),
                  child: const Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF703DEB),
                      ),
                    ),
                  ),
                ),
                errorWidget: (_, _, _) => placeholder(),
              ))
        : (isAsset
            ? Image.asset(
                cleanUrl,
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.cover,
                alignment: Alignment.center,
                filterQuality: FilterQuality.high,
                cacheWidth: kIsWeb ? null : 360,
                errorBuilder: (_, _, _) => placeholder(),
              )
            : placeholder());

    if (isOpen) return imageWidget;
    return Opacity(opacity: 0.55, child: imageWidget);
  }

  void _onAddTap(BuildContext context, LanguageProvider langProvider) {
    final item = widget.item;
    final food = item.food;
    if (!item.restaurantIsOpen) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(langProvider.get('shop_closed_warning')),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final cartProvider = context.read<CartProvider>();
    if (cartProvider.canAddToCart(item.restaurantId)) {
      cartProvider.addToCart(
        food,
        restaurantId: item.restaurantId,
        restaurantName: item.restaurantName,
        minOrderAmount: item.minOrderAmount,
        deliveryFee: item.deliveryFee,
      );
      final navProvider = context.read<NavigationProvider>();
      if (navProvider.runAddToCartAnimation != null) {
        navProvider.runAddToCartAnimation!(_imageKey);
      }
      _showAddedSnackBar(context, langProvider);
    } else {
      CartDialogs.showDifferentRestaurantDialog(
        context: context,
        food: food,
        restaurantId: item.restaurantId,
        restaurantName: item.restaurantName,
        minOrderAmount: item.minOrderAmount,
        deliveryFee: item.deliveryFee,
        onSuccess: () {
          final navProvider = context.read<NavigationProvider>();
          if (navProvider.runAddToCartAnimation != null) {
            navProvider.runAddToCartAnimation!(_imageKey);
          }
          _showAddedSnackBar(context, langProvider);
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = context.watch<LanguageProvider>();
    final item = widget.item;
    final food = item.food;
    final bool hasDiscount = food.oldPrice != null && food.oldPrice! > food.price;
    final int discountPct = hasDiscount
        ? (((food.oldPrice! - food.price) / food.oldPrice!) * 100).round()
        : 0;
    final String priceStr =
        food.price % 1 == 0 ? food.price.toInt().toString() : food.price.toStringAsFixed(2);
    final String oldPriceStr = hasDiscount
        ? (food.oldPrice! % 1 == 0
            ? food.oldPrice!.toInt().toString()
            : food.oldPrice!.toStringAsFixed(2))
        : '';

    final int reviewCount = item.restaurantReviewCount ?? 0;
    final double parsedRating = double.tryParse((item.restaurantRating ?? '').trim()) ?? 0.0;
    final String ratingText = (reviewCount > 0 && parsedRating > 0)
        ? parsedRating.toStringAsFixed(1)
        : '0.0';

    final badge = _getBadgeData(langProvider.selectedLang);

    return HoverWrapper(
      child: Container(
        width: 162,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFFEDE9F8),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1F0A54).withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Full-Bleed Food Photo + Flush Top-Left Discount & Bottom-Left Tag Pill
                SizedBox(
                  height: 136,
                  width: double.infinity,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(19.5)),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Container(
                          key: _imageKey,
                          width: double.infinity,
                          height: double.infinity,
                          decoration: const BoxDecoration(color: Color(0xFFF8FAFC)),
                          child: _buildFoodPhoto(food.imageUrl, item.restaurantIsOpen),
                        ),
                        // Subtle bottom dark scrim so the purple pill pops cleanly
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: 40,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.40),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // Top-left Yellow Discount Badge (-%33) flush to corner
                        if (hasDiscount)
                          Positioned(
                            top: 0,
                            left: 0,
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(9, 4, 8, 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFD400),
                                borderRadius: const BorderRadius.only(
                                  bottomRight: Radius.circular(11),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.16),
                                    blurRadius: 5,
                                    offset: const Offset(0, 1.5),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.local_fire_department_rounded,
                                    size: 12,
                                    color: Color(0xFF1A0B3B),
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    '-%$discountPct',
                                    style: GoogleFonts.nunito(
                                      color: const Color(0xFF1A0B3B),
                                      fontWeight: FontWeight.w900,
                                      fontSize: 11.5,
                                      height: 1.0,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        // Bottom-left Purple Highlight Tag flush to left & bottom edges
                        Positioned(
                          left: 0,
                          bottom: 0,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 150),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                              decoration: BoxDecoration(
                                color: const Color(0xFF703DEB),
                                borderRadius: const BorderRadius.only(
                                  topRight: Radius.circular(11),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.20),
                                    blurRadius: 5,
                                    offset: const Offset(0, -1),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(badge.icon, size: 11, color: Colors.white),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      badge.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.nunito(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 9.5,
                                        height: 1.05,
                                        letterSpacing: -0.1,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 2. Details + Rating + Price & Square '+' Button
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 5, 8, 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          food.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.nunito(
                            fontWeight: FontWeight.w900,
                            fontSize: 13.5,
                            color: const Color(0xFF160A3A),
                            letterSpacing: -0.3,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          item.restaurantName.isNotEmpty
                              ? item.restaurantName
                              : (food.description.isNotEmpty ? food.description : 'Gelsin'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.nunito(
                            color: const Color(0xFF64748B),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 2.5),
                        Row(
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              size: 13,
                              color: Color(0xFFFBBF24),
                            ),
                            const SizedBox(width: 2.5),
                            Text(
                              ratingText,
                              style: GoogleFonts.nunito(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF1E293B),
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 9,
                              margin: const EdgeInsets.symmetric(horizontal: 5),
                              color: const Color(0xFFCBD5E1),
                            ),
                            const Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 11,
                              color: Color(0xFF94A3B8),
                            ),
                            const SizedBox(width: 2.5),
                            Text(
                              '($reviewCount)',
                              style: GoogleFonts.nunito(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (hasDiscount)
                                    Text(
                                      '$oldPriceStr TMT',
                                      style: GoogleFonts.nunito(
                                        decoration: TextDecoration.lineThrough,
                                        decorationColor: const Color(0xFF94A3B8),
                                        color: const Color(0xFF64748B),
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        height: 1.0,
                                      ),
                                    ),
                                  Text(
                                    '$priceStr TMT',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.nunito(
                                      color: const Color(0xFF632FE6),
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15.5,
                                      height: 1.05,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: () => _onAddTap(context, langProvider),
                              child: Container(
                                width: 29,
                                height: 29,
                                decoration: BoxDecoration(
                                  color: item.restaurantIsOpen
                                      ? const Color(0xFF703DEB)
                                      : Colors.grey.shade400,
                                  borderRadius: BorderRadius.circular(8.5),
                                  boxShadow: item.restaurantIsOpen
                                      ? [
                                          BoxShadow(
                                            color: const Color(0xFF703DEB).withValues(alpha: 0.26),
                                            blurRadius: 6,
                                            offset: const Offset(0, 2.5),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Icon(
                                  item.restaurantIsOpen
                                      ? Icons.add_rounded
                                      : Icons.lock_outline_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
