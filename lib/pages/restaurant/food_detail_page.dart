import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/providers/cart_provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/widgets/cart_dialogs.dart';
import 'package:mugut_gelsin/pages/cart/cart_page.dart';
import 'package:mugut_gelsin/pages/home/widgets/review_section.dart';
import 'package:mugut_gelsin/pages/restaurant/restaurant_detail_page.dart' show detectFoodCategory;
import 'package:mugut_gelsin/services/api_service.dart';

class FoodDetailPage extends StatefulWidget {
  final Food food;
  final String? restaurantId;
  final String? restaurantName;
  final double? minOrderAmount;
  final double? deliveryFee;
  final bool restaurantIsOpen;
  final String? deliveryTime;

  const FoodDetailPage({
    super.key,
    required this.food,
    this.restaurantId,
    this.restaurantName,
    this.minOrderAmount,
    this.deliveryFee,
    this.restaurantIsOpen = true,
    this.deliveryTime,
  });

  @override
  State<FoodDetailPage> createState() => _FoodDetailPageState();
}

class _FoodDetailPageState extends State<FoodDetailPage> {
  final TextEditingController _noteController = TextEditingController();
  int _quantity = 1;
  int _selectedSpiciness = 0; // 0: Ajysyz, 1: Ajy
  bool _isFavorite = false;

  final Set<Food> _selectedExtras = {};
  List<Food> _restaurantDrinks = [];
  List<Food> _restaurantSides = [];
  bool _isLoadingExtras = true;

  static final List<Food> _defaultDrinks = [
    Food(
      id: 'extra_coca_cola_1l',
      name: 'Coca Cola 1 Lt',
      description: 'Sowuk gazly içgi 1 Lt',
      price: 25.0,
      imageUrl: 'https://images.unsplash.com/photo-1622483767028-3f66f32aef97?w=200&auto=format&fit=crop&q=80',
      category: 'drinks',
    ),
    Food(
      id: 'extra_coca_cola_330',
      name: 'Coca Cola 330 ML',
      description: 'Demir gutuda sowuk kola',
      price: 12.0,
      imageUrl: 'https://images.unsplash.com/photo-1622483767028-3f66f32aef97?w=200&auto=format&fit=crop&q=80',
      category: 'drinks',
    ),
    Food(
      id: 'extra_fanta_330',
      name: 'Fanta 330 ML',
      description: 'Portally gazly içgi',
      price: 12.0,
      imageUrl: 'https://images.unsplash.com/photo-1624552184280-9e9631bbeee9?w=200&auto=format&fit=crop&q=80',
      category: 'drinks',
    ),
    Food(
      id: 'extra_sprite_330',
      name: 'Sprite 330 ML',
      description: 'Limonly gazly içgi',
      price: 12.0,
      imageUrl: 'https://images.unsplash.com/photo-1625772299848-391b6a87d7b3?w=200&auto=format&fit=crop&q=80',
      category: 'drinks',
    ),
    Food(
      id: 'extra_suw_500',
      name: 'Arassa Suw 500 ML',
      description: 'Gazsyz arassa agyz suwy',
      price: 5.0,
      imageUrl: 'https://images.unsplash.com/photo-1548839140-29a749e1bc4e?w=200&auto=format&fit=crop&q=80',
      category: 'drinks',
    ),
  ];

  static final List<Food> _defaultSides = [
    Food(
      id: 'extra_ayran_170',
      name: 'Kiçi Aýran 170 ml',
      description: 'Gatykly salkyn aýran',
      price: 6.0,
      imageUrl: 'https://images.unsplash.com/photo-1550547660-d9450f859349?w=200&auto=format&fit=crop&q=80',
      category: 'drinks',
    ),
    Food(
      id: 'extra_soda_330',
      name: 'Gazly Suw (Soda) 330 ml',
      description: 'Çüýşe sowuk gazly suw',
      price: 5.0,
      imageUrl: 'https://images.unsplash.com/photo-1622483767028-3f66f32aef97?w=200&auto=format&fit=crop&q=80',
      category: 'drinks',
    ),
    Food(
      id: 'extra_fries',
      name: 'Fri Kartoşka (Çips)',
      description: 'Çuryldawuk gyzgyn fri we sous',
      price: 20.0,
      imageUrl: 'https://images.unsplash.com/photo-1576107232684-1279f3908594?w=200&auto=format&fit=crop&q=80',
      category: 'main',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadRestaurantExtras();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadRestaurantExtras() async {
    if (widget.restaurantId == null || widget.restaurantId!.isEmpty) {
      _useFallbackExtras();
      return;
    }
    try {
      final collection = FirebaseFirestore.instance.collection('Dukkanlar');
      DocumentSnapshot doc = await collection.doc(widget.restaurantId).get();
      if (!doc.exists) {
        final query = await collection.where('id', isEqualTo: widget.restaurantId).limit(1).get();
        if (query.docs.isNotEmpty) {
          doc = query.docs.first;
        }
      }

      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;
        final restaurant = ApiService().mapFirestoreToRestaurant(data, doc.id);

        final drinks = <Food>[];
        final sides = <Food>[];

        for (final f in restaurant.menu) {
          if (f.id == widget.food.id) continue;
          final cat = detectFoodCategory(f);
          if (cat == 'drinks') {
            drinks.add(f);
          } else if (cat == 'salad' ||
              cat == 'other' ||
              f.name.toLowerCase().contains('fri') ||
              f.name.toLowerCase().contains('kartoşka') ||
              f.name.toLowerCase().contains('sous') ||
              f.name.toLowerCase().contains('salat')) {
            sides.add(f);
          }
        }

        if (mounted) {
          setState(() {
            _restaurantDrinks = drinks.isNotEmpty ? drinks : _defaultDrinks;
            _restaurantSides = sides.isNotEmpty ? sides : _defaultSides;
            _isLoadingExtras = false;
          });
          return;
        }
      }
    } catch (e) {
      debugPrint("Error loading restaurant extras: $e");
    }

    if (mounted) {
      _useFallbackExtras();
    }
  }

  void _useFallbackExtras() {
    setState(() {
      _restaurantDrinks = _defaultDrinks;
      _restaurantSides = _defaultSides;
      _isLoadingExtras = false;
    });
  }

  Widget _buildSmartImage(String url, {BoxFit fit = BoxFit.cover}) {
    if (url.startsWith('http')) {
      return Image.network(
        url,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFFF3F4F6),
          child: const Center(
            child: Icon(Icons.fastfood_rounded, color: Color(0xFF5D24C6), size: 40),
          ),
        ),
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            color: const Color(0xFFF3F4F6),
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D24C6)),
            ),
          );
        },
      );
    } else {
      return Image.asset(
        url,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFFF3F4F6),
          child: const Center(
            child: Icon(Icons.fastfood_rounded, color: Color(0xFF5D24C6), size: 40),
          ),
        ),
      );
    }
  }

  void _onAddToCart({bool quickOrder = false}) {
    final lang = context.read<LanguageProvider>();
    final isRu = lang.selectedLang == 'RU';

    if (!widget.restaurantIsOpen) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(lang.get('shop_closed_warning').isNotEmpty
              ? lang.get('shop_closed_warning')
              : (isRu ? "Этот ресторан сейчас закрыт." : "Bu restoran häzir ýapyk.")),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final cartProvider = context.read<CartProvider>();

    String finalNote = "";
    if (_selectedSpiciness == 1) {
      finalNote = isRu ? "Острое" : "Ajy";
    } else {
      finalNote = isRu ? "Не острое" : "Ajysyz";
    }
    if (_noteController.text.trim().isNotEmpty) {
      finalNote += " - ${_noteController.text.trim()}";
    }

    void addItems() {
      // Add primary food
      cartProvider.addToCart(
        widget.food,
        restaurantId: widget.restaurantId,
        restaurantName: widget.restaurantName,
        minOrderAmount: widget.minOrderAmount,
        deliveryFee: widget.deliveryFee,
        note: finalNote.isNotEmpty ? finalNote : null,
        quantity: _quantity,
      );

      // Add selected extras
      for (final extra in _selectedExtras) {
        cartProvider.addToCart(
          extra,
          restaurantId: widget.restaurantId,
          restaurantName: widget.restaurantName,
          minOrderAmount: widget.minOrderAmount,
          deliveryFee: widget.deliveryFee,
          quantity: 1,
        );
      }
    }

    if (cartProvider.canAddToCart(widget.restaurantId)) {
      addItems();

      if (quickOrder) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CartPage()),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("${widget.food.name} (${_quantity}x) ${lang.get('added_to_cart')}"),
            backgroundColor: const Color(0xFF5D24C6),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        );
        Navigator.pop(context);
      }
    } else {
      CartDialogs.showDifferentRestaurantDialog(
        context: context,
        food: widget.food,
        restaurantId: widget.restaurantId,
        restaurantName: widget.restaurantName,
        minOrderAmount: widget.minOrderAmount,
        deliveryFee: widget.deliveryFee,
        note: finalNote.isNotEmpty ? finalNote : null,
        quantity: _quantity,
        onSuccess: () {
          for (final extra in _selectedExtras) {
            cartProvider.addToCart(
              extra,
              restaurantId: widget.restaurantId,
              restaurantName: widget.restaurantName,
              minOrderAmount: widget.minOrderAmount,
              deliveryFee: widget.deliveryFee,
              quantity: 1,
            );
          }
          if (quickOrder) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CartPage()),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(lang.get('cart_cleared_and_added')),
                backgroundColor: const Color(0xFF5D24C6),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            );
            Navigator.pop(context);
          }
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    final isRu = lang.selectedLang == 'RU';

    final String resName = (widget.restaurantName != null && widget.restaurantName!.isNotEmpty)
        ? widget.restaurantName!
        : "Alem Kafe";

    final double baseTotal = widget.food.price * _quantity;
    final double extrasTotal = _selectedExtras.fold(0.0, (total, f) => total + f.price);
    final double totalPrice = baseTotal + extrasTotal;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF2B0F6B),
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Color(0xFF2B0F6B),
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Colors.white, size: 24),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          resName,
          style: const TextStyle(
            fontFamily: 'Inter',
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: Center(
              child: InkWell(
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(isRu ? "Жалоба отправлена" : "Şikaýat kabul edildi"),
                      backgroundColor: const Color(0xFF5D24C6),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text("⚠️", style: TextStyle(fontSize: 11)),
                      const SizedBox(width: 4),
                      Text(
                        isRu ? "Сообщить" : "Bildir",
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 📸 Hero Food Image & Floating Badges
            Stack(
              children: [
                Hero(
                  tag: 'food_${widget.food.id}_${widget.restaurantId}',
                  child: SizedBox(
                    height: 220,
                    width: double.infinity,
                    child: _buildSmartImage(widget.food.imageUrl, fit: BoxFit.cover),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  height: 60,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.5),
                        ],
                      ),
                    ),
                  ),
                ),
                // Delivery Time Badge
                Positioned(
                  bottom: 12,
                  left: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.timer_outlined, color: Colors.white, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          (widget.deliveryTime != null && widget.deliveryTime!.isNotEmpty)
                              ? widget.deliveryTime!
                              : (isRu ? "30–45 мин" : "30–45 dk"),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Favorite Heart Button
                Positioned(
                  bottom: 10,
                  right: 14,
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _isFavorite = !_isFavorite;
                      });
                    },
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        _isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                        color: const Color(0xFFE11D48),
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // 🏷️ Food Title, Price & Description
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.food.name,
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF1E0A45),
                              ),
                            ),
                            if (widget.food.description.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                widget.food.description,
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 13,
                                  color: Color(0xFF6B7280),
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        "${widget.food.price.toStringAsFixed(0)} TMT",
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF5D24C6),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const Divider(height: 1, color: Color(0xFFF3F4F6)),

            // ⭐️ 1. Komentariýalar (Customer Reviews Section)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: ReviewSection(
                restaurantId: widget.restaurantId ?? '',
                docId: null,
              ),
            ),

            const Divider(height: 1, color: Color(0xFFF3F4F6)),

            // 🥤 2. İçecekler / Içgiler Listesi
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Text("🥤", style: TextStyle(fontSize: 16)),
                          const SizedBox(width: 8),
                          Text(
                            isRu ? "Напитки" : "Içgiler",
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1E0A45),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        isRu ? "Выберите напиток" : "Içgi saýlaň",
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11.5,
                          color: Color(0xFF5D24C6),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_isLoadingExtras)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16.0),
                      child: Center(
                        child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D24C6)),
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _restaurantDrinks.length,
                      separatorBuilder: (context, index) => const Divider(height: 1, color: Color(0xFFF3F4F6)),
                      itemBuilder: (context, index) {
                        final drink = _restaurantDrinks[index];
                        final isSelected = _selectedExtras.contains(drink);
                        return InkWell(
                          onTap: () {
                            setState(() {
                              if (isSelected) {
                                _selectedExtras.remove(drink);
                              } else {
                                _selectedExtras.add(drink);
                              }
                            });
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 9.0),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: Checkbox(
                                    value: isSelected,
                                    activeColor: const Color(0xFF5D24C6),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                                    onChanged: (val) {
                                      setState(() {
                                        if (val == true) {
                                          _selectedExtras.add(drink);
                                        } else {
                                          _selectedExtras.remove(drink);
                                        }
                                      });
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    drink.name,
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 13,
                                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                      color: const Color(0xFF1E0A45),
                                    ),
                                  ),
                                ),
                                Text(
                                  "+${drink.price.toStringAsFixed(0)} TMT",
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF5D24C6),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),

            const Divider(height: 1, color: Color(0xFFF3F4F6)),

            // ❤️ 3. Ýany bilen gowy gider (Side Dishes / Accompaniments)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text("❤️", style: TextStyle(fontSize: 14)),
                      const SizedBox(width: 6),
                      Text(
                        isRu ? "Хорошо сочетается" : "Ýany bilen gowy gider",
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFE11D48),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (!_isLoadingExtras)
                    Column(
                      children: _restaurantSides.map((side) {
                        final isSelected = _selectedExtras.contains(side);
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: isSelected ? const Color(0xFFFAF5FF) : const Color(0xFFF9FAFB),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected ? const Color(0xFF5D24C6) : const Color(0xFFF3F4F6),
                              width: isSelected ? 1.4 : 1,
                            ),
                          ),
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                if (isSelected) {
                                  _selectedExtras.remove(side);
                                } else {
                                  _selectedExtras.add(side);
                                }
                              });
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: Checkbox(
                                      value: isSelected,
                                      activeColor: const Color(0xFF5D24C6),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                                      onChanged: (val) {
                                        setState(() {
                                          if (val == true) {
                                            _selectedExtras.add(side);
                                          } else {
                                            _selectedExtras.remove(side);
                                          }
                                        });
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: SizedBox(
                                      width: 42,
                                      height: 42,
                                      child: _buildSmartImage(side.imageUrl, fit: BoxFit.cover),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          side.name,
                                          style: const TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF1E0A45),
                                          ),
                                        ),
                                        if (side.description.isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            side.description,
                                            style: const TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 10.5,
                                              color: Color(0xFF9CA3AF),
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  Text(
                                    "${side.price.toStringAsFixed(0)} TMT",
                                    style: const TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF5D24C6),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),

            const Divider(height: 1, color: Color(0xFFF3F4F6)),

            // 🌶️ 4. Ajylyk derejesi (Spiciness)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isRu ? "Степень остроты" : "Ajylyk derejesi",
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1E0A45),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => setState(() => _selectedSpiciness = 0),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                            decoration: BoxDecoration(
                              color: _selectedSpiciness == 0 ? const Color(0xFFFAF5FF) : const Color(0xFFF9FAFB),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _selectedSpiciness == 0 ? const Color(0xFF5D24C6) : const Color(0xFFF3F4F6),
                                width: _selectedSpiciness == 0 ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text("🌱", style: TextStyle(fontSize: 14)),
                                const SizedBox(width: 6),
                                Text(
                                  isRu ? "Не острое" : "Ajysyz",
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: _selectedSpiciness == 0 ? const Color(0xFF5D24C6) : const Color(0xFF4B5563),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: InkWell(
                          onTap: () => setState(() => _selectedSpiciness = 1),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                            decoration: BoxDecoration(
                              color: _selectedSpiciness == 1 ? const Color(0xFFFAF5FF) : const Color(0xFFF9FAFB),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _selectedSpiciness == 1 ? const Color(0xFF5D24C6) : const Color(0xFFF3F4F6),
                                width: _selectedSpiciness == 1 ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text("🌶️", style: TextStyle(fontSize: 14)),
                                const SizedBox(width: 6),
                                Text(
                                  isRu ? "Острое" : "Ajy",
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: _selectedSpiciness == 1 ? const Color(0xFF5D24C6) : const Color(0xFF4B5563),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ✍️ 5. Restorana bellik (Order Note)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
              child: TextField(
                controller: _noteController,
                maxLength: 120,
                decoration: InputDecoration(
                  hintText: isRu
                      ? "Примечание к заказу (по желанию)..."
                      : "Restorana bellik (islege görä)...",
                  hintStyle: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: Color(0xFF9CA3AF),
                  ),
                  counterText: "",
                  filled: true,
                  fillColor: const Color(0xFFF9FAFB),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFF3F4F6)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFF3F4F6)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF5D24C6), width: 1.5),
                  ),
                ),
              ),
            ),

            // 🔢 6. Sargyt Sany (Stepper & Total)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F3FF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove, size: 18, color: Color(0xFF5D24C6)),
                          onPressed: () {
                            if (_quantity > 1) {
                              setState(() => _quantity--);
                            }
                          },
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            "$_quantity",
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF1E0A45),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add, size: 18, color: Color(0xFF5D24C6)),
                          onPressed: () {
                            setState(() => _quantity++);
                          },
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        isRu ? "Общая сумма" : "Jemi baha",
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          color: Color(0xFF9CA3AF),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        "${totalPrice.toStringAsFixed(0)} TMT",
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1E0A45),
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

      // 🛒 7. Sticky Dual-Button Bottom Bar
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              // Sol Buton: "Çalt sargyt et"
              Expanded(
                flex: 1,
                child: OutlinedButton(
                  onPressed: () => _onAddToCart(quickOrder: true),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF5D24C6), width: 1.6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  child: Text(
                    isRu ? "Быстрый заказ" : "Çalt sargyt et",
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      color: Color(0xFF5D24C6),
                      fontWeight: FontWeight.w900,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Sag Buton: "Sebede goş" + Dinamik Fiyat
              Expanded(
                flex: 1,
                child: ElevatedButton(
                  onPressed: () => _onAddToCart(quickOrder: false),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.restaurantIsOpen ? const Color(0xFF5D24C6) : Colors.grey[400],
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                    elevation: 2,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        widget.restaurantIsOpen
                            ? (isRu ? "В корзину" : "Sebede goş")
                            : (isRu ? "Закрыто" : "Ýapyk"),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 13.5,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          "${totalPrice.toStringAsFixed(0)} TMT",
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
