import 'package:flutter/material.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/presentation/common/cards/restaurant_card.dart';
import 'package:mugut_gelsin/models/campaign_model.dart';

class HorizontalRestaurantList extends StatelessWidget {
  final List<Restaurant> restaurants;
  final bool isCompact;
  final List<Campaign> campaigns;
  final String? customBadgeText;

  const HorizontalRestaurantList({
    super.key, 
    required this.restaurants,
    this.isCompact = true, // Defaults to compact
    this.campaigns = const [],
    this.customBadgeText,
  });

  @override
  Widget build(BuildContext context) {
    final sortedRestaurants = List<Restaurant>.from(restaurants)
      ..sort((a, b) {
        if (a.isOpen && !b.isOpen) return -1;
        if (!a.isOpen && b.isOpen) return 1;
        return 0;
      });

    return SizedBox(
      height: isCompact ? 168 : 178, // Bir tık küçültüldü
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
        itemCount: sortedRestaurants.length,
        itemBuilder: (context, index) {
          return Container(
            width: 164, // 172 -> 164 (Bir tık küçültüldü)
            margin: const EdgeInsets.only(right: 10),
            child: RestaurantCard(
              res: sortedRestaurants[index],
              isCompact: isCompact,
              imageHeight: 94, // 82 -> 94 (İki tık büyütüldü, kart boyu sabit)
              campaigns: campaigns,
              customBadgeText: customBadgeText,
            ),
          );
        },
      ),
    );
  }
}

