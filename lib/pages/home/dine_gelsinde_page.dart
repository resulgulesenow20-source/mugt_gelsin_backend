import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/presentation/common/cards/food_card.dart';
import 'package:mugut_gelsin/presentation/common/widgets/floating_cart_bar.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:provider/provider.dart';

class DineGelsindePage extends StatefulWidget {
  final List<FoodWithRestaurant> foods;

  const DineGelsindePage({
    super.key,
    required this.foods,
  });

  @override
  State<DineGelsindePage> createState() => _DineGelsindePageState();
}

class _DineGelsindePageState extends State<DineGelsindePage> {
  String _sortMode = 'discount'; // 'discount' | 'cheapest' | 'all'

  List<FoodWithRestaurant> get _sortedFoods {
    final list = List<FoodWithRestaurant>.from(widget.foods);
    if (_sortMode == 'discount') {
      list.sort((a, b) {
        final cmp = b.food.discountPercent.compareTo(a.food.discountPercent);
        if (cmp != 0) return cmp;
        return a.food.price.compareTo(b.food.price);
      });
    } else if (_sortMode == 'cheapest') {
      list.sort((a, b) => a.food.price.compareTo(b.food.price));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);
    final lang = langProvider.selectedLang;

    final String title = lang == 'RU'
        ? "Только в Gelsin"
        : (lang == 'TR' ? "Sadece Gelsin'de" : "Diňe Gelsin'de");
    final String subtitle = lang == 'RU'
        ? "Специальные меню и максимальные скидки от ресторанов"
        : (lang == 'TR'
            ? "Restoranların yalnızca Gelsin'e özel indirimli menüleri"
            : "Dükkanlaryň diňe Gelsin üçin açan iň arzan ýörite menýulary");

    final String labelDiscount = lang == 'RU'
        ? "Макс. скидка"
        : (lang == 'TR' ? "En Çok İndirim" : "Iň köp arzanladyş");
    final String labelCheapest = lang == 'RU'
        ? "Сначала дешевле"
        : (lang == 'TR' ? "En Ucuz" : "Iň amatly baha");

    final items = _sortedFoods;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      bottomNavigationBar: const FloatingCartBar(),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 146,
            pinned: true,
            backgroundColor: const Color(0xFF4B1BBF),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 19),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF3E0FA3), Color(0xFF5D25DF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 44, 20, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFD500),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.workspace_premium_rounded, color: Color(0xFF2B0F6B), size: 14),
                                  const SizedBox(width: 4),
                                  Text(
                                    title,
                                    style: GoogleFonts.nunito(
                                      color: const Color(0xFF2B0F6B),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                "${items.length} ${lang == 'RU' ? 'меню' : 'menýu'}",
                                style: GoogleFonts.nunito(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.nunito(
                            color: Colors.white.withValues(alpha: 0.92),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
              child: Row(
                children: [
                  _buildFilterChip(
                    label: labelDiscount,
                    selected: _sortMode == 'discount',
                    onTap: () => setState(() => _sortMode = 'discount'),
                  ),
                  const SizedBox(width: 8),
                  _buildFilterChip(
                    label: labelCheapest,
                    selected: _sortMode == 'cheapest',
                    onTap: () => setState(() => _sortMode = 'cheapest'),
                  ),
                ],
              ),
            ),
          ),
          if (items.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.workspace_premium_outlined, size: 56, color: Color(0xFFCBD5E1)),
                      const SizedBox(height: 12),
                      Text(
                        lang == 'RU'
                            ? "Скоро появятся эксклюзивные предложения"
                            : "Ýakynda diňe Gelsin'de ýörite menýular goşular",
                        textAlign: TextAlign.center,
                        style: GoogleFonts.nunito(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = items[index];
                    return FoodCard(
                      food: item.food,
                      restaurantId: item.restaurantId,
                      restaurantName: item.restaurantName,
                      minOrderAmount: item.minOrderAmount,
                      deliveryFee: item.deliveryFee,
                      restaurantIsOpen: item.restaurantIsOpen,
                      deliveryTime: item.deliveryTime,
                      showRestaurantName: true,
                      goToCartOnAdd: true,
                    );
                  },
                  childCount: items.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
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
            color: selected ? Colors.white : const Color(0xFF334155),
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
