import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/providers/cart_provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/widgets/cart_dialogs.dart';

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

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Widget _buildSmartImage(String url, {BoxFit fit = BoxFit.cover}) {
    if (url.startsWith('http')) {
      return Image.network(
        url,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFFF3F4F6),
          child: const Center(
            child: Icon(Icons.fastfood_rounded, color: Color(0xFF5D24C6), size: 48),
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
            child: Icon(Icons.fastfood_rounded, color: Color(0xFF5D24C6), size: 48),
          ),
        ),
      );
    }
  }

  void _onAddToCart() {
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

    if (cartProvider.canAddToCart(widget.restaurantId)) {
      cartProvider.addToCart(
        widget.food,
        restaurantId: widget.restaurantId,
        restaurantName: widget.restaurantName,
        minOrderAmount: widget.minOrderAmount,
        deliveryFee: widget.deliveryFee,
        note: finalNote.isNotEmpty ? finalNote : null,
        quantity: _quantity,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("${widget.food.name} (${_quantity}x) ${lang.get('added_to_cart')}"),
          backgroundColor: const Color(0xFF5D24C6),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        ),
      );
      Navigator.pop(context);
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
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(lang.get('cart_cleared_and_added')),
              backgroundColor: const Color(0xFF5D24C6),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            ),
          );
          Navigator.pop(context);
        },
      );
    }
  }

  void _onShare() {
    final lang = context.read<LanguageProvider>();
    Clipboard.setData(ClipboardData(text: "${widget.food.name} - ${widget.food.price} TMT | Mugt Gelsin"));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(lang.selectedLang == 'RU' ? "Информация о блюде скопирована!" : "Tagam maglumaty göçürildi!"),
        backgroundColor: const Color(0xFF5D24C6),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    final isRu = lang.selectedLang == 'RU';

    final double totalPrice = widget.food.price * _quantity;
    final String resName = (widget.restaurantName != null && widget.restaurantName!.isNotEmpty) 
        ? widget.restaurantName! 
        : "Alem Kafe";

    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          // Hero Header Image & Floating Buttons
          SliverAppBar(
            expandedHeight: 330,
            pinned: true,
            elevation: 0,
            backgroundColor: Colors.white,
            leading: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Color(0xFF1E0A45), size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            actions: [
              // Share Button
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.ios_share_rounded, color: Color(0xFF1E0A45), size: 20),
                    onPressed: _onShare,
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Favorite Button
              Padding(
                padding: const EdgeInsets.only(right: 12.0, top: 8.0, bottom: 8.0),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      _isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: const Color(0xFF5D24C6),
                      size: 22,
                    ),
                    onPressed: () {
                      setState(() {
                        _isFavorite = !_isFavorite;
                      });
                    },
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Hero(
                tag: 'food_${widget.food.id}_${widget.restaurantId}',
                child: _buildSmartImage(
                  widget.food.imageUrl,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),

          // Main Sheet Body
          SliverToBoxAdapter(
            child: Container(
              transform: Matrix4.translationValues(0.0, -28.0, 0.0),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 15,
                    offset: Offset(0, -3),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Restaurant Header Card
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            color: Color(0xFF5D24C6),
                            shape: BoxShape.circle,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(Icons.coffee_rounded, color: Colors.white, size: 18),
                              SizedBox(height: 1),
                              Text(
                                "Alem Kafe",
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 6.5,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      resName,
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF1E0A45),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 17),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isRu ? "Кафе • ⭐ 4.7 (128 отзывов)" : "Kafe • ⭐ 4.7 (128 ses)",
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 13,
                                  color: Color(0xFF6B7280),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // Food Title & Price Row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Left: Food Title & Subtitle
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.food.name,
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF1E0A45),
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                isRu ? "Завтрак" : "Ertirlik tagamy",
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 15,
                                  color: Color(0xFF9CA3AF),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),

                        // Right: Highlight Price Badge with Spark Rays
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF08A),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                "${widget.food.price.toStringAsFixed(0)} TMT",
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF1E0A45),
                                ),
                              ),
                            ),
                            // Top-Right Sparks
                            Positioned(
                              top: -10,
                              right: -10,
                              child: CustomPaint(
                                size: const Size(20, 20),
                                painter: _SparkleRaysPainter(color: const Color(0xFFEAB308)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // 3 Specification Pills (Preparation time, 1 portion, 310 kcal)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFF3F4F6), width: 1.2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.02),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          // Pill 1: Preparation time
                          Expanded(
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFDCFCE7),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.access_time_rounded, color: Color(0xFF16A34A), size: 19),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isRu ? "Время приготовления" : "Taýýarlama wagty",
                                        style: const TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 10,
                                          color: Color(0xFF6B7280),
                                          fontWeight: FontWeight.w600,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        widget.deliveryTime ?? (isRu ? "15–20 мин" : "15–20 min"),
                                        style: const TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 12.5,
                                          color: Color(0xFF16A34A),
                                          fontWeight: FontWeight.w900,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(width: 1, height: 28, color: const Color(0xFFF3F4F6)),

                          // Pill 2: 1 Portion
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4.0),
                              child: Row(
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFEDE9FE),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.restaurant_rounded, color: Color(0xFF5D24C6), size: 18),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          isRu ? "1 порция" : "1 porsiýa",
                                          style: const TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 10,
                                            color: Color(0xFF6B7280),
                                            fontWeight: FontWeight.w600,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          isRu ? "1 порция" : "1 porsiýa",
                                          style: const TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 12.5,
                                            color: Color(0xFF1E0A45),
                                            fontWeight: FontWeight.w900,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Container(width: 1, height: 28, color: const Color(0xFFF3F4F6)),

                          // Pill 3: Calories
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(left: 4.0),
                              child: Row(
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFEDE9FE),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.local_fire_department_rounded, color: Color(0xFF5D24C6), size: 19),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          isRu ? "310 ккал" : "310 kkal",
                                          style: const TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 10,
                                            color: Color(0xFF6B7280),
                                            fontWeight: FontWeight.w600,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          isRu ? "310 ккал" : "310 kkal",
                                          style: const TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 12.5,
                                            color: Color(0xFF1E0A45),
                                            fontWeight: FontWeight.w900,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Düşündiriş Section
                    Row(
                      children: [
                        const Icon(Icons.chat_bubble_outline_rounded, color: Color(0xFF5D24C6), size: 20),
                        const SizedBox(width: 8),
                        Text(
                          isRu ? "Описание" : "Düşündiriş",
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF5D24C6),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.food.description.isNotEmpty 
                          ? widget.food.description 
                          : (isRu 
                              ? "Подается со свежим луком, петрушкой и лимоном.\nГотовится острое или не острое по вашему желанию."
                              : "Täze sogan, maýdanoz we limon bilen hödürlenýär.\nIslege görä ajy ýa-da ajysyz taýýarlanýar."),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13.5,
                        color: Color(0xFF4B5563),
                        height: 1.45,
                        fontWeight: FontWeight.w500,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Acylik derejesi Section
                    Row(
                      children: [
                        const Icon(Icons.local_fire_department_outlined, color: Color(0xFF5D24C6), size: 20),
                        const SizedBox(width: 8),
                        Text(
                          isRu ? "Степень остроты" : "Ajylyk derejesi",
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1E0A45),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        // Option 1: Ajysyz
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedSpiciness = 0;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              decoration: BoxDecoration(
                                color: _selectedSpiciness == 0 ? const Color(0xFFFBF8FF) : const Color(0xFFFAFAFA),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: _selectedSpiciness == 0 ? const Color(0xFF5D24C6) : const Color(0xFFF3F4F6),
                                  width: _selectedSpiciness == 0 ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Text("🌶️", style: TextStyle(fontSize: 16)),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      isRu ? "Не острое" : "Ajysyz",
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                        color: Color(0xFF1E0A45),
                                      ),
                                    ),
                                  ),
                                  if (_selectedSpiciness == 0)
                                    const Icon(Icons.check_circle_rounded, color: Color(0xFF5D24C6), size: 20),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Option 2: Ajy
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedSpiciness = 1;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              decoration: BoxDecoration(
                                color: _selectedSpiciness == 1 ? const Color(0xFFFBF8FF) : const Color(0xFFFAFAFA),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: _selectedSpiciness == 1 ? const Color(0xFF5D24C6) : const Color(0xFFF3F4F6),
                                  width: _selectedSpiciness == 1 ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Text("🌶️", style: TextStyle(fontSize: 16)),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      isRu ? "Острое" : "Ajy",
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                        color: Color(0xFF1E0A45),
                                      ),
                                    ),
                                  ),
                                  if (_selectedSpiciness == 1)
                                    const Icon(Icons.check_circle_rounded, color: Color(0xFF5D24C6), size: 20),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Eýik bellik (islege görä) Section
                    Row(
                      children: [
                        const Icon(Icons.calendar_today_outlined, color: Color(0xFF5D24C6), size: 19),
                        const SizedBox(width: 8),
                        Text(
                          isRu ? "Примечание к заказу (по желанию)" : "Goşmaça bellik (islege görä)",
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1E0A45),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAFAFA),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFF3F4F6)),
                      ),
                      child: Stack(
                        children: [
                          TextField(
                            controller: _noteController,
                            maxLength: 120,
                            onChanged: (text) {
                              setState(() {});
                            },
                            decoration: InputDecoration(
                              hintText: isRu 
                                  ? "Например: добавьте лимон, не слишком соленое..."
                                  : "Mysal: Goşmaça limon goşuň, duzy azrak bolsun...",
                              hintStyle: const TextStyle(
                                fontFamily: 'Inter',
                                color: Color(0xFF9CA3AF),
                                fontSize: 13,
                                fontStyle: FontStyle.italic,
                              ),
                              border: InputBorder.none,
                              counterText: "",
                              contentPadding: const EdgeInsets.only(bottom: 24, top: 10),
                            ),
                            maxLines: 2,
                          ),
                          Positioned(
                            right: 0,
                            bottom: 8,
                            child: Text(
                              "${_noteController.text.length}/120",
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                color: Color(0xFF9CA3AF),
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Sargyt maglumatlary Section
                    Row(
                      children: [
                        const Icon(Icons.assignment_outlined, color: Color(0xFF5D24C6), size: 20),
                        const SizedBox(width: 8),
                        Text(
                          isRu ? "Детали заказа" : "Sargyt maglumatlary",
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1E0A45),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Stepper & Jemi Price Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Quantity Stepper Container
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F3FF),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              GestureDetector(
                                onTap: () {
                                  if (_quantity > 1) {
                                    setState(() {
                                      _quantity--;
                                    });
                                  }
                                },
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF5D24C6),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.remove, color: Colors.white, size: 18),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 20),
                                child: Text(
                                  "$_quantity",
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF1E0A45),
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _quantity++;
                                  });
                                },
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF5D24C6),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.add, color: Colors.white, size: 18),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Total Price (Jemi)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              isRu ? "Итого:" : "Jemi:",
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12,
                                color: Color(0xFF6B7280),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              "${totalPrice.toStringAsFixed(0)} TMT",
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF1E0A45),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 28),

                    // Bottom Action Button ("Sebede goş")
                    GestureDetector(
                      onTap: _onAddToCart,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        decoration: BoxDecoration(
                          color: widget.restaurantIsOpen ? const Color(0xFF5D24C6) : Colors.grey[400],
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: widget.restaurantIsOpen
                              ? [
                                  BoxShadow(
                                    color: const Color(0xFF5D24C6).withValues(alpha: 0.35),
                                    blurRadius: 18,
                                    offset: const Offset(0, 7),
                                  ),
                                ]
                              : null,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Cart Icon with Sparkles
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    const Icon(Icons.shopping_cart_outlined, color: Colors.white, size: 26),
                                    Positioned(
                                      top: -6,
                                      right: -8,
                                      child: CustomPaint(
                                        size: const Size(14, 14),
                                        painter: _SparkleRaysPainter(color: const Color(0xFFFDE047)),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),

                            // Center Text: "Sebede goş"
                            Text(
                              widget.restaurantIsOpen 
                                  ? (isRu ? "В корзину" : "Sebede goş")
                                  : (isRu ? "Ресторан закрыт" : "Restoran ýapyk"),
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: 0.2,
                              ),
                            ),

                            // Right Price: e.g. "150 TMT" in Gold
                            Text(
                              "${totalPrice.toStringAsFixed(0)} TMT",
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFFFDE047),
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
          ),
        ],
      ),
    );
  }
}

// Custom Painter for Decorative Sparkle Rays (Matching Screenshot)
class _SparkleRaysPainter extends CustomPainter {
  final Color color;

  _SparkleRaysPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Ray 1 (Top right diagonal)
    canvas.drawLine(const Offset(6, 6), const Offset(14, 0), paint);
    // Ray 2 (Middle horizontal)
    canvas.drawLine(const Offset(6, 9), const Offset(16, 8), paint);
    // Ray 3 (Bottom diagonal)
    canvas.drawLine(const Offset(6, 12), const Offset(13, 16), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

