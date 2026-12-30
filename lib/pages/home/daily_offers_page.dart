import 'package:flutter/material.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/presentation/common/cards/food_card.dart';
import 'package:mugut_gelsin/presentation/common/widgets/floating_cart_bar.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/services/api_service.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/utils/region_filter_helper.dart';
import 'package:google_fonts/google_fonts.dart';

class DailyOffersPage extends StatefulWidget {
  final List<Restaurant>? restaurants;

  const DailyOffersPage({super.key, this.restaurants});

  @override
  State<DailyOffersPage> createState() => _DailyOffersPageState();
}

class _DailyOffersPageState extends State<DailyOffersPage> {
  List<Restaurant>? _loadedRestaurants;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.restaurants != null && widget.restaurants!.isNotEmpty) {
      _loadedRestaurants = widget.restaurants;
    } else {
      _fetchRestaurants();
    }
  }

  Future<void> _fetchRestaurants() async {
    setState(() => _isLoading = true);
    try {
      final list = await ApiService().fetchRestaurants();
      if (mounted) {
        setState(() {
          _loadedRestaurants = list;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);
    final isRu = langProvider.selectedLang == 'RU';
    final isTr = langProvider.selectedLang == 'TR';

    final String pageTitle = isRu
        ? "Предложения дня"
        : (isTr ? "Günün Teklifleri" : "Günüň teklipleri");

    final rawRestaurants = _loadedRestaurants ?? widget.restaurants ?? [];
    final restaurants = RegionFilterHelper.filterRestaurants(
      restaurants: rawRestaurants,
      context: context,
    );

    // 1. Günün teklifi olarak işaretlenen menüleri topla
    final List<FoodWithRestaurant> dailyFoods = [];
    final List<FoodWithRestaurant> campaignFoods = [];

    for (var res in restaurants) {
      for (var food in res.menu) {
        final item = FoodWithRestaurant(
          food: food,
          restaurantId: res.id,
          restaurantName: res.name,
          minOrderAmount: res.minOrderAmount,
          restaurantIsOpen: res.isOpen,
          deliveryTime: res.deliveryTime,
        );

        if (food.isDailyOffer) {
          dailyFoods.add(item);
        } else if (food.isCampaign || (food.oldPrice != null && food.oldPrice! > food.price)) {
          campaignFoods.add(item);
        }
      }
    }

    // Günün teklifi olan menüler öncelikli, henüz işaretlenmemişse kampanyalı menüler
    final List<FoodWithRestaurant> displayFoods = dailyFoods.isNotEmpty
        ? dailyFoods
        : campaignFoods;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      bottomNavigationBar: const FloatingCartBar(),
      appBar: AppBar(
        title: Text(
          pageTitle,
          style: GoogleFonts.nunito(
            fontWeight: FontWeight.w900,
            color: const Color(0xFF1E1B4B),
            fontSize: 18,
            letterSpacing: -0.5,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1E1B4B), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF2B0F6B)),
            )
          : displayFoods.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: const BoxDecoration(
                            color: Color(0xFFF1F5F9),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.local_offer_outlined,
                            size: 40,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          isRu
                              ? "На сегодня специальных предложений пока нет."
                              : (isTr
                                  ? "Bugün için henüz özel bir teklif bulunmuyor."
                                  : "Häzirlikçe güne degişli ýörite teklip ýok."),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.nunito(
                            color: const Color(0xFF64748B),
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                  itemCount: displayFoods.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      // Modern Üst Bilgi Banner'ı
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF2B0F6B), Color(0xFF4C1D95)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF2B0F6B).withValues(alpha: 0.2),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFD500).withValues(alpha: 0.2),
                                shape: BoxShape.circle,
                              ),
                              child: const Center(
                                child: Icon(Icons.local_fire_department_rounded, color: Color(0xFFFFD500), size: 22),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isRu ? "Эксклюзивные предложения" : "Günüň aýratyn teklipleri",
                                    style: GoogleFonts.nunito(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    isRu
                                        ? "Специально отобранные блюда по выгодным ценам"
                                        : "Günüň iň gowy menüleri we ýörite arzanlaşyklar",
                                    style: GoogleFonts.nunito(
                                      color: Colors.white.withValues(alpha: 0.82),
                                      fontWeight: FontWeight.w600,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final item = displayFoods[index - 1];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: FoodCard(
                        food: item.food,
                        restaurantId: item.restaurantId,
                        restaurantName: item.restaurantName,
                        minOrderAmount: item.minOrderAmount,
                        restaurantIsOpen: item.restaurantIsOpen,
                        deliveryTime: item.deliveryTime,
                        showRestaurantName: true,
                      ),
                    );
                  },
                ),
    );
  }
}
