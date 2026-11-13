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
          imageHeight: 90,
        );
      },
    );
  }
}
