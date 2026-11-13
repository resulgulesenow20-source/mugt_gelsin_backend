import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/presentation/common/cards/vertical_restaurant_card.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/services/api_service.dart';
import 'package:mugut_gelsin/utils/dummy_data.dart';
import 'package:mugut_gelsin/utils/region_filter_helper.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  List<Restaurant> _allRestaurants = [];
  List<Restaurant> _filteredRestaurants = [];
  bool _isLoading = true;
  String _selectedCategory = "";

  final List<String> _quickTags = [
    "Ählisi",
    "Burger",
    "Pizza",
    "Döner",
    "Şaşlyk",
    "Sushi",
    "Milli tagamlar",
    "Süýjülikler",
    "Kofe",
  ];

  @override
  void initState() {
    super.initState();
    _fetchRestaurants();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _fetchRestaurants() async {
    setState(() => _isLoading = true);
    try {
      final res = await ApiService().fetchRestaurants();
      if (mounted) {
        setState(() {
          _allRestaurants = res.isNotEmpty ? res : dummyRestaurants;
          _isLoading = false;
        });
        _applyFilter();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _allRestaurants = dummyRestaurants;
          _isLoading = false;
        });
        _applyFilter();
      }
    }
  }

  void _applyFilter() {
    final query = _searchController.text.trim().toLowerCase();
    final regionList = RegionFilterHelper.filterRestaurants(
      restaurants: _allRestaurants,
      context: context,
    );

    setState(() {
      final list = regionList.where((res) {
        // Tag / Kategori kontrolü
        final matchesCategory = _selectedCategory.isEmpty ||
            _selectedCategory == "Ählisi" ||
            res.category.toLowerCase().contains(_selectedCategory.toLowerCase()) ||
            res.menu.any((m) => m.category.toLowerCase().contains(_selectedCategory.toLowerCase()));

        if (!matchesCategory) return false;

        // Arama sorgusu kontrolü
        if (query.isEmpty) return true;

        final nameMatches = res.name.toLowerCase().contains(query);
        final catMatches = res.category.toLowerCase().contains(query);
        final addrMatches = res.address.toLowerCase().contains(query);
        final cityMatches = res.city.toLowerCase().contains(query);
        final menuMatches = res.menu.any((food) =>
            food.name.toLowerCase().contains(query) ||
            food.description.toLowerCase().contains(query) ||
            food.category.toLowerCase().contains(query));

        return nameMatches || catMatches || addrMatches || cityMatches || menuMatches;
      }).toList();

      list.sort((a, b) {
        if (a.isOpen && !b.isOpen) return -1;
        if (!a.isOpen && b.isOpen) return 1;
        return 0;
      });

      _filteredRestaurants = list;
    });
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);
    final isRu = langProvider.selectedLang == "RU";

    final hintText = isRu ? "Поиск ресторанов или блюд..." : "Restoran ýa-da tagam gözläň...";
    final countText = isRu
        ? "Найдено: ${_filteredRestaurants.length}"
        : "Tapylan restoranlar: ${_filteredRestaurants.length}";

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF3D1B87),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Container(
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Theme(
            data: Theme.of(context).copyWith(
              colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: Colors.transparent,
              ),
            ),
            child: TextField(
              controller: _searchController,
              focusNode: _focusNode,
              cursorColor: const Color(0xFF3D1B87),
              onChanged: (_) => _applyFilter(),
              textInputAction: TextInputAction.search,
              style: GoogleFonts.nunito(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: GoogleFonts.nunito(
                  fontSize: 14,
                  color: Colors.grey.shade500,
                ),
                prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF3D1B87), size: 22),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, color: Colors.grey, size: 20),
                        onPressed: () {
                          _searchController.clear();
                          _applyFilter();
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: InputBorder.none,
                focusedBorder: InputBorder.none,
                enabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
              ),
            ),
          ),
        ),
        titleSpacing: 0,
        actions: const [SizedBox(width: 12)],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF3D1B87)),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Hızlı Kategori Seçimi
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: _quickTags.map((tag) {
                        final isSelected = (_selectedCategory.isEmpty && tag == "Ählisi") ||
                            _selectedCategory == tag;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                _selectedCategory = (tag == "Ählisi") ? "" : tag;
                              });
                              _applyFilter();
                            },
                            borderRadius: BorderRadius.circular(20),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                              decoration: BoxDecoration(
                                color: isSelected ? const Color(0xFF3D1B87) : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xFF3D1B87)
                                      : Colors.grey.shade300,
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                tag,
                                style: GoogleFonts.nunito(
                                  fontSize: 13,
                                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                                  color: isSelected ? Colors.white : Colors.black87,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),

                // Sonuç Sayacı
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        countText,
                        style: GoogleFonts.nunito(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      if (_searchController.text.isNotEmpty || _selectedCategory.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _searchController.clear();
                              _selectedCategory = "";
                            });
                            _applyFilter();
                          },
                          child: Text(
                            isRu ? "Очистить" : "Arassala",
                            style: GoogleFonts.nunito(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF3D1B87),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // Restoran Listesi veya Boş Durum
                Expanded(
                  child: _filteredRestaurants.isEmpty
                      ? Center(
                          child: SingleChildScrollView(
                            child: Padding(
                              padding: const EdgeInsets.all(32.0),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 80,
                                    height: 80,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF3D1B87).withOpacity(0.08),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.search_off_rounded,
                                      size: 40,
                                      color: Color(0xFF3D1B87),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    isRu ? "Ничего не найдено" : "Netije tapylmady",
                                    style: GoogleFonts.nunito(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    isRu
                                        ? "Попробуйте изменить поисковый запрос или фильтр"
                                        : "Gözleg sözüňizi üýtgedip ýa-da başga açar sözler bilen barlap görüň",
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.nunito(
                                      fontSize: 14,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.only(top: 6, bottom: 24),
                          itemCount: _filteredRestaurants.length,
                          itemBuilder: (context, index) {
                            final res = _filteredRestaurants[index];
                            return Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              child: VerticalRestaurantCard(res: res),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
