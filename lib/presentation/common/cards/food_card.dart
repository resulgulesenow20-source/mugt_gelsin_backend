import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/providers/cart_provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/presentation/common/widgets/hover_wrapper.dart';
import 'package:mugut_gelsin/core/utils/app_navigator.dart';
import 'package:mugut_gelsin/pages/restaurant/food_detail_page.dart';
import 'package:mugut_gelsin/widgets/cart_dialogs.dart';

class FoodCard extends StatelessWidget {
  final Food food;
  final String? restaurantId;
  final String? restaurantName;
  final double? minOrderAmount;
  final double? deliveryFee;
  final bool restaurantIsOpen;
  final String? deliveryTime;
  final VoidCallback? onTap;
  final bool showRestaurantName;
  final double imageSize;
  final bool goToCartOnAdd;

  final GlobalKey _imageKey = GlobalKey();

  FoodCard({
    super.key,
    required this.food,
    this.restaurantId,
    this.restaurantName,
    this.minOrderAmount,
    this.deliveryFee,
    this.restaurantIsOpen = true,
    this.deliveryTime,
    this.onTap,
    this.showRestaurantName = false,
    this.imageSize = 94,
    this.goToCartOnAdd = false,
  });

  void _showAddedToCartSnackBar(BuildContext context, LanguageProvider langProvider) {
    final lang = langProvider.selectedLang;
    final messenger = ScaffoldMessenger.of(context);
    final rootNav = Navigator.of(context, rootNavigator: true);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(lang == 'RU' ? "Добавлено в корзину!" : (lang == 'TR' ? "Sepete eklendi!" : "Sebede goşuldy!")),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF703DEB),
        action: SnackBarAction(
          label: lang == 'RU' ? "В корзину" : (lang == 'TR' ? "Sepete git" : "Sebede git"),
          textColor: const Color(0xFFFFD500),
          onPressed: () {
            AppNavigator.openCart(context, rootNavigator: rootNav, messenger: messenger);
          },
        ),
      ),
    );
  }

  Widget _buildSmartImage(String url) {
    final cleanUrl = url.trim();
    final isHttp = cleanUrl.startsWith('https://') || cleanUrl.startsWith('http://');
    final isAsset = cleanUrl.startsWith('assets/');

    final imageWidget = isHttp
        ? (kIsWeb
            ? Image.network(
                cleanUrl,
                width: imageSize,
                height: imageSize,
                fit: BoxFit.cover,
                alignment: Alignment.center,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return Container(
                    width: imageSize,
                    height: imageSize,
                    color: Colors.white,
                    child: const Center(
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D3EBC)),
                      ),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) => _errorWidget(),
              )
            : CachedNetworkImage(
                imageUrl: cleanUrl,
                width: imageSize,
                height: imageSize,
                fit: BoxFit.cover,
                alignment: Alignment.center,
                memCacheWidth: 200,
                memCacheHeight: 200,
                errorWidget: (context, u, error) => _errorWidget(),
                placeholder: (context, u) => Container(
                  width: imageSize,
                  height: imageSize,
                  color: Colors.white,
                  child: const Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D3EBC)),
                    ),
                  ),
                ),
              ))
        : (isAsset
            ? Image.asset(
                cleanUrl,
                width: imageSize,
                height: imageSize,
                fit: BoxFit.cover,
                alignment: Alignment.center,
                cacheWidth: kIsWeb ? null : 200,
                cacheHeight: kIsWeb ? null : 200,
                errorBuilder: (context, error, stackTrace) => _errorWidget(),
              )
            : _errorWidget());

    final bool canDisplayActive = restaurantIsOpen && food.isAvailable && food.inStock;
    if (canDisplayActive) {
      return imageWidget;
    } else {
      return Opacity(
        opacity: 0.50,
        child: imageWidget,
      );
    }
  }

  Widget _errorWidget() {
    return Container(
      width: imageSize,
      height: imageSize,
      color: const Color(0xFFF8FAFC),
      child: const Center(
        child: Icon(Icons.lunch_dining_rounded, color: Color(0xFFCBD5E1), size: 34),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);

    return HoverWrapper(
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFFF1F5F9),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap ?? () {
                Navigator.of(context, rootNavigator: true).push(
                  MaterialPageRoute(
                    builder: (context) => FoodDetailPage(
                      food: food,
                      restaurantId: restaurantId,
                      restaurantName: restaurantName,
                      minOrderAmount: minOrderAmount,
                      deliveryFee: deliveryFee,
                      restaurantIsOpen: restaurantIsOpen,
                      deliveryTime: deliveryTime,
                      goToCartOnAdd: goToCartOnAdd,
                    ),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Image (94x94 px, 13px corner radius)
                    Hero(
                      tag: 'food_${food.id}_$restaurantId',
                      child: Container(
                        key: _imageKey,
                        width: imageSize,
                        height: imageSize,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(13),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              _buildSmartImage(food.imageUrl),
                              if (food.oldPrice != null && food.oldPrice! > food.price)
                                Positioned(
                                  top: 4,
                                  left: 4,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1.5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE11D48),
                                      borderRadius: BorderRadius.circular(4),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFFE11D48).withValues(alpha: 0.3),
                                          blurRadius: 3,
                                          offset: const Offset(0, 1),
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      "-%${(((food.oldPrice! - food.price) / food.oldPrice!) * 100).round()}",
                                      style: GoogleFonts.nunito(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 9,
                                      ),
                                    ),
                                  ),
                                ),
                              if (!food.isAvailable || !food.inStock)
                                Positioned.fill(
                                  child: Container(
                                    color: Colors.black.withValues(alpha: 0.40),
                                    alignment: Alignment.center,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFDC2626),
                                        borderRadius: BorderRadius.circular(6),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.3),
                                            blurRadius: 4,
                                            offset: const Offset(0, 1),
                                          ),
                                        ],
                                      ),
                                      child: Text(
                                        langProvider.selectedLang == 'RU'
                                            ? 'НЕТ'
                                            : (langProvider.selectedLang == 'TR' ? 'TÜKENDİ' : 'ÝOK'),
                                        style: GoogleFonts.nunito(
                                          color: Colors.white,
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 0.4,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Details
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (food.isGelsinExclusive && food.exclusiveApproved)
                            Container(
                              margin: const EdgeInsets.only(bottom: 3),
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF4312A8), Color(0xFF5E23D8)],
                                ),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.workspace_premium_rounded, size: 11, color: Color(0xFFFFD500)),
                                  const SizedBox(width: 3),
                                  Text(
                                    langProvider.selectedLang == 'RU'
                                        ? "Только в Gelsin"
                                        : (langProvider.selectedLang == 'TR' ? "Sadece Gelsin'de" : "Diňe Gelsin'de"),
                                    style: GoogleFonts.nunito(
                                      color: Colors.white,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  if (food.discountPercent > 0) ...[
                                    const SizedBox(width: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0.5),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFD500),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        "-%${food.discountPercent}",
                                        style: GoogleFonts.nunito(
                                          color: const Color(0xFF2B0F6B),
                                          fontSize: 8.5,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            )
                          else if (food.isCampaign)
                            Container(
                              margin: const EdgeInsets.only(bottom: 2),
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3E8FF),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.local_fire_department, size: 10, color: Color(0xFF5D3EBC)),
                                  const SizedBox(width: 2),
                                  Text(
                                    langProvider.selectedLang == 'RU' ? "Популярное" : "Meşhur",
                                    style: GoogleFonts.nunito(
                                      color: const Color(0xFF5D3EBC),
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (showRestaurantName && restaurantName != null) ...[
                            Text(
                              restaurantName!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.nunito(
                                color: const Color(0xFF475569),
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 1),
                          ],
                          Text(
                            food.name,
                            style: GoogleFonts.nunito(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: const Color(0xFF0F172A),
                              letterSpacing: -0.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (food.description.isNotEmpty) ...[
                            const SizedBox(height: 1),
                            Text(
                              food.description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.nunito(
                                color: const Color(0xFF334155),
                                height: 1.15,
                                fontWeight: FontWeight.w500,
                                fontSize: 11.0,
                              ),
                            ),
                          ],
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              const Icon(Icons.access_time_rounded, size: 11, color: Color(0xFF475569)),
                              const SizedBox(width: 3),
                              Text(
                                Restaurant.formatDeliveryTime(deliveryTime, langProvider.selectedLang),
                                style: GoogleFonts.nunito(fontSize: 10, color: const Color(0xFF1E293B), fontWeight: FontWeight.w600),
                              ),
                              const Spacer(),
                              if (food.oldPrice != null && food.oldPrice! > food.price)
                                Padding(
                                  padding: const EdgeInsets.only(right: 5),
                                  child: Text(
                                    "${food.oldPrice! % 1 == 0 ? food.oldPrice!.toInt() : food.oldPrice}",
                                    style: GoogleFonts.nunito(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w500,
                                      color: const Color(0xFF64748B),
                                      decoration: TextDecoration.lineThrough,
                                    ),
                                  ),
                                ),
                              Text(
                                "${food.price % 1 == 0 ? food.price.toInt() : food.price} TMT",
                                style: GoogleFonts.nunito(
                                  fontSize: (food.oldPrice != null && food.oldPrice! > food.price) ? 15.0 : 13.5,
                                  fontWeight: FontWeight.w900,
                                  color: (food.oldPrice != null && food.oldPrice! > food.price)
                                      ? const Color(0xFFE11D48)
                                      : const Color(0xFF5D3EBC),
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () {
                                  if (!restaurantIsOpen) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(langProvider.get('shop_closed_warning')),
                                        backgroundColor: AppColors.error,
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                    return;
                                  }

                                  if (!food.isAvailable || !food.inStock) {
                                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          langProvider.selectedLang == 'RU'
                                              ? "Этот товар временно закончился."
                                              : (langProvider.selectedLang == 'TR'
                                                  ? "Bu ürün stokta tükenmiştir."
                                                  : "Bu haryt wagtlaýynça gutardy."),
                                        ),
                                        backgroundColor: AppColors.error,
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                    return;
                                  }

                                  final cartProvider = context.read<CartProvider>();
                                  final rootNav = Navigator.of(context, rootNavigator: true);
                                  final messenger = ScaffoldMessenger.of(context);

                                  if (cartProvider.canAddToCart(restaurantId)) {
                                      cartProvider.addToCart(
                                        food,
                                        restaurantId: restaurantId,
                                        restaurantName: restaurantName,
                                        minOrderAmount: minOrderAmount,
                                        deliveryFee: deliveryFee,
                                      );

                                      if (goToCartOnAdd) {
                                        AppNavigator.openCart(context, rootNavigator: rootNav, messenger: messenger);
                                      } else {
                                        final navProvider = context.read<NavigationProvider>();
                                        if (navProvider.runAddToCartAnimation != null) {
                                          navProvider.runAddToCartAnimation!(_imageKey);
                                        }
                                        _showAddedToCartSnackBar(context, langProvider);
                                      }
                                    } else {
                                      CartDialogs.showDifferentRestaurantDialog(
                                        context: context,
                                        food: food,
                                        restaurantId: restaurantId,
                                        restaurantName: restaurantName,
                                        minOrderAmount: minOrderAmount,
                                        deliveryFee: deliveryFee,
                                        onSuccess: () {
                                          if (goToCartOnAdd) {
                                            AppNavigator.openCart(context, rootNavigator: rootNav, messenger: messenger);
                                          } else {
                                            final navProvider = context.read<NavigationProvider>();
                                            if (navProvider.runAddToCartAnimation != null) {
                                              navProvider.runAddToCartAnimation!(_imageKey);
                                            }
                                            _showAddedToCartSnackBar(context, langProvider);
                                          }
                                        },
                                      );
                                    }
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(4.5),
                                  decoration: BoxDecoration(
                                    color: (restaurantIsOpen && food.isAvailable && food.inStock)
                                        ? const Color(0xFF5D3EBC)
                                        : Colors.grey.shade400,
                                    borderRadius: BorderRadius.circular(7),
                                    boxShadow: (restaurantIsOpen && food.isAvailable && food.inStock)
                                        ? [
                                            BoxShadow(
                                              color: const Color(0xFF5D3EBC).withValues(alpha: 0.28),
                                              blurRadius: 5,
                                              offset: const Offset(0, 2),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Icon(
                                    (!restaurantIsOpen)
                                        ? Icons.lock_outline
                                        : ((food.isAvailable && food.inStock) ? Icons.add_rounded : Icons.block_rounded),
                                    color: Colors.white,
                                    size: 15,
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
            ),
          ),
        ),
      );
  }
}
