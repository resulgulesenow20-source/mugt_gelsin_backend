import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:mugut_gelsin/models/campaign_model.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/models/top_category_model.dart';
import 'package:mugut_gelsin/pages/home/widgets/category_list.dart';
import 'package:mugut_gelsin/pages/home/widgets/restaurant_grid.dart';
import 'package:mugut_gelsin/pages/restaurant/food_detail_page.dart';
import 'package:mugut_gelsin/presentation/common/cards/food_card.dart';
import 'package:mugut_gelsin/presentation/common/widgets/restaurant_rating_text.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/utils/search_engine.dart';
import 'package:provider/provider.dart';

enum SearchResultTab { all, restaurants, foods }

enum SearchSortMode { relevance, priceAsc, ratingDesc }

/// Discovery view shown when the user opens home search with an empty query.
class HomeSearchDiscovery extends StatelessWidget {
  final List<String> recentSearches;
  final List<Restaurant> quickRestaurants;
  final List<TopCategory> topCategories;
  final double? userLat;
  final double? userLng;
  final String? currentRegion;
  final String? currentDistrict;
  final ValueChanged<String> onSelectQuery;
  final ValueChanged<String>? onSelectCategory;
  final ValueChanged<String> onRemoveRecent;
  final VoidCallback onClearRecent;
  final ValueChanged<Restaurant> onTapRestaurant;
  final VoidCallback onDismiss;

  const HomeSearchDiscovery({
    super.key,
    required this.recentSearches,
    required this.quickRestaurants,
    this.topCategories = const [],
    this.userLat,
    this.userLng,
    this.currentRegion,
    this.currentDistrict,
    required this.onSelectQuery,
    this.onSelectCategory,
    required this.onRemoveRecent,
    required this.onClearRecent,
    required this.onTapRestaurant,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context).selectedLang;
    final isRu = lang == 'RU';
    final isTr = lang == 'TR';

    final popularTags = SearchEngine.extractPopularTags(
      restaurants: quickRestaurants,
      topCategories: topCategories,
      maxCount: 10,
    );
    final featuredFoods = SearchEngine.extractFeaturedFoods(
      restaurants: quickRestaurants,
      maxCount: 10,
    );
    final openQuick = quickRestaurants.where((r) => r.isOpen).take(10).toList();
    final Map<String, Restaurant> resById = {
      for (final r in quickRestaurants) r.id: r,
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (recentSearches.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.history_rounded, size: 17, color: Color(0xFF531ABF)),
                    const SizedBox(width: 6),
                    Text(
                      isRu ? 'Недавние запросы' : (isTr ? 'Son Aramalar' : 'Soňky gözlegler'),
                      style: GoogleFonts.nunito(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF130A2A),
                      ),
                    ),
                  ],
                ),
                InkWell(
                  onTap: onClearRecent,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    child: Text(
                      isRu ? 'Очистить' : (isTr ? 'Temizle' : 'Arassala'),
                      style: GoogleFonts.nunito(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF5D3EBC),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: recentSearches.map((q) {
                return Material(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => onSelectQuery(q),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(11, 6, 7, 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.access_time_rounded, size: 13.5, color: Color(0xFF64748B)),
                          const SizedBox(width: 5),
                          Text(
                            q,
                            style: GoogleFonts.nunito(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF1E293B),
                            ),
                          ),
                          const SizedBox(width: 4),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => onRemoveRecent(q),
                            child: const Padding(
                              padding: EdgeInsets.all(2),
                              child: Icon(Icons.close_rounded, size: 14, color: Color(0xFF94A3B8)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
          ],

          // Header row with Popular Searches title + reliable Dismiss button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.local_fire_department_rounded, size: 18, color: Color(0xFFF59E0B)),
                  const SizedBox(width: 6),
                  Text(
                    isRu ? 'Популярные категории' : (isTr ? 'Popüler Kategoriler' : 'Meşhur gözlegler'),
                    style: GoogleFonts.nunito(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF130A2A),
                    ),
                  ),
                ],
              ),
              Material(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: onDismiss,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.close_rounded, size: 14, color: Color(0xFF475569)),
                        const SizedBox(width: 4),
                        Text(
                          isRu ? 'Закрыть' : (isTr ? 'Kapat' : 'Ýap'),
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (popularTags.isNotEmpty)
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: popularTags.map((tag) {
                final String displayTitle = tag.label.isNotEmpty
                    ? tag.label[0].toUpperCase() + tag.label.substring(1)
                    : tag.label;
                final String? localAsset =
                    CategoryList.getLocalAssetForCategory(tag.query) ??
                    CategoryList.getLocalAssetForCategory(tag.label);

                return Material(
                  color: const Color(0xFFF3EEFF),
                  borderRadius: BorderRadius.circular(24),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () => (onSelectCategory ?? onSelectQuery)(tag.query),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(11, 8.5, 12, 8.5),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (tag.imageUrl != null && tag.imageUrl!.isNotEmpty)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(13),
                              child: _QuickThumb(url: tag.imageUrl!, size: 25),
                            )
                          else if (localAsset != null)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(13),
                              child: Image.asset(
                                localAsset,
                                width: 25,
                                height: 25,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => Icon(
                                  CategoryList.getCategoryIcon(tag.query, tag.label),
                                  size: 19,
                                  color: const Color(0xFF531ABF),
                                ),
                              ),
                            )
                          else
                            Icon(
                              CategoryList.getCategoryIcon(tag.query, tag.label),
                              size: 19,
                              color: const Color(0xFF531ABF),
                            ),
                          const SizedBox(width: 7),
                          Text(
                            displayTitle,
                            style: GoogleFonts.nunito(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF3B128C),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.82),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${tag.matchCount}',
                              style: GoogleFonts.nunito(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF531ABF),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),

          if (featuredFoods.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              isRu ? 'Популярные блюда' : (isTr ? 'Öne Çıkan Ürünler' : 'Meşhur tagamlar'),
              style: GoogleFonts.nunito(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF130A2A),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 132,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: featuredFoods.length,
                separatorBuilder: (context, index) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final item = featuredFoods[index];
                  final food = item.food;
                  final res = resById[item.restaurantId];
                  final double? fee = res?.getEffectiveDeliveryFee(
                    userLat,
                    userLng,
                    userRegion: currentRegion,
                    userDistrict: currentDistrict,
                  );
                  final hasDiscount = food.oldPrice != null && food.oldPrice! > food.price;
                  final priceStr = food.price % 1 == 0
                      ? food.price.toInt().toString()
                      : food.price.toStringAsFixed(2);

                  return Material(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        Navigator.of(context, rootNavigator: true).push(
                          MaterialPageRoute(
                            builder: (_) => FoodDetailPage(
                              food: food,
                              restaurantId: item.restaurantId,
                              restaurantName: item.restaurantName,
                              minOrderAmount: item.minOrderAmount,
                              deliveryFee: fee,
                              restaurantIsOpen: item.restaurantIsOpen,
                              deliveryTime: item.deliveryTime,
                            ),
                          ),
                        );
                      },
                      child: SizedBox(
                        width: 130,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
                                  child: _QuickThumb(url: food.imageUrl, width: 130, height: 68, isFood: true),
                                ),
                                if (hasDiscount)
                                  Positioned(
                                    top: 5,
                                    left: 5,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE11D48),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '-%${(((food.oldPrice! - food.price) / food.oldPrice!) * 100).round()}',
                                        style: GoogleFonts.nunito(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(8, 5, 8, 6),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    food.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.nunito(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF0F172A),
                                    ),
                                  ),
                                  Text(
                                    item.restaurantName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.nunito(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF64748B),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$priceStr TMT',
                                    style: GoogleFonts.nunito(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                      color: hasDiscount ? const Color(0xFFE11D48) : const Color(0xFF531ABF),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],

          if (openQuick.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              isRu ? 'Быстрый переход к ресторанам' : (isTr ? 'Restoranlara Hızlı Geçiş' : 'Restoranlara tiz geçiş'),
              style: GoogleFonts.nunito(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF130A2A),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 88,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: openQuick.length,
                separatorBuilder: (context, index) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final res = openQuick[index];
                  final activeZone = res.getActiveZone(
                    userLat,
                    userLng,
                    userRegion: currentRegion,
                    userDistrict: currentDistrict,
                  );
                  final displayTime = (activeZone != null && activeZone.deliveryTime.isNotEmpty)
                      ? activeZone.deliveryTime
                      : res.deliveryTime;
                  final effectiveFee = res.getEffectiveDeliveryFee(
                    userLat,
                    userLng,
                    userRegion: currentRegion,
                    userDistrict: currentDistrict,
                  );
                  final categoryLabel = SearchEngine.displayRestaurantCategory(res, lang);

                  return Material(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => onTapRestaurant(res),
                      child: Container(
                        width: 196,
                        padding: const EdgeInsets.all(8),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: _QuickThumb(url: res.imageUrl, size: 56),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    res.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.nunito(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF0F172A),
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    categoryLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.nunito(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF64748B),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      const Icon(Icons.star_rounded, size: 12.5, color: Color(0xFFFFB800)),
                                      const SizedBox(width: 2),
                                      RestaurantRatingText(
                                        restaurantId: res.id,
                                        docId: res.docId,
                                        rating: res.rating,
                                        style: GoogleFonts.nunito(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF1E293B),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          Restaurant.formatDeliveryTime(displayTime, lang),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.nunito(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: const Color(0xFF5D3EBC),
                                          ),
                                        ),
                                      ),
                                      if (effectiveFee <= 0)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFFD500),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            isRu ? 'Беспл.' : (isTr ? 'Ücretsiz' : 'Mugt'),
                                            style: GoogleFonts.nunito(
                                              fontSize: 9,
                                              fontWeight: FontWeight.w900,
                                              color: const Color(0xFF1E0A4E),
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
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickThumb extends StatelessWidget {
  final String url;
  final double? size;
  final double? width;
  final double? height;
  final bool isFood;

  const _QuickThumb({
    required this.url,
    this.size,
    this.width,
    this.height,
    this.isFood = false,
  });

  @override
  Widget build(BuildContext context) {
    final w = width ?? size ?? 54;
    final h = height ?? size ?? 54;
    final clean = url.trim();
    final isHttp = clean.startsWith('https://') || clean.startsWith('http://');
    final isAsset = clean.startsWith('assets/');

    if (isHttp) {
      if (kIsWeb) {
        return Image.network(
          clean,
          width: w,
          height: h,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _fallback(w, h),
        );
      }
      return CachedNetworkImage(
        imageUrl: clean,
        width: w,
        height: h,
        fit: BoxFit.cover,
        errorWidget: (context, url, error) => _fallback(w, h),
      );
    }
    if (isAsset) {
      return Image.asset(
        clean,
        width: w,
        height: h,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _fallback(w, h),
      );
    }
    return _fallback(w, h);
  }

  Widget _fallback(double w, double h) {
    return Container(
      width: w,
      height: h,
      color: const Color(0xFFF8FAFC),
      child: Icon(
        isFood ? Icons.lunch_dining_rounded : Icons.storefront_rounded,
        size: isFood ? 28 : 22,
        color: const Color(0xFFCBD5E1),
      ),
    );
  }
}

/// Interactive, tabbed, filterable, and relevance-ranked search results view for HomePage.
class HomeSearchResults extends StatefulWidget {
  final String query;
  final List<Restaurant> regionRestaurants;
  final List<Campaign> campaigns;
  final List<TopCategory> topCategories;
  final double? userLat;
  final double? userLng;
  final String? currentRegion;
  final String? currentDistrict;
  final ValueChanged<String> onSelectSuggestion;
  final VoidCallback onClearSearch;

  const HomeSearchResults({
    super.key,
    required this.query,
    required this.regionRestaurants,
    required this.campaigns,
    this.topCategories = const [],
    required this.userLat,
    required this.userLng,
    required this.currentRegion,
    required this.currentDistrict,
    required this.onSelectSuggestion,
    required this.onClearSearch,
  });

  @override
  State<HomeSearchResults> createState() => _HomeSearchResultsState();
}

class _HomeSearchResultsState extends State<HomeSearchResults> {
  SearchResultTab _activeTab = SearchResultTab.all;
  SearchSortMode _sortMode = SearchSortMode.relevance;
  bool _onlyOpen = false;
  bool _freeDeliveryOnly = false;
  bool _discountOnly = false;

  @override
  void didUpdateWidget(covariant HomeSearchResults oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query != widget.query && _activeTab != SearchResultTab.all) {
      _activeTab = SearchResultTab.all;
    }
  }

  double _effectiveFee(Restaurant r) {
    return r.getEffectiveDeliveryFee(
      widget.userLat,
      widget.userLng,
      userRegion: widget.currentRegion,
      userDistrict: widget.currentDistrict,
    );
  }

  bool _restaurantHasPromo(Restaurant r) {
    if (r.specialOfferActive) return true;
    return r.menu.any((f) => f.isCampaign || (f.oldPrice != null && f.oldPrice! > f.price));
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context).selectedLang;
    final isRu = lang == 'RU';
    final isTr = lang == 'TR';

    final bundle = SearchEngine.search(
      restaurants: widget.regionRestaurants,
      rawQuery: widget.query,
    );

    final Map<String, Restaurant> resById = {
      for (final r in widget.regionRestaurants) r.id: r,
    };

    var filteredRestaurants = bundle.restaurants.where((sr) {
      final r = sr.restaurant;
      if (_onlyOpen && !r.isOpen) return false;
      if (_freeDeliveryOnly && _effectiveFee(r) > 0.0) return false;
      if (_discountOnly && !_restaurantHasPromo(r)) return false;
      return true;
    }).toList();

    var filteredFoods = bundle.foods.where((sf) {
      final f = sf.item.food;
      final res = resById[sf.item.restaurantId];
      if (_onlyOpen && !sf.item.restaurantIsOpen) return false;
      if (_freeDeliveryOnly && (res == null || _effectiveFee(res) > 0.0)) return false;
      if (_discountOnly && !(f.isCampaign || (f.oldPrice != null && f.oldPrice! > f.price))) {
        return false;
      }
      return true;
    }).toList();

    if (_sortMode == SearchSortMode.ratingDesc) {
      filteredRestaurants.sort((a, b) {
        if (a.restaurant.isOpen != b.restaurant.isOpen) {
          return a.restaurant.isOpen ? -1 : 1;
        }
        final ra = double.tryParse(a.restaurant.rating) ?? 0.0;
        final rb = double.tryParse(b.restaurant.rating) ?? 0.0;
        return rb.compareTo(ra);
      });
      filteredFoods.sort((a, b) {
        final ra = double.tryParse(resById[a.item.restaurantId]?.rating ?? '0') ?? 0.0;
        final rb = double.tryParse(resById[b.item.restaurantId]?.rating ?? '0') ?? 0.0;
        return rb.compareTo(ra);
      });
    } else if (_sortMode == SearchSortMode.priceAsc) {
      filteredFoods.sort((a, b) {
        if (a.item.restaurantIsOpen != b.item.restaurantIsOpen) {
          return a.item.restaurantIsOpen ? -1 : 1;
        }
        return a.item.food.price.compareTo(b.item.food.price);
      });
      filteredRestaurants.sort((a, b) {
        if (a.restaurant.isOpen != b.restaurant.isOpen) {
          return a.restaurant.isOpen ? -1 : 1;
        }
        return a.restaurant.minOrderAmount.compareTo(b.restaurant.minOrderAmount);
      });
    }

    final int resCount = filteredRestaurants.length;
    final int foodCount = filteredFoods.length;
    final int totalCount = resCount + foodCount;
    final bool hasActiveFilters = _onlyOpen || _freeDeliveryOnly || _discountOnly || _sortMode != SearchSortMode.relevance;

    final realSuggestions = SearchEngine.extractPopularTags(
      restaurants: widget.regionRestaurants,
      topCategories: widget.topCategories,
      maxCount: 5,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Segmented Result Tabs
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Material(
                  color: const Color(0xFFEDE9FE),
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: widget.onClearSearch,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.arrow_back_rounded, size: 15, color: Color(0xFF531ABF)),
                          const SizedBox(width: 4),
                          Text(
                            isRu ? 'Главная' : (isTr ? 'Ana Sayfa' : 'Baş sahypa'),
                            style: GoogleFonts.nunito(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF531ABF),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _ResultTabPill(
                  label: isRu ? 'Все ($totalCount)' : (isTr ? 'Tümü ($totalCount)' : 'Ählisi ($totalCount)'),
                  selected: _activeTab == SearchResultTab.all,
                  onTap: () => setState(() => _activeTab = SearchResultTab.all),
                ),
                const SizedBox(width: 8),
                _ResultTabPill(
                  label: isRu ? 'Рестораны ($resCount)' : (isTr ? 'Restoranlar ($resCount)' : 'Restoranlar ($resCount)'),
                  selected: _activeTab == SearchResultTab.restaurants,
                  onTap: () => setState(() => _activeTab = SearchResultTab.restaurants),
                ),
                const SizedBox(width: 8),
                _ResultTabPill(
                  label: isRu ? 'Блюда ($foodCount)' : (isTr ? 'Ürünler ($foodCount)' : 'Tagamlar ($foodCount)'),
                  selected: _activeTab == SearchResultTab.foods,
                  onTap: () => setState(() => _activeTab = SearchResultTab.foods),
                ),
              ],
            ),
          ),
        ),

        // 2. Quick Filter & Sort Chips
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _FilterChipPill(
                  icon: Icons.swap_vert_rounded,
                  label: _sortLabel(lang),
                  active: _sortMode != SearchSortMode.relevance,
                  onTap: () {
                    setState(() {
                      _sortMode = SearchSortMode.values[(_sortMode.index + 1) % SearchSortMode.values.length];
                    });
                  },
                ),
                const SizedBox(width: 7),
                _FilterChipPill(
                  icon: Icons.schedule_rounded,
                  label: isRu ? 'Открыто' : (isTr ? 'Açık' : 'Açyk'),
                  active: _onlyOpen,
                  onTap: () => setState(() => _onlyOpen = !_onlyOpen),
                ),
                const SizedBox(width: 7),
                _FilterChipPill(
                  icon: Icons.delivery_dining_rounded,
                  label: isRu ? 'Бесплатно' : (isTr ? 'Ücretsiz' : 'Mugt eltip bermek'),
                  active: _freeDeliveryOnly,
                  onTap: () => setState(() => _freeDeliveryOnly = !_freeDeliveryOnly),
                ),
                const SizedBox(width: 7),
                _FilterChipPill(
                  icon: Icons.local_offer_rounded,
                  label: isRu ? 'Скидки' : (isTr ? 'İndirim' : 'Aksiýa'),
                  active: _discountOnly,
                  onTap: () => setState(() => _discountOnly = !_discountOnly),
                ),
              ],
            ),
          ),
        ),

        // 3. Results or Smart Empty State
        if (totalCount == 0)
          _SmartEmptySearchState(
            query: widget.query,
            suggestions: realSuggestions,
            hasActiveFilters: hasActiveFilters,
            onResetFilters: () {
              setState(() {
                _onlyOpen = false;
                _freeDeliveryOnly = false;
                _discountOnly = false;
                _sortMode = SearchSortMode.relevance;
              });
            },
            onClearSearch: widget.onClearSearch,
            onSelectSuggestion: widget.onSelectSuggestion,
          )
        else ...[
          if (_activeTab == SearchResultTab.all)
            ..._buildCombinedSections(
              context: context,
              lang: lang,
              bundle: bundle,
              restaurants: filteredRestaurants.map((e) => e.restaurant).toList(),
              foods: filteredFoods.map((e) => e.item).toList(),
              resById: resById,
            )
          else if (_activeTab == SearchResultTab.restaurants)
            _buildRestaurantsSection(
              lang: lang,
              restaurants: filteredRestaurants.map((e) => e.restaurant).toList(),
              showSeeAll: false,
            )
          else
            _buildFoodsSection(
              lang: lang,
              foods: filteredFoods.map((e) => e.item).toList(),
              resById: resById,
              limit: null,
            ),
        ],
        const SizedBox(height: 28),
      ],
    );
  }

  String _sortLabel(String lang) {
    final isRu = lang == 'RU';
    final isTr = lang == 'TR';
    switch (_sortMode) {
      case SearchSortMode.relevance:
        return isRu ? 'По совпадению' : (isTr ? 'Sırala: Önerilen' : 'Degişli');
      case SearchSortMode.priceAsc:
        return isRu ? 'Сначала дешевле' : (isTr ? 'Önce En Ucuz' : 'Arzan baha');
      case SearchSortMode.ratingDesc:
        return isRu ? 'Высокий рейтинг' : (isTr ? 'Yüksek Puan' : 'Ýokary reýting');
    }
  }

  List<Widget> _buildCombinedSections({
    required BuildContext context,
    required String lang,
    required SearchResultBundle bundle,
    required List<Restaurant> restaurants,
    required List<FoodWithRestaurant> foods,
    required Map<String, Restaurant> resById,
  }) {
    final bool restaurantsFirst = bundle.preferRestaurantsFirst || _sortMode == SearchSortMode.ratingDesc;
    final sections = <Widget>[];

    final restaurantSection = restaurants.isNotEmpty
        ? _buildRestaurantsSection(
            lang: lang,
            restaurants: restaurants.length > 6 ? restaurants.take(6).toList() : restaurants,
            totalCount: restaurants.length,
            showSeeAll: restaurants.length > 6,
          )
        : null;

    final foodSection = foods.isNotEmpty
        ? _buildFoodsSection(
            lang: lang,
            foods: foods,
            resById: resById,
            limit: restaurants.isNotEmpty ? 8 : null,
          )
        : null;

    if (restaurantsFirst) {
      if (restaurantSection != null) sections.add(restaurantSection);
      if (foodSection != null) sections.add(foodSection);
    } else {
      if (foodSection != null) sections.add(foodSection);
      if (restaurantSection != null) sections.add(restaurantSection);
    }

    return sections;
  }

  Widget _buildRestaurantsSection({
    required String lang,
    required List<Restaurant> restaurants,
    int? totalCount,
    bool showSeeAll = false,
  }) {
    final isRu = lang == 'RU';
    final isTr = lang == 'TR';
    final title = isRu ? 'Найденные рестораны' : (isTr ? 'Eşleşen Restoranlar' : 'Tapylan restoranlar');

    if (restaurants.isEmpty) {
      return _TabEmptyHint(
        message: isRu ? 'Рестораны не найдены.' : (isTr ? 'Restoran bulunamadı.' : 'Restoran tapylmady.'),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$title (${totalCount ?? restaurants.length})',
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w800,
                  fontSize: 16.5,
                  color: const Color(0xFF130A2A),
                  letterSpacing: -0.2,
                ),
              ),
              if (showSeeAll)
                GestureDetector(
                  onTap: () => setState(() => _activeTab = SearchResultTab.restaurants),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isRu ? 'Все' : (isTr ? 'Tümünü gör' : 'Ählisi'),
                        style: GoogleFonts.nunito(
                          color: const Color(0xFF5D3EBC),
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: Color(0xFF5D3EBC), size: 17),
                    ],
                  ),
                ),
            ],
          ),
        ),
        RestaurantGrid(
          restaurants: restaurants,
          campaigns: widget.campaigns,
        ),
      ],
    );
  }

  Widget _buildFoodsSection({
    required String lang,
    required List<FoodWithRestaurant> foods,
    required Map<String, Restaurant> resById,
    int? limit,
  }) {
    final isRu = lang == 'RU';
    final isTr = lang == 'TR';
    final title = isRu ? 'Найденные блюда' : (isTr ? 'Eşleşen Ürünler' : 'Tapylan tagamlar');

    if (foods.isEmpty) {
      return _TabEmptyHint(
        message: isRu ? 'Блюда не найдены.' : (isTr ? 'Ürün bulunamadı.' : 'Tagam tapylmady.'),
      );
    }

    final displayFoods = (limit != null && foods.length > limit) ? foods.take(limit).toList() : foods;
    final hasMore = limit != null && foods.length > limit;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$title (${foods.length})',
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w800,
                  fontSize: 16.5,
                  color: const Color(0xFF130A2A),
                  letterSpacing: -0.2,
                ),
              ),
              if (hasMore)
                GestureDetector(
                  onTap: () => setState(() => _activeTab = SearchResultTab.foods),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isRu ? 'Все (${foods.length})' : (isTr ? 'Tümü (${foods.length})' : 'Ählisi (${foods.length})'),
                        style: GoogleFonts.nunito(
                          color: const Color(0xFF5D3EBC),
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: Color(0xFF5D3EBC), size: 17),
                    ],
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: displayFoods.length,
            itemBuilder: (context, index) {
              final item = displayFoods[index];
              final res = resById[item.restaurantId];
              return FoodCard(
                food: item.food,
                restaurantId: item.restaurantId,
                restaurantName: item.restaurantName,
                minOrderAmount: item.minOrderAmount,
                deliveryFee: res != null ? _effectiveFee(res) : null,
                restaurantIsOpen: item.restaurantIsOpen,
                deliveryTime: item.deliveryTime,
                showRestaurantName: true,
              );
            },
          ),
        ),
        if (hasMore)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => setState(() => _activeTab = SearchResultTab.foods),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF531ABF),
                  side: const BorderSide(color: Color(0xFFD8B4FE)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
                child: Text(
                  isRu
                      ? 'Показать все блюда (${foods.length})'
                      : (isTr ? 'Tüm ürünleri gör (${foods.length})' : 'Ähli tagamlary gör (${foods.length})'),
                  style: GoogleFonts.nunito(fontWeight: FontWeight.w800, fontSize: 13),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ResultTabPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ResultTabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6.5),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF531ABF) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? const Color(0xFF531ABF) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.nunito(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : const Color(0xFF334155),
          ),
        ),
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _FilterChipPill({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFF3EEFF) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: active ? const Color(0xFF5D3EBC) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: active ? const Color(0xFF531ABF) : const Color(0xFF64748B),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: GoogleFonts.nunito(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: active ? const Color(0xFF531ABF) : const Color(0xFF334155),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabEmptyHint extends StatelessWidget {
  final String message;

  const _TabEmptyHint({required this.message});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      child: Center(
        child: Text(
          message,
          style: GoogleFonts.nunito(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }
}

class _SmartEmptySearchState extends StatelessWidget {
  final String query;
  final List<PopularSearchTag> suggestions;
  final bool hasActiveFilters;
  final VoidCallback onResetFilters;
  final VoidCallback onClearSearch;
  final ValueChanged<String> onSelectSuggestion;

  const _SmartEmptySearchState({
    required this.query,
    required this.suggestions,
    required this.hasActiveFilters,
    required this.onResetFilters,
    required this.onClearSearch,
    required this.onSelectSuggestion,
  });

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context).selectedLang;
    final isRu = lang == 'RU';
    final isTr = lang == 'TR';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: Color(0xFFF3EEFF),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.search_off_rounded, size: 32, color: Color(0xFF531ABF)),
          ),
          const SizedBox(height: 14),
          Text(
            isRu
                ? 'По запросу «$query» ничего не найдено'
                : (isTr ? '"$query" için sonuç bulunamadı' : '«$query» boýunça netije tapylmady'),
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF130A2A),
            ),
          ),
          if (suggestions.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              isRu
                  ? 'Попробуйте другое слово или выберите доступную категорию:'
                  : (isTr
                      ? 'Farklı bir kelime deneyin veya mevcut kategorilerden seçin:'
                      : 'Başga söz ýazyp görüň ýa-da aşakdakylardan birini saýlaň:'),
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: suggestions.map((s) {
                return ActionChip(
                  label: Text(
                    s.label,
                    style: GoogleFonts.nunito(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF531ABF),
                    ),
                  ),
                  backgroundColor: const Color(0xFFF3EEFF),
                  side: BorderSide.none,
                  onPressed: () => onSelectSuggestion(s.query),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (hasActiveFilters) ...[
                ElevatedButton(
                  onPressed: onResetFilters,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF531ABF),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    isRu ? 'Сбросить фильтры' : (isTr ? 'Filtreleri Sıfırla' : 'Filtrleri aýyr'),
                    style: GoogleFonts.nunito(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              OutlinedButton(
                onPressed: onClearSearch,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF334155),
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  isRu ? 'Очистить поиск' : (isTr ? 'Aramayı Temizle' : 'Gözlegi arassala'),
                  style: GoogleFonts.nunito(fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
