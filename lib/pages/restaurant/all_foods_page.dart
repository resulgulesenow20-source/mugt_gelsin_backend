import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/presentation/common/cards/food_card.dart';
import 'package:mugut_gelsin/presentation/common/widgets/floating_cart_bar.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:provider/provider.dart';

class AllFoodsPage extends StatelessWidget {
  final List<FoodWithRestaurant> foods;
  final String? title;

  const AllFoodsPage({
    super.key,
    required this.foods,
    this.title,
  });

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);
    final pageTitle = title ?? langProvider.translate('best_deals');

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      bottomNavigationBar: const FloatingCartBar(),
      appBar: AppBar(
        title: Text(
          pageTitle,
          style: GoogleFonts.nunito(
            fontWeight: FontWeight.w700,
            fontSize: 17,
            color: const Color(0xFF130A2A),
            letterSpacing: -0.2,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF130A2A), size: 19),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView.builder(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        itemCount: foods.length,
        itemBuilder: (context, index) {
          final item = foods[index];
          return FoodCard(
            food: item.food,
            restaurantId: item.restaurantId,
            restaurantName: item.restaurantName,
            minOrderAmount: item.minOrderAmount,
            restaurantIsOpen: item.restaurantIsOpen,
            deliveryTime: item.deliveryTime,
          );
        },
      ),
    );
  }
}
