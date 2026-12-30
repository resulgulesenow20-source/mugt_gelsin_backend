import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/models/campaign_model.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:mugut_gelsin/presentation/common/cards/food_card.dart';
import 'package:mugut_gelsin/presentation/common/widgets/floating_cart_bar.dart';
import 'package:mugut_gelsin/pages/restaurant/restaurant_detail_page.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:provider/provider.dart';

class CampaignMenusPage extends StatelessWidget {
  final List<Restaurant> restaurants;

  const CampaignMenusPage({super.key, required this.restaurants});

  Restaurant? _getRestaurantById(String id) {
    try {
      return restaurants.firstWhere((r) => r.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);
    final String title = langProvider.get('campaigns'); // "Kampanyalar"

    // Restoran menülerinden kampanyalı veya indirimli (oldPrice > price) olan tüm yemekleri topla
    final List<FoodWithRestaurant> campaignFoods = [];
    for (var res in restaurants) {
      for (var food in res.menu) {
        if (food.isCampaign || (food.oldPrice != null && food.oldPrice! > food.price)) {
          campaignFoods.add(FoodWithRestaurant(
            food: food,
            restaurantId: res.id,
            restaurantName: res.name,
            minOrderAmount: res.minOrderAmount,
            restaurantIsOpen: res.isOpen,
          ));
        }
      }
    }

    final bool isRu = langProvider.selectedLang == 'RU';
    final String tabBanners = isRu ? "Акции ресторанов" : "Restoran Teklipleri";
    final String tabFoods = isRu ? "Блюда по акции" : "Aksiýaly Tagamlar";

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          title: Text(
            title,
            style: GoogleFonts.nunito(
              fontWeight: FontWeight.w900,
              color: Colors.black,
              fontSize: 18,
              letterSpacing: -0.5,
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          backgroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          bottom: TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: Colors.grey,
            indicatorColor: AppColors.primary,
            indicatorWeight: 3,
            labelStyle: GoogleFonts.nunito(fontWeight: FontWeight.bold, fontSize: 14),
            tabs: [
              Tab(text: tabBanners),
              Tab(text: tabFoods),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // TAB 1: Kampanyalı/Reklamlı Restoranlar
            _buildBannersTab(context, langProvider),

            // TAB 2: Kampanyalı/İndirimli Menü ve Yemekler
            _buildFoodsTab(context, campaignFoods, langProvider),
          ],
        ),
        bottomNavigationBar: const FloatingCartBar(),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            // Fırsatlar sekmesine (index 0) yönlendir ve rotayı sıfırla
            final navProvider = Provider.of<NavigationProvider>(context, listen: false);
            Navigator.of(context, rootNavigator: true).popUntil((route) => route.isFirst);
            navProvider.setIndex(0);
          },
          backgroundColor: AppColors.accent,
          icon: const Icon(Icons.dashboard, color: Colors.black),
          label: Text(
            isRu ? "К акциям" : "Tekliplere dolan",
            style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }

  Widget _buildBannersTab(BuildContext context, LanguageProvider langProvider) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('Kampanyalar')
          .where('isActive', isEqualTo: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.campaign_outlined, size: 80, color: Colors.grey.shade300),
                const SizedBox(height: 16),
                Text(
                  langProvider.translate('no_fav_res'),
                  style: GoogleFonts.nunito(color: Colors.grey, fontSize: 15),
                ),
              ],
            ),
          );
        }

        final campaigns = snapshot.data!.docs
            .map((doc) => Campaign.fromFirestore(doc))
            .toList();

        return ListView.builder(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(16),
          itemCount: campaigns.length,
          itemBuilder: (context, index) {
            final campaign = campaigns[index];
            final restaurant = _getRestaurantById(campaign.shopId);

            return _buildCampaignCard(context, campaign, restaurant, langProvider);
          },
        );
      },
    );
  }

  Widget _buildFoodsTab(
    BuildContext context,
    List<FoodWithRestaurant> campaignFoods,
    LanguageProvider langProvider,
  ) {
    if (campaignFoods.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.discount_outlined, size: 80, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(
              langProvider.selectedLang == 'RU'
                  ? "В настоящее время нет акционных блюд."
                  : "Häzirki wagtda aksiýaly tagam ýok.",
              style: GoogleFonts.nunito(
                color: Colors.grey,
                fontWeight: FontWeight.w500,
                fontSize: 15,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: 10),
      itemCount: campaignFoods.length,
      itemBuilder: (context, index) {
        final item = campaignFoods[index];
        final restaurant = _getRestaurantById(item.restaurantId);

        return FoodCard(
          food: item.food,
          restaurantId: item.restaurantId,
          restaurantName: item.restaurantName,
          minOrderAmount: item.minOrderAmount,
          restaurantIsOpen: restaurant?.isOpen ?? true,
          deliveryTime: restaurant?.deliveryTime ?? item.deliveryTime,
        );
      },
    );
  }

  Widget _buildCampaignCard(
    BuildContext context,
    Campaign campaign,
    Restaurant? restaurant,
    LanguageProvider langProvider,
  ) {
    final isRu = langProvider.selectedLang == 'RU';
    final String discountText = isRu
        ? (campaign.type == 'percentage'
            ? "Скидка %${campaign.value.toInt()}"
            : "Скидка ${campaign.value.toInt()} TMT")
        : (campaign.type == 'percentage'
            ? "%${campaign.value.toInt()} Arzanladyş"
            : "${campaign.value.toInt()} TMT Arzanladyş");

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner Resmi
            if (campaign.imageUrl != null && campaign.imageUrl!.isNotEmpty)
              Stack(
                children: [
                  kIsWeb && campaign.imageUrl!.startsWith('http')
                      ? Image.network(
                          campaign.imageUrl!,
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, progress) {
                            if (progress == null) return child;
                            return _buildPlaceholder();
                          },
                          errorBuilder: (_, __, ___) => _buildPlaceholder(),
                        )
                      : campaign.imageUrl!.startsWith('http')
                          ? CachedNetworkImage(
                              imageUrl: campaign.imageUrl!,
                              height: 150,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              memCacheWidth: 600,
                              placeholder: (_, __) => _buildPlaceholder(),
                              errorWidget: (_, __, ___) => _buildPlaceholder(),
                            )
                          : Image.asset(
                              campaign.imageUrl!,
                              height: 150,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              cacheWidth: kIsWeb ? null : 600,
                              errorBuilder: (_, __, ___) => _buildPlaceholder(),
                            ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        discountText,
                        style: GoogleFonts.nunito(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ],
              )
            else
              _buildPlaceholder(),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Başlık ve Açıklama
                  Text(
                    campaign.title,
                    style: GoogleFonts.nunito(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    campaign.description,
                    style: GoogleFonts.nunito(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),

                  // Kupon Kodu Bölümü (Varsa)
                  if (campaign.code != null && campaign.code!.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.blueGrey.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Colors.blueGrey.withOpacity(0.2),
                          style: BorderStyle.solid,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.confirmation_number_outlined, size: 16, color: Colors.blueGrey),
                              const SizedBox(width: 8),
                              Text(
                                "KOD: ${campaign.code}",
                                style: GoogleFonts.nunito(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blueGrey,
                                  fontSize: 13,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                          GestureDetector(
                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(isRu ? "Промокод скопирован!" : "Kupon kody göçürildi!"),
                                  duration: const Duration(seconds: 1),
                                ),
                              );
                            },
                            child: Text(
                              isRu ? "Скопировать" : "Göçür",
                              style: GoogleFonts.nunito(
                                color: Colors.blue,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const Divider(height: 24, thickness: 1),

                  // Dükkan Bilgisi ve Git Butonu
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Icon(
                              Icons.storefront_rounded,
                              size: 18,
                              color: campaign.shopId.isEmpty ? Colors.blue : Colors.green,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                campaign.shopId.isEmpty
                                    ? (isRu ? 'Для всех ресторанов' : 'Ähli restoranlar üçin')
                                    : (restaurant?.name ?? 'Gelsin'),
                                style: GoogleFonts.nunito(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                  fontSize: 14,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (restaurant != null)
                        ElevatedButton(
                          onPressed: () {
                            Navigator.of(context, rootNavigator: true).push(
                              MaterialPageRoute(
                                builder: (context) => RestaurantDetailPage(restaurant: restaurant),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          ),
                          child: Text(
                            isRu ? "Посмотреть" : "Gör",
                            style: GoogleFonts.nunito(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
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
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      height: 120,
      width: double.infinity,
      color: Colors.orange.shade100,
      child: Center(
        child: Icon(Icons.campaign_outlined, size: 48, color: Colors.orange.shade400),
      ),
    );
  }
}
