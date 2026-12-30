import 'package:flutter/material.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/models/campaign_model.dart';
import 'package:mugut_gelsin/presentation/common/cards/restaurant_card.dart';

class RestaurantGrid extends StatelessWidget {
  final List<Restaurant> restaurants;
  final List<Campaign> campaigns;
  final bool shrinkWrap;
  final ScrollPhysics? physics;
  final EdgeInsetsGeometry? padding;

  const RestaurantGrid({
    super.key, 
    required this.restaurants,
    this.campaigns = const [],
    this.shrinkWrap = true,
    this.physics = const NeverScrollableScrollPhysics(),
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    if (restaurants.isEmpty) {
      return const SizedBox();
    }

    final sortedRestaurants = List<Restaurant>.from(restaurants)
      ..sort((a, b) {
        if (a.isOpen && !b.isOpen) return -1;
        if (!a.isOpen && b.isOpen) return 1;
        return 0;
      });

    final screenWidth = MediaQuery.of(context).size.width;
    // Görsel 3 tık büyük (90 -> 105), küçük ekranlarda taşmayı önlemek için dinamik
    final double imgHeight = screenWidth < 380 ? 99 : 105;

    return GridView.builder(
      shrinkWrap: shrinkWrap,
      physics: physics,
      padding: padding ?? const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 12,
        childAspectRatio: 1.05,
      ),
      itemCount: sortedRestaurants.length,
      itemBuilder: (context, index) {
        return RestaurantCard(
          res: sortedRestaurants[index],
          campaigns: campaigns,
          isCompact: true,
          imageHeight: imgHeight,
          detailsPadding: const EdgeInsets.fromLTRB(6, 4, 6, 2),
          detailsSpacing: 2.5,
        );
      },
    );
  }
}

/// Lazy sliver version of [RestaurantGrid] for smooth 60/120fps scrolling inside [CustomScrollView].
class SliverRestaurantGrid extends StatelessWidget {
  final List<Restaurant> restaurants;
  final List<Campaign> campaigns;
  final EdgeInsetsGeometry? padding;

  const SliverRestaurantGrid({
    super.key,
    required this.restaurants,
    this.campaigns = const [],
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    if (restaurants.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    final sortedRestaurants = List<Restaurant>.from(restaurants)
      ..sort((a, b) {
        if (a.isOpen && !b.isOpen) return -1;
        if (!a.isOpen && b.isOpen) return 1;
        return 0;
      });

    final screenWidth = MediaQuery.of(context).size.width;
    final double imgHeight = screenWidth < 380 ? 99 : 105;

    return SliverPadding(
      padding: padding ?? const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 12,
          childAspectRatio: 1.05,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            return RepaintBoundary(
              child: RestaurantCard(
                res: sortedRestaurants[index],
                campaigns: campaigns,
                isCompact: true,
                imageHeight: imgHeight,
                detailsPadding: const EdgeInsets.fromLTRB(6, 4, 6, 2),
                detailsSpacing: 2.5,
              ),
            );
          },
          childCount: sortedRestaurants.length,
        ),
      ),
    );
  }
}
