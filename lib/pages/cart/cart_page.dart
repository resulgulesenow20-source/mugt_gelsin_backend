import 'package:flutter/material.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/cart_provider.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/pages/cart/checkout_page.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/pages/home/widgets/logo_mark_widget.dart';
import 'package:mugut_gelsin/pages/cart/widgets/animated_cart_mascot.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/services/api_service.dart';
import 'package:mugut_gelsin/utils/dummy_data.dart';
import 'package:mugut_gelsin/presentation/common/cards/compact_food_card.dart';

class _AppBarLogo extends StatelessWidget {
  const _AppBarLogo();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Transform.translate(
          offset: const Offset(-8.0, 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 6.0, top: 10.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(width: 12, height: 4, decoration: BoxDecoration(color: const Color(0xFFFFC824), borderRadius: BorderRadius.circular(2))),
                    const SizedBox(height: 4),
                    Container(width: 8, height: 4, decoration: BoxDecoration(color: const Color(0xFFFFC824), borderRadius: BorderRadius.circular(2))),
                    const SizedBox(height: 4),
                    Container(width: 16, height: 4, decoration: BoxDecoration(color: const Color(0xFFFFC824), borderRadius: BorderRadius.circular(2))),
                  ],
                ),
              ),
              Text(
                "m",
                style: GoogleFonts.nunito(
                  color: const Color(0xFF6BCC5E),
                  fontWeight: FontWeight.w800,
                  fontSize: 40,
                  height: 0.9,
                  letterSpacing: -2.0,
                ),
              ),
            ],
          ),
        ),
        RichText(
          text: TextSpan(
            style: GoogleFonts.nunito(
              fontWeight: FontWeight.w800,
              fontSize: 26,
              letterSpacing: -0.8,
              height: 0.85,
            ),
            children: const [
              TextSpan(text: "gel", style: TextStyle(color: Color(0xFF6BCC5E))),
              TextSpan(text: "s", style: TextStyle(color: Color(0xFFFFC824))),
              TextSpan(text: "in", style: TextStyle(color: Color(0xFF6BCC5E))),
            ],
          ),
        ),
      ],
    );
  }
}

class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  List<Restaurant> _allRestaurants = [];
  bool _isLoadingSuggestions = false;

  @override
  void initState() {
    super.initState();
    _loadRestaurants();
  }

  Future<void> _loadRestaurants() async {
    setState(() => _isLoadingSuggestions = true);
    try {
      final apiService = ApiService();
      final restaurants = await apiService.fetchRestaurants();
      final resList = restaurants.isNotEmpty ? restaurants : dummyRestaurants;

      if (mounted) {
        setState(() {
          _allRestaurants = resList;
          _isLoadingSuggestions = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _allRestaurants = dummyRestaurants;
          _isLoadingSuggestions = false;
        });
      }
    }
  }

  List<FoodWithRestaurant> _getSameRestaurantSuggestions(String? currentResId, String? currentResName, List<dynamic> cartItems) {
    if (_allRestaurants.isEmpty) return [];

    // Find the current restaurant
    Restaurant? restaurant;
    if (currentResId != null && currentResId.isNotEmpty) {
      try {
        restaurant = _allRestaurants.firstWhere((r) => r.id == currentResId);
      } catch (_) {}
    }
    if (restaurant == null && currentResName != null && currentResName.isNotEmpty) {
      try {
        restaurant = _allRestaurants.firstWhere((r) => r.name.toLowerCase() == currentResName.toLowerCase());
      } catch (_) {}
    }

    if (restaurant == null || restaurant.menu.isEmpty) return [];

    final inCartNames = cartItems.map((e) => e.food.name.toLowerCase()).toSet();

    final List<FoodWithRestaurant> availableFoods = [];
    for (var food in restaurant.menu) {
      if (!inCartNames.contains(food.name.toLowerCase())) {
        availableFoods.add(FoodWithRestaurant(
          food: food,
          restaurantId: restaurant.id,
          restaurantName: restaurant.name,
        ));
      }
    }

    // Sort cheapest first
    availableFoods.sort((a, b) => a.food.price.compareTo(b.food.price));
    return availableFoods;
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = context.watch<CartProvider>();
    final langProvider = context.watch<LanguageProvider>();
    final cartItems = cartProvider.items;
    final sameResSuggestions = _getSameRestaurantSuggestions(cartProvider.restaurantId, cartProvider.restaurantName, cartItems);

    return Scaffold(
      backgroundColor: const Color(0xFF2B0F6B),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2B0F6B),
        elevation: 0,
        centerTitle: true,
        toolbarHeight: 75,
        title: const _AppBarLogo(),
        actions: [
          if (cartItems.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Color(0xFFFFD500), size: 28),
              onPressed: () => _showClearCartDialog(context, cartProvider, langProvider),
            ),
        ],
      ),
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: Color(0xFFF9F7FC), // Very light purple background
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: cartItems.isEmpty
            ? _buildEmptyCart(context, langProvider)
            : SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 6),
                    const Center(
                      child: Text(
                        "Sebedim",
                        style: TextStyle(
                          fontFamily: 'Inter',
                          color: Color(0xFF130A2A),
                          fontWeight: FontWeight.w900,
                          fontSize: 20,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),

                    // 1. Sepetteki Ürünler
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      itemCount: cartItems.length,
                      itemBuilder: (context, index) {
                        final item = cartItems[index];

                        return Dismissible(
                          key: Key(item.food.name),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            color: Colors.redAccent.withOpacity(0.1),
                            child: const Icon(Icons.delete_outline, color: Colors.redAccent),
                          ),
                          onDismissed: (direction) {
                            cartProvider.removeFromCart(item);
                          },
                          child: _buildCartItemCard(cartProvider, item, langProvider),
                        );
                      },
                    ),

                    // 2. Sadece O Restorana Ait Yana Kayan En Ucuz Menüler / İçecekler
                    if (sameResSuggestions.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              langProvider.selectedLang == 'TR'
                                  ? "Yanına ekleyebilirsiniz"
                                  : (langProvider.selectedLang == 'TM'
                                      ? "Ýanyna goşup bilersiňiz"
                                      : "Добавьте к заказу"),
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                                color: Color(0xFF130A2A),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              "${cartProvider.restaurantName ?? 'Restoran'} menýusyndan amatly teklipler",
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11,
                                color: Colors.grey,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 180,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: sameResSuggestions.length,
                          itemBuilder: (context, index) {
                            final item = sameResSuggestions[index];
                            return Padding(
                              padding: const EdgeInsets.only(right: 10.0),
                              child: CompactFoodCard(
                                food: item.food,
                                restaurantId: item.restaurantId,
                                restaurantName: item.restaurantName,
                              ),
                            );
                          },
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    // 3. Sipariş Özeti ve Buton
                    _buildOrderSummary(context, cartProvider, langProvider),
                  ],
                ),
              ),
      ),
    );
  }

  void _showClearCartDialog(BuildContext context, CartProvider cart, LanguageProvider lang) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(lang.translate('clear_cart')),
        content: Text(lang.translate('clear_cart_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(lang.translate('cancel'), style: const TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () {
              cart.clearCart();
              Navigator.pop(context);
            },
            child: Text(lang.translate('clear'), style: const TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }

  Widget _buildCartItemCard(CartProvider cartProvider, dynamic item, LanguageProvider langProvider) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: (item.food.imageUrl != null && item.food.imageUrl.isNotEmpty)
                ? Image.network(
                    item.food.imageUrl,
                    width: 85,
                    height: 85,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 85,
                      height: 85,
                      color: const Color(0xFFF3F2F8),
                      child: const Icon(Icons.restaurant_menu, color: Color(0xFF2B0F6B), size: 28),
                    ),
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        width: 85,
                        height: 85,
                        color: const Color(0xFFF3F2F8),
                        child: const Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2B0F6B)),
                          ),
                        ),
                      );
                    },
                  )
                : Container(
                    width: 85,
                    height: 85,
                    color: const Color(0xFFF3F2F8),
                    child: const Icon(Icons.restaurant_menu, color: Color(0xFF2B0F6B), size: 28),
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.food.name,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF130A2A)),
                ),
                if (item.food.description != null && item.food.description.toString().trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.food.description.toString().trim(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11.5,
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w400,
                      height: 1.2,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  "${item.food.price.toStringAsFixed(2)} TMT",
                  style: const TextStyle(
                    color: Color(0xFF2B0F6B),
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                if (item.note != null && item.note!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      "${langProvider.get('order_note')}: ${item.note}",
                      style: const TextStyle(
                        color: Colors.orange,
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.withOpacity(0.2)),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildQuantityBtn(
                        icon: Icons.remove,
                        color: const Color(0xFF2B0F6B),
                        onPressed: () => cartProvider.removeFromCart(item),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Text(
                          "${item.quantity}",
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF130A2A)),
                        ),
                      ),
                      _buildQuantityBtn(
                        icon: Icons.add,
                        color: const Color(0xFF2B0F6B),
                        onPressed: () => cartProvider.addToCart(
                          item.food, 
                          note: item.note,
                          restaurantId: cartProvider.restaurantId,
                          restaurantName: cartProvider.restaurantName,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuantityBtn({required IconData icon, required Color color, required VoidCallback onPressed}) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(4.0),
        child: Icon(icon, size: 20, color: color),
      ),
    );
  }

  Widget _buildEmptyCart(BuildContext context, LanguageProvider lang) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicHeight(
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(32),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        )
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AnimatedCartMascot(size: 240),
                        const SizedBox(height: 32),
                        const Text(
                          "Sebediňiz entek boş!",
                          style: TextStyle(fontFamily: 'Inter', fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF2B0F6B)),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          "Häzir lezzetli tagamlaryň birini saýlaň\nwe sebediňizi doldurmaga başlaň.",
                          textAlign: TextAlign.center,
                          style: TextStyle(fontFamily: 'Inter', color: Colors.grey.shade600, fontSize: 14, height: 1.5, fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(height: 32),
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: () => context.read<NavigationProvider>().switchToHomeWithAllProducts(),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFFD500),
                              foregroundColor: const Color(0xFF2B0F6B),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              elevation: 0,
                            ),
                            child: const Text("Sargyt etmäge başla", style: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w900)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Container(
                    margin: const EdgeInsets.only(left: 20, right: 20, bottom: 120, top: 20),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        )
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFDF0F7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.auto_awesome_rounded, color: Color(0xFFFFD500), size: 24),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "Şu gün nämä isleyär?",
                                style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w900, fontSize: 14, color: Color(0xFF2B0F6B)),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Bir tagam saýla, keýpiňi göter.",
                                style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w500, fontSize: 12, color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: Color(0xFF2B0F6B)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildOrderSummary(BuildContext context, CartProvider cart, LanguageProvider lang) {
    final double subtotal = cart.totalPrice;
    final double minOrderAmount = cart.minOrderAmount; 
    final bool isBelowMinOrder = subtotal < minOrderAmount;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 88),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Jemi", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF666666))),
              Text("${subtotal.toStringAsFixed(2)} TMT", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF130A2A))),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Divider(color: Color(0xFFEEEEEE), thickness: 1, height: 1),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Umumy baha", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF130A2A))),
              Text(
                "${subtotal.toStringAsFixed(2)} TMT",
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF130A2A),
                ),
              ),
            ],
          ),
          if (isBelowMinOrder) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Colors.red, size: 16),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      lang.get('min_order_warning')
                          .replaceAll('{min}', minOrderAmount.toStringAsFixed(0))
                          .replaceAll('{rem}', (minOrderAmount - subtotal).toStringAsFixed(2)),
                      style: const TextStyle(color: Colors.red, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: isBelowMinOrder
                  ? null
                  : () {
                      Navigator.of(context, rootNavigator: true).push(
                        MaterialPageRoute(builder: (context) => const CheckoutPage()),
                      );
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFD500),
                disabledBackgroundColor: Colors.grey.shade300,
                foregroundColor: const Color(0xFF130A2A),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "Sargydy tamamla",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

