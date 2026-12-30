import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/pages/home/widgets/restaurant_grid.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/services/api_service.dart';
import 'package:mugut_gelsin/utils/dummy_data.dart';
import 'package:mugut_gelsin/utils/region_filter_helper.dart';
import 'package:provider/provider.dart';

class AllRestaurantsPage extends StatefulWidget {
  final List<Restaurant>? restaurants;
  final bool isTabRoot;
  final String? title;

  const AllRestaurantsPage({
    super.key,
    this.restaurants,
    this.isTabRoot = false,
    this.title,
  });

  @override
  State<AllRestaurantsPage> createState() => _AllRestaurantsPageState();
}

class _AllRestaurantsPageState extends State<AllRestaurantsPage> {
  List<Restaurant> _list = [];
  bool _loading = false;
  final int _shuffleSeed = Random().nextInt(1 << 30);

  List<Restaurant> _shuffleOpen(List<Restaurant> src) {
    final open = src.where((r) => r.isOpen).toList()..shuffle(Random((_shuffleSeed + 808) & 0x3FFFFFFF));
    final closed = src.where((r) => !r.isOpen).toList()..shuffle(Random((_shuffleSeed + 815) & 0x3FFFFFFF));
    return [...open, ...closed];
  }

  @override
  void initState() {
    super.initState();
    if (widget.restaurants != null && widget.restaurants!.isNotEmpty) {
      _list = widget.restaurants!;
    } else if (ApiService.cachedRestaurants != null && ApiService.cachedRestaurants!.isNotEmpty) {
      _list = _shuffleOpen(ApiService.cachedRestaurants!);
    } else {
      _loading = true;
      ApiService().fetchRestaurants().then((res) {
        if (mounted) {
          setState(() {
            _list = _shuffleOpen(res.isNotEmpty ? res : dummyRestaurants);
            _loading = false;
          });
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant AllRestaurantsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.restaurants != null && widget.restaurants!.isNotEmpty) {
      _list = widget.restaurants!;
    }
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);
    final defaultTitle = langProvider.selectedLang == 'RU'
        ? 'Все рестораны'
        : (langProvider.selectedLang == 'TR' ? 'Tüm Restoranlar' : 'Ähli Restoranlar');
    final title = widget.title ?? defaultTitle;

    final rawList = _list.isNotEmpty
        ? _list
        : (widget.restaurants ?? (ApiService.cachedRestaurants?.isNotEmpty == true ? ApiService.cachedRestaurants! : dummyRestaurants));

    final filteredList = RegionFilterHelper.filterRestaurants(
      restaurants: rawList,
      context: context,
      listen: true,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: !widget.isTabRoot,
        title: Text(
          title,
          style: GoogleFonts.nunito(fontWeight: FontWeight.w800, fontSize: 18, color: const Color(0xFF1E293B)),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : filteredList.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.storefront_outlined, size: 64, color: Colors.grey.shade400),
                        const SizedBox(height: 16),
                        Text(
                          langProvider.selectedLang == 'RU'
                              ? 'В этом регионе пока нет заведений'
                              : (langProvider.selectedLang == 'TR'
                                  ? 'Bu bölgede henüz restoran bulunmamaktadır'
                                  : 'Bu sebitde häzirlikçe dükkan tapylmady'),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.nunito(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.only(top: 12, bottom: 100),
                  child: RestaurantGrid(
                    restaurants: filteredList,
                    campaigns: ApiService.cachedCampaigns ?? [],
                  ),
                ),
    );
  }
}
