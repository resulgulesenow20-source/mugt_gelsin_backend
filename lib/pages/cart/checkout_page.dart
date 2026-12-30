import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mugut_gelsin/providers/cart_provider.dart';
import 'package:mugut_gelsin/providers/address_provider.dart';
import 'package:mugut_gelsin/providers/payment_provider.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart' as app_auth;
import 'package:mugut_gelsin/models/address_model.dart';
import 'package:mugut_gelsin/models/order_model.dart';
import 'package:mugut_gelsin/pages/orders/order_tracking_page.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:mugut_gelsin/services/api_service.dart';
import 'package:mugut_gelsin/pages/profile/my_addresses_page.dart';
import 'package:mugut_gelsin/models/campaign_model.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:mugut_gelsin/services/analytics_service.dart';
import 'package:mugut_gelsin/providers/coupon_provider.dart';
import 'package:mugut_gelsin/models/coupon_model.dart';
import 'package:mugut_gelsin/providers/lucky_reward_provider.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/models/delivery_zone_model.dart';
import 'package:mugut_gelsin/widgets/min_order_info_dialog.dart';
class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  bool _isLoading = false;
  bool _orderSubmitted = false;
  String _paymentMethod = 'kapida_nakit'; // 'kapida_nakit', 'kapida_kart', 'online_kart'
  String? _selectedCardId;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final TextEditingController _couponController = TextEditingController();
  
  Campaign? _appliedCampaign;
  bool _isCheckingCoupon = false;
  bool _useWalletBalance = false;
  double _discountAmount = 0.0;
  Restaurant? _restaurant;
  String? _lastAutoShownMinKey;
  bool _isMinOrderDialogOpen = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _noteController.dispose();
    _couponController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    AnalyticsService.trackScreen("Sipariş Onay & Ödeme", detail: "Adres ve ödeme yöntemi seçiyor");
    // Sayfa açıldığında adresleri yükle
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AddressProvider>().fetchAddresses();
      context.read<PaymentProvider>().fetchCards();
      
      final cart = context.read<CartProvider>();
      _loadRestaurant(cart.restaurantId, cart.restaurantName);

      // Varsayılan verileri AuthProvider'dan alıp dolduralım
      final auth = context.read<app_auth.AuthProvider>();
      if (auth.userData?['name'] != null && auth.userData?['name'] != 'Kullanıcı') {
        _nameController.text = auth.userData?['name'];
      }
      if (auth.userData?['phone'] != null) {
        _phoneController.text = auth.userData?['phone'];
      }
    });
  }

  Future<void> _loadRestaurant(String? resId, String? resName) async {
    try {
      Restaurant? found = await ApiService().fetchShopOrRestaurant(resId, name: resName);
      if (found == null) {
        final resList = await ApiService().fetchRestaurants();
        if (resId != null && resId.isNotEmpty) {
          try {
            found = resList.firstWhere((r) =>
                r.id == resId ||
                r.docId == resId ||
                r.mugutId == resId ||
                r.phone == resId ||
                (r.phone != null && resId.replaceAll('+', '') == r.phone!.replaceAll('+', '')));
          } catch (_) {}
        }
        if (found == null && resName != null && resName.isNotEmpty) {
          try {
            found = resList.firstWhere((r) => r.name.toLowerCase().trim() == resName.toLowerCase().trim());
          } catch (_) {}
        }
      }
      if (mounted && found != null) {
        setState(() => _restaurant = found);
      }
    } catch (e) {
      debugPrint("CheckoutPage: error loading restaurant: $e");
    }
  }

  bool _isFreeDeliveryBySpecialOffer(double subtotal) {
    if (_restaurant == null || !_restaurant!.specialOfferActive) return false;
    final minAmount = _restaurant!.parsedSpecialOfferMinAmount;
    if (subtotal < minAmount) return false;

    final type = (_restaurant!.specialOfferType ?? '').toLowerCase();
    final text = (_restaurant!.specialOfferText ?? '').toLowerCase();
    return type == 'free_delivery' ||
        text.contains('mugt eltip berme') ||
        text.contains('mugt eltip') ||
        text.contains('eltip bermek mugt') ||
        text.contains('бесплатная доставка') ||
        text.contains('ücretsiz teslimat');
  }

  bool _isGiftSpecialOffer(double subtotal) {
    if (_restaurant == null || !_restaurant!.specialOfferActive) return false;
    final minAmount = _restaurant!.parsedSpecialOfferMinAmount;
    if (subtotal < minAmount) return false;

    final type = (_restaurant!.specialOfferType ?? '').toLowerCase();
    final text = (_restaurant!.specialOfferText ?? '').toLowerCase();
    return type == 'gift' ||
        text.contains('sowgat') ||
        text.contains('подарок') ||
        text.contains('hediye');
  }

  (DeliveryZone?, double) _resolveZoneAndMinOrder(CartProvider cart, Address? address) {
    final addressProvider = Provider.of<AddressProvider>(context, listen: false);
    final selectedAddr = address ??
        (addressProvider.addresses.isNotEmpty
            ? addressProvider.addresses.firstWhere((a) => a.isDefault, orElse: () => addressProvider.addresses.first)
            : null);

    final activeZone = (selectedAddr != null)
        ? (_restaurant?.getActiveZone(
              selectedAddr.latitude,
              selectedAddr.longitude,
              userRegion: selectedAddr.city,
              userDistrict: selectedAddr.district,
            ) ??
            (_restaurant?.deliveryZones.isNotEmpty == true ? _restaurant!.deliveryZones.first : null))
        : (_restaurant?.deliveryZones.isNotEmpty == true ? _restaurant!.deliveryZones.first : null);

    double minOrderAmount = cart.minOrderAmount;
    if (_restaurant != null) {
      if (activeZone != null && activeZone.minOrder > 0) {
        minOrderAmount = activeZone.minOrder;
      } else if (_restaurant!.minOrderAmount > 0) {
        minOrderAmount = _restaurant!.minOrderAmount;
      } else if (cart.minOrderAmount > 0) {
        minOrderAmount = cart.minOrderAmount;
      } else {
        minOrderAmount = 0.0;
      }
    }
    return (activeZone, minOrderAmount);
  }

  double _getRestaurantOfferDiscount(double subtotal) {
    if (_restaurant == null) return 0.0;
    return _restaurant!.calculateOfferDiscount(subtotal);
  }

  void _removeCoupon() {
    setState(() {
      _couponController.clear();
      _appliedCampaign = null;
      _discountAmount = 0.0;
    });
  }

  Future<void> _applyCoupon(CartProvider cart, LanguageProvider lang, [String? directCode]) async {
    final code = (directCode ?? _couponController.text).trim().toUpperCase();
    if (code.isEmpty) return;
    _couponController.text = code;

    setState(() => _isCheckingCoupon = true);

    try {
      final authProvider = context.read<app_auth.AuthProvider>();
      final customerUid = authProvider.user?.uid;

      if (code == 'MUGUT5' || code == 'ILK5') {
        if (customerUid != null) {
          final pastOrders = await FirebaseFirestore.instance.collection('Emirler').where('customerUid', isEqualTo: customerUid).get();
          if (pastOrders.docs.isNotEmpty) {
            throw lang.selectedLang == 'RU'
                ? "Этот промокод действует только на первый заказ!"
                : "Bu kupon diňe ilkinji sargydyňyzda ulanylyp bilner!";
          }
        }
        
        if (cart.totalPrice < 5) {
          throw "${lang.get('below_min_amount')}: 5 TMT";
        }

        setState(() {
          _appliedCampaign = Campaign(
            id: 'ilk_siparis',
            shopId: cart.restaurantId ?? '',
            title: lang.selectedLang == 'RU' ? 'Скидка на первый заказ' : 'Ilkinji sargyt arzanladyşy',
            description: lang.selectedLang == 'RU' ? 'Скидка 5 TMT на ваш первый заказ' : 'Ilkinji sargydyňyza ýörite 5 TMT arzanladyş',
            type: 'fixed',
            value: 5.0,
            code: code,
            minAmount: 5.0,
            isActive: true,
          );
          _discountAmount = 5.0;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("${lang.get('coupon_applied')} 5.00 TMT"),
              backgroundColor: const Color(0xFF10B981),
            ),
          );
        }
        return;
      }

      if (code == 'MUGT20') {
        final double discount = cart.totalPrice * 0.20;
        setState(() {
          _appliedCampaign = Campaign(
            id: 'mugt20',
            shopId: cart.restaurantId ?? '',
            title: lang.selectedLang == 'RU' ? 'Приветственная скидка 20%' : 'Hoş geldiňiz 20% arzanladyş',
            description: lang.selectedLang == 'RU' ? 'Скидка 20% на весь заказ' : 'Ähli sargyda 20% arzanladyş',
            type: 'percentage',
            value: 20.0,
            code: code,
            minAmount: 0.0,
            isActive: true,
          );
          _discountAmount = discount;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("${lang.get('coupon_applied')} ${discount.toStringAsFixed(2)} TMT"),
              backgroundColor: const Color(0xFF10B981),
            ),
          );
        }
        return;
      }

      if (code == 'MUGT50') {
        if (cart.totalPrice < 150) {
          throw "${lang.get('below_min_amount')}: 150 TMT";
        }
        setState(() {
          _appliedCampaign = Campaign(
            id: 'mugt50',
            shopId: cart.restaurantId ?? '',
            title: 'Mugt 50 TMT',
            description: lang.selectedLang == 'RU' ? 'Скидка 50 TMT на заказ от 150 TMT' : '150 TMT we ýokary sargytlarda 50 TMT arzanladyş',
            type: 'fixed',
            value: 50.0,
            code: code,
            minAmount: 150.0,
            isActive: true,
          );
          _discountAmount = 50.0;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("${lang.get('coupon_applied')} 50.00 TMT"),
              backgroundColor: const Color(0xFF10B981),
            ),
          );
        }
        return;
      }

      final apiService = ApiService();
      final campaigns = await apiService.fetchCampaigns();
      
      final currentShopIds = <String>{
        if (cart.restaurantId != null) cart.restaurantId!,
        if (cart.restaurantId != null) cart.restaurantId!.replaceAll('+', ''),
        if (_restaurant?.id != null) _restaurant!.id,
        if (_restaurant?.docId != null) _restaurant!.docId!,
        if (_restaurant?.mugutId != null) _restaurant!.mugutId!,
        if (_restaurant?.phone != null) _restaurant!.phone!,
        if (_restaurant?.phone != null) _restaurant!.phone!.replaceAll('+', ''),
      }..removeWhere((s) => s.isEmpty);

      final campaign = campaigns.firstWhere(
        (c) {
          if (c.code?.toUpperCase() != code) return false;
          if (c.shopId.isEmpty) return true;
          final cShopIdClean = c.shopId.replaceAll('+', '').trim();
          if (currentShopIds.contains(c.shopId) || currentShopIds.contains(cShopIdClean)) return true;
          if (cart.restaurantName != null && c.title.toLowerCase().contains(cart.restaurantName!.toLowerCase().trim())) return true;
          return false;
        },
        orElse: () => throw lang.get('invalid_coupon'),
      );

      if (cart.totalPrice < campaign.minAmount) {
        throw "${lang.get('below_min_amount')}: ${campaign.minAmount.toStringAsFixed(0)} TMT";
      }

      double discount = 0.0;
      if (campaign.type == 'percentage') {
        discount = cart.totalPrice * (campaign.value / 100);
      } else {
        discount = campaign.value;
      }

      setState(() {
        _appliedCampaign = campaign;
        _discountAmount = discount;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("${lang.get('coupon_applied')} ${discount.toStringAsFixed(2)} TMT"),
            backgroundColor: const Color(0xFF10B981),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
      setState(() {
        _appliedCampaign = null;
        _discountAmount = 0.0;
      });
    } finally {
      setState(() => _isCheckingCoupon = false);
    }
  }

  void _showCouponSelectionBottomSheet(BuildContext context, CartProvider cart, LanguageProvider lang) {
    final couponProvider = context.read<CouponProvider>();
    if (couponProvider.coupons.isEmpty) {
      couponProvider.fetchCoupons(lang.selectedLang);
    }

    final isRu = lang.selectedLang == 'RU';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2B0F6B).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.confirmation_num_rounded, color: Color(0xFF2B0F6B), size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      isRu ? "Выберите купон" : "Kupon Saýlaň",
                      style: GoogleFonts.nunito(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF130A2A),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Consumer<CouponProvider>(
                builder: (context, cp, _) {
                  if (cp.isLoading) {
                    return const Padding(
                      padding: EdgeInsets.all(32.0),
                      child: Center(child: CircularProgressIndicator(color: Color(0xFF2B0F6B))),
                    );
                  }

                  final list = cp.coupons.isNotEmpty
                      ? cp.coupons
                      : [
                          Coupon(
                            id: '1',
                            code: 'MUGT20',
                            title: isRu ? 'Приветственная скидка' : 'Hoş geldiňiz arzanladyşy',
                            description: isRu ? 'Скидка 20% на весь заказ!' : 'Ähli sargyda ýörite 20% arzanladyş!',
                            discountAmount: 20,
                            expiryDate: DateTime.now().add(const Duration(days: 30)),
                            type: 'percentage',
                          ),
                          Coupon(
                            id: '2',
                            code: 'MUGT50',
                            title: 'Mugt 50 TMT',
                            description: isRu ? 'Скидка 50 TMT на заказы от 150 TMT!' : '150 TMT we ýokary sargytlarda 50 TMT arzanladyş!',
                            discountAmount: 50,
                            expiryDate: DateTime.now().add(const Duration(days: 15)),
                            type: 'fixed',
                          ),
                        ];

                  return Column(
                    children: list.map((c) {
                      final isCurrentApplied = _appliedCampaign?.code?.toUpperCase() == c.code.toUpperCase();

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isCurrentApplied ? const Color(0xFFF6F3FB) : const Color(0xFFF8F7FC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isCurrentApplied ? const Color(0xFF2B0F6B) : const Color(0xFFE5E2EC),
                            width: isCurrentApplied ? 1.6 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF2B0F6B),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                c.type == 'percentage' ? "%${c.discountAmount.toInt()}" : "${c.discountAmount.toInt()} TMT",
                                style: GoogleFonts.nunito(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    c.title,
                                    style: GoogleFonts.nunito(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14.5,
                                      color: const Color(0xFF130A2A),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    c.description,
                                    style: GoogleFonts.nunito(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade200,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      c.code,
                                      style: GoogleFonts.nunito(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 11,
                                        letterSpacing: 1.0,
                                        color: const Color(0xFF2B0F6B),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: () {
                                Navigator.pop(ctx);
                                if (isCurrentApplied) {
                                  _removeCoupon();
                                } else {
                                  _applyCoupon(cart, lang, c.code);
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isCurrentApplied ? Colors.red.shade600 : const Color(0xFF2B0F6B),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              child: Text(
                                isCurrentApplied
                                    ? (isRu ? "Удалить" : "Aýyr")
                                    : (isRu ? "Применить" : "Ulan"),
                                style: GoogleFonts.nunito(fontWeight: FontWeight.w800, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _sendOrderToFirebase(
    BuildContext context,
    CartProvider cart,
    Address? address,
    PaymentProvider paymentProvider,
    LanguageProvider lang,
  ) async {
    if (_isLoading || _orderSubmitted) return;

    if (address == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(lang.get('select_address_error'))),
      );
      return;
    }

    // 🔒 Market ýa-da restoran ýapyk bolsa sargyt kabul edilmeýär
    if (_restaurant != null && !_restaurant!.isOpen) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            lang.selectedLang == 'RU'
                ? 'Этот магазин/ресторан сейчас закрыт. Оформление невозможно.'
                : 'Bu market/restoran häzir ýapyk. Sargyt tabşyryp bolmaýar.',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // 📍 Teslimat Bölgesi (Geofencing & Delivery Zone) Doğrulaması:
    // Restoran müşterinin seçtiği adrese teslimat yapmıyorsa siparişi kesinlikle engelle!
    if (_restaurant != null) {
      final bool canDeliver = _restaurant!.canDeliverTo(
        userLat: address.latitude,
        userLng: address.longitude,
        userRegion: address.city,
        userDistrict: address.district,
        userAddress: address.fullAddress,
      );

      if (!canDeliver) {
        final bool isMkt = _restaurant!.isMarket;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isMkt
                  ? (lang.selectedLang == 'RU'
                      ? 'Выбранный адрес находится вне зоны доставки маркета. Пожалуйста, выберите другой адрес.'
                      : 'Saýlanan salgy marketiň eltip berme çäginden daşarda. Başga salgy saýlaň.')
                  : (lang.selectedLang == 'RU'
                      ? 'Выбранный адрес находится вне зоны доставки ресторана. Пожалуйста, выберите другой адрес.'
                      : 'Saýlanan salgy restoranyň eltip berme çäginden daşarda. Başga salgy saýlaň.'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            backgroundColor: const Color(0xFFDC2626),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
          ),
        );
        return;
      }
    }

    // 🛡️ Minimum sargyt tutaryny barla (arzanladyş/kupon aýrylandan soňky jemi tölenmeli tutar boýunça)
    final (guardZone, effectiveMinOrder) = _resolveZoneAndMinOrder(cart, address);
    if (effectiveMinOrder > 0) {
      final luckyRewardGuard = context.read<LuckyRewardProvider>().reward;
      final double luckyGuard = luckyRewardGuard != null ? luckyRewardGuard.calculateDiscount(cart.totalPrice) : 0.0;
      final double pepsiGuard = (luckyRewardGuard != null && luckyRewardGuard.type == 'pepsi') ? 1.0 : 0.0;
      final double offerGuard = _getRestaurantOfferDiscount(cart.totalPrice);
      double walletGuard = 0.0;
      if (_useWalletBalance) {
        final double availableWallet = context.read<app_auth.AuthProvider>().walletBalance;
        final double remTotal = cart.totalPrice + pepsiGuard - _discountAmount - luckyGuard - offerGuard;
        if (availableWallet > 0) {
          walletGuard = availableWallet >= remTotal ? remTotal : availableWallet;
        }
      }
      final double baseFeeGuard = (guardZone != null && guardZone.fee > 0)
          ? guardZone.fee
          : (_restaurant?.deliveryFee ?? cart.deliveryFee);
      final bool freeDelivGuard = _isFreeDeliveryBySpecialOffer(cart.totalPrice) ||
          (luckyRewardGuard != null && luckyRewardGuard.type == 'free_delivery');
      final double delivFeeGuard = freeDelivGuard ? 0.0 : baseFeeGuard;
      final double payableGuard = (cart.totalPrice + pepsiGuard + delivFeeGuard - _discountAmount - walletGuard - luckyGuard - offerGuard).clamp(0.0, double.infinity);

      if (payableGuard < effectiveMinOrder) {
        showMinOrderInfoDialog(
          context: context,
          minOrderAmount: effectiveMinOrder,
          subtotal: payableGuard,
          originalSubtotal: cart.totalPrice,
          remainingAmount: effectiveMinOrder - payableGuard,
          totalSaved: _discountAmount + walletGuard + luckyGuard + offerGuard,
          lang: lang,
          onAddItems: () => Navigator.of(context).pop(),
        );
        return;
      }
    }

    if (_paymentMethod == 'online_kart') {
      if (paymentProvider.cards.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(lang.get('add_payment_error'))),
        );
        return;
      }
      _selectedCardId ??= paymentProvider.cards.firstWhere((c) => c.isDefault, orElse: () => paymentProvider.cards.first).id;
    }

    setState(() {
      _isLoading = true;
    });

    bool navigatedToTracking = false;
    try {
      final authProvider = context.read<app_auth.AuthProvider>();
      final luckyProvider = context.read<LuckyRewardProvider>();
      final navProvider = context.read<NavigationProvider>();
      final rootNav = Navigator.of(context, rootNavigator: true);
      final customerName = _nameController.text.trim();
      final customerPhone = _phoneController.text.trim();
      final orderNote = _noteController.text.trim();
      final customerUid = await authProvider.ensureUserIdentified(customerPhone, customerName);
      
      if (customerName.isEmpty || customerName == 'Kullanıcı') {
        throw lang.translate('customer_name_label');
      }

      final storedName = authProvider.userData?['name']?.toString() ?? "";
      if (storedName != customerName) {
        await authProvider.updateUserData({'name': customerName});
      }

      if (customerPhone.isNotEmpty) {
        final storedPhone = authProvider.userData?['phone']?.toString() ?? "";
        if (storedPhone != customerPhone) {
          await authProvider.updateUserData({'phone': customerPhone});
        }
      }

      final activeReward = luckyProvider.reward;
      final double luckyDiscount = (activeReward != null) ? activeReward.calculateDiscount(cart.totalPrice) : 0.0;
      final double pepsiCost = (activeReward != null && activeReward.type == 'pepsi') ? 1.0 : 0.0;
      final double offerDiscount = _getRestaurantOfferDiscount(cart.totalPrice);

      double walletDiscount = 0.0;
      if (_useWalletBalance) {
        final double availableWallet = authProvider.walletBalance;
        final double remainingTotal = cart.totalPrice + pepsiCost - _discountAmount - luckyDiscount - offerDiscount;
        if (availableWallet > 0) {
          walletDiscount = availableWallet >= remainingTotal ? remainingTotal : availableWallet;
        }
      }

      final orderRef = FirebaseFirestore.instance.collection('Emirler').doc();
      final firestoreId = orderRef.id;

      final List<Map<String, dynamic>> orderItems = cart.items.map((item) => {
        'name': item.food.name,
        'quantity': item.quantity,
        'price': item.food.price,
        'note': item.note,
        'imageUrl': item.food.imageUrl,
      }).toList();

      String orderSummaryText = cart.items
          .map((item) => "${item.quantity}x ${item.food.name}${item.note != null ? " (${item.note})" : ""}")
          .join(", ");

      if (activeReward != null && activeReward.type == 'pepsi') {
        orderItems.add({
          'name': '0.5L Pepsi (Bagt Çarhy - 1 TMT Kola)',
          'quantity': 1,
          'price': 1.0,
          'note': 'Bagt Çarhy Aksiýasy (1 TMT Kola)',
          'imageUrl': 'https://images.unsplash.com/photo-1629203851122-3726ecdf080e?w=500',
        });
        orderSummaryText += ", 1x 0.5L Pepsi (1 TMT Kola)";
      }

      final bool hasFreeDeliverySpecialOffer = _isFreeDeliveryBySpecialOffer(cart.totalPrice);
      final bool hasGiftSpecialOffer = _isGiftSpecialOffer(cart.totalPrice);

      if (hasGiftSpecialOffer && (_restaurant?.specialOfferText?.isNotEmpty ?? false)) {
        orderSummaryText += ", 🎁 ${_restaurant!.specialOfferText}";
      }

      final activeZone = _restaurant?.getActiveZone(
        address.latitude,
        address.longitude,
        userRegion: address.city,
        userDistrict: address.district,
      ) ?? (_restaurant?.deliveryZones.isNotEmpty == true ? _restaurant!.deliveryZones.first : null);

      final double baseDeliveryFee = (activeZone != null && activeZone.fee > 0)
          ? activeZone.fee
          : (_restaurant?.deliveryFee ?? cart.deliveryFee);

      final double orderDeliveryFee = (hasFreeDeliverySpecialOffer || (activeReward != null && activeReward.type == 'free_delivery'))
          ? 0.0
          : baseDeliveryFee;

      final double calculatedTotal = (cart.totalPrice + pepsiCost + orderDeliveryFee - _discountAmount - walletDiscount - luckyDiscount - offerDiscount).clamp(0.0, double.infinity);

      final String orderDeliveryTime = (activeZone?.deliveryTime != null && activeZone!.deliveryTime!.trim().isNotEmpty)
          ? activeZone.deliveryTime!.trim()
          : ((_restaurant?.deliveryTime != null && _restaurant!.deliveryTime.trim().isNotEmpty)
              ? _restaurant!.deliveryTime.trim()
              : '25-35 min');

      final orderData = {
        'customerUid': customerUid,
        'id': firestoreId,
        'firestore_id': firestoreId,
        'shop_id': cart.restaurantId ?? 'unknown_shop',
        'shop_name': cart.restaurantName ?? lang.get('unnamed_shop'),
        'customer': customerName,
        'customerName': customerName,
        'contact': customerPhone.isNotEmpty ? customerPhone : 'N/A',
        'customerPhone': customerPhone.isNotEmpty ? customerPhone : 'N/A',
        'summary': orderSummaryText,
        'note': orderNote,
        'total': calculatedTotal.toStringAsFixed(2),
        'totalPrice': calculatedTotal,
        'deliveryFee': orderDeliveryFee,
        'teslimatUcreti': orderDeliveryFee,
        'originalPrice': cart.totalPrice,
        'hasFreeDeliveryOffer': hasFreeDeliverySpecialOffer,
        'giftOffer': hasGiftSpecialOffer ? (_restaurant?.specialOfferText ?? '') : null,
        'discountAmount': _discountAmount + luckyDiscount + offerDiscount,
        'couponDiscountAmount': _discountAmount,
        'luckyDiscountAmount': luckyDiscount,
        'restaurantOfferDiscount': offerDiscount,
        'restaurantOfferTitle': (offerDiscount > 0 || hasFreeDeliverySpecialOffer || hasGiftSpecialOffer)
            ? (_restaurant?.specialOfferText ?? '')
            : null,
        'luckyReward': activeReward != null ? {
          'id': activeReward.id,
          'type': activeReward.type,
          'title': activeReward.titleTm,
          'discount': luckyDiscount,
        } : null,
        'walletDiscountAmount': walletDiscount,
        'couponCode': _appliedCampaign?.code,
        'status': 'onay bekliyor',
        'payment': _paymentMethod == 'online_kart' ? 'Onlaýn Töleg' : (_paymentMethod == 'kapida_nakit' ? 'Gapda Nagt' : 'Gapda Kredi Karty'),
        'paymentMethod': _paymentMethod,
        'platform': 'MUGUT GELSİN', 
        'items': orderItems,
        'deliveryAddress': address.fullAddress.isNotEmpty
            ? address.fullAddress
            : [address.city, address.district, address.street, if (address.buildingNo.isNotEmpty) "Jaý: ${address.buildingNo}"].where((s) => s.isNotEmpty).join(', '),
        'addressDescription': address.fullAddress,
        'floor': address.floor,
        'doorNo': address.doorNo,
        'buildingNo': address.buildingNo,
        'street': address.street,
        'district': address.district,
        'city': address.city,
        'koche': address.street,
        'jay': address.buildingNo,
        'kat': address.floor,
        'daire': address.doorNo,
        'deliveryTime': orderDeliveryTime,
        'estimatedDeliveryTime': orderDeliveryTime,
        'latitude': (address.latitude != null && address.latitude != 0.0)
            ? address.latitude
            : _getCheckoutCityCoords(address.city).latitude,
        'longitude': (address.longitude != null && address.longitude != 0.0)
            ? address.longitude
            : _getCheckoutCityCoords(address.city).longitude,
        'time': DateTime.now().toLocal().toString().substring(11, 16),
        'timestamp': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
        'earnedReward': (cart.totalPrice - _discountAmount - luckyDiscount - offerDiscount) >= 100.0 ? 2.0 : 0.0,
        'walletCashback': (cart.totalPrice - _discountAmount - luckyDiscount - offerDiscount) >= 100.0 ? 2.0 : 0.0,
        'mugtGapjykEarned': (cart.totalPrice - _discountAmount - luckyDiscount - offerDiscount) >= 100.0 ? 2.0 : 0.0,
      };

      await orderRef.set(orderData);

      if (activeReward != null) {
        await luckyProvider.useReward();
      }
      
      final double orderFinalPrice = (cart.totalPrice - _discountAmount - luckyDiscount - offerDiscount).clamp(0.0, double.infinity);
      final double earnedReward = orderFinalPrice >= 100.0 ? 2.0 : 0.0;

      if (customerUid.isNotEmpty) {
        final userRef = FirebaseFirestore.instance.collection('users').doc(customerUid);
        final double netChange = earnedReward - walletDiscount;
        if (netChange != 0.0) {
          await userRef.set({
            'walletBalance': FieldValue.increment(netChange),
            'phone': customerPhone,
            'name': customerName,
            'lastOrderAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
      }

      final OrderModel initialOrder = OrderModel.fromFirestore(
        Map<String, dynamic>.from(orderData),
        firestoreId,
      );

      if (!mounted) return;
      if (_isLoading) {
        setState(() {
          _isLoading = false;
          _orderSubmitted = true;
        });
      } else {
        _orderSubmitted = true;
      }
      // 100 TMT üzeri 2 TMT kazanç kutlama penceresi (Türkmençe)
      if (earnedReward >= 2.0) {
        await _showCashbackEarnedDialog(context, earnedReward);
      }
      if (!mounted) return;

      // 1. Ana ekrandaki alt bar sekmesini "Sargytlarym" (Siparişlerim - index: 1) yap
      navProvider.setIndex(1);

      // 2. Ara beyazlama olmadan CheckoutPage üzerinden doğrudan OrderTrackingPage'e geç
      navigatedToTracking = true;
      rootNav.pushAndRemoveUntil(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => OrderTrackingPage(
            orderId: firestoreId,
            earnedReward: earnedReward,
            showSuccessDialog: true,
            initialOrder: initialOrder,
          ),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 180),
        ),
        (route) => route.isFirst,
      );

      // Sepeti geçiş başladıktan hemen sonra temizle (önceki sayfanın yeniden çizilmesini önler)
      cart.clearCart();
      return;

    } catch (e) {
      debugPrint("Sipariş gönderme hatası: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted && !navigatedToTracking) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _showCashbackEarnedDialog(BuildContext context, double reward) async {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    final isRu = lang.selectedLang == 'RU';
    final isTr = lang.selectedLang == 'TR';

    await showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0xFFEDE8F8), width: 1.4),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Kutlama Rozeti
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFDE68A), Color(0xFFF59E0B)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Center(
                  child: Text(
                    "🎉",
                    style: TextStyle(fontSize: 38),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Ana Başlık
              Text(
                isRu ? "Поздравляем! 🎉" : (isTr ? "Tebrikler! 🎉" : "Gutlaýarys! 🎉"),
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFF1E0A45),
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 8),

              // Kazanç Miktarı (Sade Yazı)
              Text(
                isRu
                    ? "Вы получили +${reward.toStringAsFixed(2)} TMT"
                    : (isTr
                        ? "+${reward.toStringAsFixed(2)} TMT Kazandınız!"
                        : "Siz +${reward.toStringAsFixed(2)} TMT gazandyňyz!"),
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFF059669),
                ),
              ),
              const SizedBox(height: 12),

              // Açıklama Metni (Sade Yazı)
              Text(
                isRu
                    ? "За заказ на сумму от 100 TMT на ваш кошелек Mugt Gapjyk зачислено +${reward.toStringAsFixed(2)} TMT sowgat balans."
                    : (isTr
                        ? "100 TMT ve üzeri sipariş verdiğiniz için Mugt Gapjyk hesabınıza +${reward.toStringAsFixed(2)} TMT hediye bakiye eklendi!"
                        : "100 TMT we ýokary sargyt edeniňiz üçin Mugt Gapjyk hasabyňyza +${reward.toStringAsFixed(2)} TMT sowgat balans goşuldy!"),
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF475569),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 10),

              // İpucu / Bilgi Metni (Sade Yazı)
              Text(
                isRu
                    ? "💡 Вы можете использовать его при следующих заказах."
                    : (isTr
                        ? "💡 Sonraki siparişlerinizde harcayabilirsiniz."
                        : "💡 Indiki sargytlaryňyzda ulanyp bilersiňiz."),
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF531ABF),
                ),
              ),
              const SizedBox(height: 22),

              // Tamam Butonu (Sade "Bolýar")
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFD500),
                    foregroundColor: const Color(0xFF1E0A45),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    isRu ? "Понятно" : (isTr ? "Tamam" : "Dowam et"),
                    style: GoogleFonts.nunito(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF1E0A45),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = context.watch<CartProvider>();
    final addressProvider = context.watch<AddressProvider>();
    final langProvider = context.watch<LanguageProvider>();
    final luckyProvider = context.watch<LuckyRewardProvider>();
    final activeLuckyReward = luckyProvider.reward;
    final isRu = langProvider.selectedLang == 'RU';

    final selectedAddress = addressProvider.addresses.isNotEmpty
        ? addressProvider.addresses.firstWhere(
            (a) => a.isDefault,
            orElse: () => addressProvider.addresses.first,
          )
        : null;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text(
          langProvider.translate('complete_order'),
          style: GoogleFonts.nunito(
            fontWeight: FontWeight.w800,
            fontSize: 18,
            letterSpacing: -0.3,
            color: const Color(0xFF1E293B),
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1E293B),
        elevation: 0,
        centerTitle: false,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1E293B), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            color: const Color(0xFFF1F5F9),
            height: 1,
          ),
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Bagt Çarhy Sowgat Banneri
                      if (activeLuckyReward != null) ...[
                        _buildLuckyRewardCheckoutBanner(activeLuckyReward, isRu),
                        const SizedBox(height: 14),
                      ],

                      // Section 1: Eltip bermeli adres
                      _buildDeliveryAddressCard(selectedAddress, langProvider),
                      const SizedBox(height: 16),

                      // Section 2: Töleg usullarym
                      _buildPaymentMethodsSection(context, langProvider),
                      const SizedBox(height: 16),

                      // Section 3: Adyňyz we Familiýaňyz
                      _buildCustomerNameCard(langProvider),
                      const SizedBox(height: 14),

                      // Section 4: Telefon Belgisi
                      _buildPhoneCard(langProvider),
                      const SizedBox(height: 14),

                      // Section 5: Sargyt belgi (Bellik)
                      _buildOrderNoteCard(langProvider),
                      const SizedBox(height: 14),

                      // Section 6: Kupon
                      _buildCouponCard(cartProvider, langProvider),
                      const SizedBox(height: 14),

                      // Section 7: Cüzdan Bakiyesi
                      _buildWalletCard(context.watch<app_auth.AuthProvider>(), langProvider, cartProvider),
                      const SizedBox(height: 14),

                      // Section 8: Sargyt jemi
                      _buildOrderSummaryCard(cartProvider, langProvider),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
              _buildBottomCheckoutBar(context, cartProvider, selectedAddress, langProvider),
            ],
          ),
          if (_isLoading)
            Container(
              color: Colors.white.withValues(alpha: 0.45),
              child: const Center(
                child: CircularProgressIndicator(color: Color(0xFF531ABF)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDeliveryAddressCard(dynamic selectedAddress, LanguageProvider lang) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(lang.translate('delivery_address')),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                child: SizedBox(
                  height: 125,
                  width: double.infinity,
                  child: Stack(
                    children: [
                      if (selectedAddress != null && selectedAddress.latitude != null && selectedAddress.longitude != null)
                        IgnorePointer(
                          child: FlutterMap(
                            options: MapOptions(
                              initialCenter: LatLng(selectedAddress.latitude!, selectedAddress.longitude!),
                              initialZoom: 15.0,
                            ),
                            children: [
                              TileLayer(
                                urlTemplate: 'https://tile.openstreetmap.de/{z}/{x}/{y}.png',
                                subdomains: const [],
                                userAgentPackageName: 'com.mugut.gelsin',
                                tileDisplay: const TileDisplay.instantaneous(),
                                panBuffer: 0,
                                keepBuffer: 2,
                                maxNativeZoom: 19,
                                maxZoom: 19,
                              ),
                              MarkerLayer(
                                markers: [
                                  Marker(
                                    point: LatLng(selectedAddress.latitude!, selectedAddress.longitude!),
                                    width: 40,
                                    height: 40,
                                    child: Container(
                                      decoration: const BoxDecoration(
                                        color: Color(0xFF531ABF),
                                        shape: BoxShape.circle,
                                        boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 6)],
                                      ),
                                      child: const Icon(Icons.location_on_rounded, color: Colors.white, size: 24),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        )
                      else
                        Container(
                          color: const Color(0xFFF8F9FA),
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFF531ABF).withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.location_on_rounded, color: Color(0xFF531ABF), size: 26),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              InkWell(
                onTap: () {
                  Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute(builder: (context) => const MyAddressesPage()),
                  );
                },
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: const Color(0xFF531ABF).withOpacity(0.08),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.location_on_rounded, color: Color(0xFF531ABF), size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              selectedAddress != null ? selectedAddress.title : (lang.selectedLang == 'RU' ? "Другое" : "Başga"),
                              style: GoogleFonts.nunito(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF1E293B),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              selectedAddress != null ? selectedAddress.fullAddress : "233 kwartal, Balkanabat",
                              style: GoogleFonts.nunito(
                                fontSize: 13,
                                color: const Color(0xFF64748B),
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8), size: 24),
                    ],
                  ),
                ),
              ),
              if (selectedAddress != null && _restaurant != null && !_restaurant!.canDeliverTo(
                userLat: selectedAddress.latitude,
                userLng: selectedAddress.longitude,
                userRegion: selectedAddress.city,
                userDistrict: selectedAddress.district,
                userAddress: selectedAddress.fullAddress,
              ))
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: const BoxDecoration(
                    color: Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
                    border: Border(top: BorderSide(color: Color(0xFFFCA5A5))),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded, color: Color(0xFFDC2626), size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _restaurant!.isMarket
                              ? (lang.selectedLang == 'RU'
                                  ? 'Маркет не доставляет по этому адресу. Нажмите для смены адреса.'
                                  : 'Market bu salga eltip bermeýär. Çalyşmak üçin basyň.')
                              : (lang.selectedLang == 'RU'
                                  ? 'Ресторан не доставляет по этому адресу. Нажмите для смены адреса.'
                                  : 'Restoran bu salga eltip bermeýär. Çalyşmak üçin basyň.'),
                          style: GoogleFonts.nunito(
                            color: const Color(0xFFB91C1C),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentMethodsSection(BuildContext context, LanguageProvider langProvider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildSectionTitle(langProvider.translate('payment_methods')),
            Row(
              children: [
                const Icon(Icons.lock_rounded, size: 14, color: Color(0xFF10B981)),
                const SizedBox(width: 4),
                Text(
                  langProvider.translate('safe_payment'),
                  style: GoogleFonts.nunito(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF10B981),
                  ),
                ),
              ],
            ),
          ],
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              _buildPaymentOptionRow(
                value: 'kapida_nakit',
                title: langProvider.translate('payment_cash_door'),
                icon: Icons.payments_outlined,
                isSelected: _paymentMethod == 'kapida_nakit',
                isFirst: true,
              ),
              const Divider(color: Color(0xFFF1F5F9), height: 1, thickness: 1),
              _buildPaymentOptionRow(
                value: 'kapida_kart',
                title: langProvider.translate('payment_card_door'),
                icon: Icons.credit_card_rounded,
                isSelected: _paymentMethod == 'kapida_kart',
              ),
              const Divider(color: Color(0xFFF1F5F9), height: 1, thickness: 1),
              _buildPaymentOptionRow(
                value: 'online_kart',
                title: langProvider.translate('payment_card_online'),
                icon: Icons.account_balance_wallet_outlined,
                isSelected: _paymentMethod == 'online_kart',
                isLast: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentOptionRow({
    required String value,
    required String title,
    required IconData icon,
    required bool isSelected,
    bool isFirst = false,
    bool isLast = false,
  }) {
    return InkWell(
      onTap: () {
        setState(() {
          _paymentMethod = value;
        });
      },
      borderRadius: BorderRadius.vertical(
        top: isFirst ? const Radius.circular(16) : Radius.zero,
        bottom: isLast ? const Radius.circular(16) : Radius.zero,
      ),
      child: Container(
        color: isSelected ? const Color(0xFF531ABF).withOpacity(0.04) : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFF531ABF).withOpacity(0.12)
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                size: 20,
                color: isSelected ? const Color(0xFF531ABF) : const Color(0xFF64748B),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.nunito(
                  fontSize: 15,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                  color: isSelected ? const Color(0xFF531ABF) : const Color(0xFF1E293B),
                ),
              ),
            ),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? const Color(0xFF531ABF) : const Color(0xFFCBD5E1),
                  width: 2,
                ),
              ),
              child: isSelected
                  ? Center(
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFF531ABF),
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(
        title,
        style: GoogleFonts.nunito(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: const Color(0xFF1E293B),
          letterSpacing: -0.2,
        ),
      ),
    );
  }

  InputDecoration _buildCardInputDecoration({
    required String hintText,
    double hintFontSize = 14,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: GoogleFonts.nunito(
        color: const Color(0xFF94A3B8),
        fontSize: hintFontSize,
        fontWeight: FontWeight.w600,
      ),
      filled: false,
      fillColor: Colors.transparent,
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      errorBorder: InputBorder.none,
      disabledBorder: InputBorder.none,
      focusedErrorBorder: InputBorder.none,
      contentPadding: const EdgeInsets.symmetric(vertical: 14),
    );
  }

  Widget _buildCustomerNameCard(LanguageProvider langProvider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(langProvider.translate('customer_name_label')),
        _FocusableCardContainer(
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF531ABF).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.person_rounded, color: Color(0xFF531ABF), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _nameController,
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1E293B),
                  ),
                  decoration: _buildCardInputDecoration(
                    hintText: langProvider.translate('customer_name_label'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPhoneCard(LanguageProvider langProvider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(langProvider.translate('phone')),
        _FocusableCardContainer(
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF531ABF).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.phone_rounded, color: Color(0xFF531ABF), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1E293B),
                  ),
                  decoration: _buildCardInputDecoration(hintText: "+993 ..."),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOrderNoteCard(LanguageProvider langProvider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(langProvider.translate('order_note_label')),
        _FocusableCardContainer(
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF531ABF).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.note_alt_rounded, color: Color(0xFF531ABF), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _noteController,
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1E293B),
                  ),
                  decoration: _buildCardInputDecoration(hintText: "..."),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCouponCard(CartProvider cart, LanguageProvider lang) {
    final isRu = lang.selectedLang == 'RU';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildSectionTitle(isRu ? "Промокод / Купон" : "Kupon kody"),
            InkWell(
              onTap: () => _showCouponSelectionBottomSheet(context, cart, lang),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  children: [
                    const Icon(Icons.confirmation_num_outlined, size: 16, color: Color(0xFF531ABF)),
                    const SizedBox(width: 4),
                    Text(
                      isRu ? "Мои купоны" : "Kuponlarym",
                      style: GoogleFonts.nunito(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF531ABF),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        _FocusableCardContainer(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          overrideBorderColor: _appliedCampaign != null ? const Color(0xFF10B981) : null,
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: (_appliedCampaign != null ? const Color(0xFF10B981) : const Color(0xFF531ABF)).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.discount_rounded,
                  color: _appliedCampaign != null ? const Color(0xFF10B981) : const Color(0xFF531ABF),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _couponController,
                  style: GoogleFonts.nunito(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1E293B),
                  ),
                  decoration: _buildCardInputDecoration(
                    hintText: lang.translate('coupon_input_hint'),
                    hintFontSize: 13.5,
                  ),
                  textCapitalization: TextCapitalization.characters,
                ),
              ),
              if (_isCheckingCoupon)
                const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF531ABF)))
              else
                InkWell(
                  onTap: () {
                    if (_appliedCampaign != null) {
                      _removeCoupon();
                    } else {
                      _applyCoupon(cart, lang);
                    }
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: _appliedCampaign != null
                          ? Colors.red.shade50
                          : const Color(0xFF531ABF).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _appliedCampaign != null ? lang.translate('remove_coupon_btn') : lang.translate('apply_coupon_btn'),
                      style: GoogleFonts.nunito(
                        color: _appliedCampaign != null ? Colors.red.shade600 : const Color(0xFF531ABF),
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWalletCard(app_auth.AuthProvider auth, LanguageProvider langProvider, CartProvider cart) {
    final double balance = auth.walletBalance;
    final isRu = langProvider.selectedLang == 'RU';

    final double offerDiscount = _getRestaurantOfferDiscount(cart.totalPrice);
    final double remainingTotal = cart.totalPrice - _discountAmount - offerDiscount;
    final double potentialDiscount = (balance >= remainingTotal ? remainingTotal : balance).clamp(0.0, double.infinity);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: (balance > 0 ? const Color(0xFF10B981) : const Color(0xFF94A3B8)).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.stars_rounded,
                  color: balance > 0 ? const Color(0xFF10B981) : const Color(0xFF94A3B8),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          isRu ? "Кошелёк Mugt Gapjyk" : (langProvider.selectedLang == 'TR' ? "Mugt Gapjyk (Cüzdan)" : "Mugt Gapjyk Balansy"),
                          style: GoogleFonts.nunito(
                            fontWeight: FontWeight.w800,
                            fontSize: 14.5,
                            color: const Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: balance > 0 ? const Color(0xFF10B981).withOpacity(0.12) : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            "${balance.toStringAsFixed(2)} TMT",
                            style: GoogleFonts.nunito(
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                              color: balance > 0 ? const Color(0xFF047857) : const Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      balance > 0
                          ? (isRu
                              ? "Списать со счета заказа: -${potentialDiscount.toStringAsFixed(2)} TMT"
                              : "Sargyt tutaryndan düşürmek: -${potentialDiscount.toStringAsFixed(2)} TMT")
                          : (isRu
                              ? "Заказывайте от 100 TMT и накапливайте баллы для скидок!"
                              : "100 TMT we ýokary sargyt edip bal toplaň we indiki sargytda arzanladyş alyň!"),
                      style: GoogleFonts.nunito(
                        color: balance > 0 && _useWalletBalance ? const Color(0xFF047857) : const Color(0xFF64748B),
                        fontSize: 12,
                        fontWeight: balance > 0 && _useWalletBalance ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (balance > 0)
                Switch.adaptive(
                  value: _useWalletBalance,
                  activeColor: const Color(0xFF10B981),
                  activeTrackColor: const Color(0xFF10B981).withOpacity(0.3),
                  onChanged: (val) {
                    setState(() {
                      _useWalletBalance = val;
                    });
                  },
                ),
            ],
          ),
          if (_useWalletBalance && balance > 0 && potentialDiscount > 0) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: Color(0xFF059669), size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isRu
                          ? "Баллы применены! Скидка: ${potentialDiscount.toStringAsFixed(2)} TMT"
                          : "Kupon baly ulanyldy! Arzanladyş: ${potentialDiscount.toStringAsFixed(2)} TMT",
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF065F46),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          // 🎁 100 TMT Kampanyası: 100 TMT ve üzeri siparişe 2 TMT Mugt Gapjyk kazancı
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: cart.totalPrice >= 100.0 ? const Color(0xFFFEF3C7) : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: cart.totalPrice >= 100.0 ? const Color(0xFFFDE68A) : const Color(0xFFE2E8F0),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  cart.totalPrice >= 100.0 ? Icons.stars_rounded : Icons.account_balance_wallet_outlined,
                  color: cart.totalPrice >= 100.0 ? const Color(0xFFD97706) : const Color(0xFF64748B),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    cart.totalPrice >= 100.0
                        ? (isRu
                            ? "🎉 За этот заказ (100+ TMT) вам начислится +2.00 TMT в кошелек Mugt Gapjyk!"
                            : (langProvider.selectedLang == 'TR'
                                ? "🎉 100 TMT ve üzeri bu siparişinizden Mugt Gapjyk'a +2.00 TMT bakiye kazanacaksınız!"
                                : "🎉 100 TMT we ýokary bu sargydyňyzdan Mugt Gapjyk-a +2.00 TMT sowgat balans goşular!"))
                        : (isRu
                            ? "💡 Сделайте заказ от 100 TMT и получите +2.00 TMT в кошелек Mugt Gapjyk! (Осталось: ${(100.0 - cart.totalPrice).toStringAsFixed(2)} TMT)"
                            : (langProvider.selectedLang == 'TR'
                                ? "💡 100 TMT üzeri sipariş vererek Mugt Gapjyk'a +2.00 TMT kazanın! (Kalan: ${(100.0 - cart.totalPrice).toStringAsFixed(2)} TMT)"
                                : "💡 100 TMT we ýokary sargyt edip Mugt Gapjyk-a +2.00 TMT gazanyň! (Ýene: ${(100.0 - cart.totalPrice).toStringAsFixed(2)} TMT)")),
                    style: GoogleFonts.nunito(
                      fontSize: 11.5,
                      fontWeight: cart.totalPrice >= 100.0 ? FontWeight.w800 : FontWeight.w600,
                      color: cart.totalPrice >= 100.0 ? const Color(0xFF92400E) : const Color(0xFF475569),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLuckyRewardCheckoutBanner(LuckyReward reward, bool isRu) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFFFD500),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFFFD500).withValues(alpha: 0.25),
              shape: BoxShape.circle,
            ),
            child: Icon(
              reward.type == 'pepsi'
                  ? Icons.local_drink_rounded
                  : (reward.type == 'free_delivery'
                      ? Icons.delivery_dining_rounded
                      : Icons.card_giftcard_rounded),
              color: const Color(0xFF240B56),
              size: 22,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      isRu ? reward.titleRu : reward.titleTm,
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                        color: const Color(0xFF130A2A),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isRu ? "ПРИМЕНЕНО" : "GIRIZILDI",
                        style: GoogleFonts.nunito(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  isRu
                      ? "Вы можете использовать подарок в любом ресторане в течение 30 минут"
                      : "Sowgadyňyzy 30 minut içinde islendik restorandan peýdalanyp bilersiňiz",
                  style: GoogleFonts.nunito(
                    fontSize: 11,
                    color: const Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: const Color(0xFFE5E7EB),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.timer_outlined, color: Color(0xFF0F172A), size: 14),
                const SizedBox(width: 4),
                ValueListenableBuilder<int>(
                  valueListenable: context.read<LuckyRewardProvider>().ticker,
                  builder: (_, _, _) => Text(
                    reward.remainingFormatted,
                    style: GoogleFonts.nunito(
                      color: const Color(0xFF0F172A),
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderSummaryCard(CartProvider cart, LanguageProvider langProvider) {
    final luckyProvider = context.watch<LuckyRewardProvider>();
    final activeReward = luckyProvider.reward;
    final double luckyDiscount = activeReward != null ? activeReward.calculateDiscount(cart.totalPrice) : 0.0;
    final double pepsiCost = (activeReward != null && activeReward.type == 'pepsi') ? 1.0 : 0.0;
    final double offerDiscount = _getRestaurantOfferDiscount(cart.totalPrice);

    double walletDiscount = 0.0;
    if (_useWalletBalance) {
      final authProvider = context.read<app_auth.AuthProvider>();
      final double availableWallet = authProvider.walletBalance;
      final double remainingTotal = cart.totalPrice + pepsiCost - _discountAmount - luckyDiscount - offerDiscount;
      if (availableWallet > 0) {
        walletDiscount = availableWallet >= remainingTotal ? remainingTotal : availableWallet;
      }
    }
    final addressProvider = Provider.of<AddressProvider>(context, listen: false);
    final selectedAddr = addressProvider.addresses.isNotEmpty
        ? addressProvider.addresses.firstWhere((a) => a.isDefault, orElse: () => addressProvider.addresses.first)
        : null;
    final activeZone = (selectedAddr != null)
        ? (_restaurant?.getActiveZone(selectedAddr.latitude, selectedAddr.longitude, userRegion: selectedAddr.city, userDistrict: selectedAddr.district) ??
            (_restaurant?.deliveryZones.isNotEmpty == true ? _restaurant!.deliveryZones.first : null))
        : (_restaurant?.deliveryZones.isNotEmpty == true ? _restaurant!.deliveryZones.first : null);
    final double baseDeliveryFee = (activeZone != null && activeZone.fee > 0)
        ? activeZone.fee
        : (_restaurant?.deliveryFee ?? cart.deliveryFee);
    final bool hasFreeDeliveryOffer = _isFreeDeliveryBySpecialOffer(cart.totalPrice);
    final double deliveryFee = (hasFreeDeliveryOffer || (activeReward != null && activeReward.type == 'free_delivery'))
        ? 0.0
        : baseDeliveryFee;
    final double finalPrice = (cart.totalPrice + pepsiCost + deliveryFee - _discountAmount - walletDiscount - luckyDiscount - offerDiscount).clamp(0.0, double.infinity);
    final isRu = langProvider.selectedLang == 'RU';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(langProvider.translate('order_summary_label')),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              ...cart.items.map((item) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                              decoration: BoxDecoration(
                                color: const Color(0xFF531ABF).withOpacity(0.08),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                "${item.quantity}x",
                                style: GoogleFonts.nunito(
                                  fontSize: 12.5,
                                  color: const Color(0xFF531ABF),
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                item.food.name,
                                style: GoogleFonts.nunito(
                                  fontSize: 14.5,
                                  color: const Color(0xFF1E293B),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        "${(item.food.price * item.quantity).toStringAsFixed(2)} TMT",
                        style: GoogleFonts.nunito(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                    ],
                  ),
                );
              }),
              if (activeReward != null && activeReward.type == 'pepsi') ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFD500),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              isRu ? "АКЦИЯ 1 TMT" : "1 TMT KOLA",
                              style: GoogleFonts.nunito(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                                color: const Color(0xFF1E293B),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            "1x 0.5L Pepsi (Bagt Çarhy)",
                            style: GoogleFonts.nunito(
                              fontSize: 14,
                              color: const Color(0xFF10B981),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        "1.00 TMT",
                        style: GoogleFonts.nunito(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF10B981),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              const Divider(color: Color(0xFFF1F5F9), thickness: 1),
              const SizedBox(height: 8),
              // Ara jemi
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isRu ? "Сумма заказа" : "Sargyt bahasy",
                    style: GoogleFonts.nunito(fontSize: 13.5, color: const Color(0xFF64748B), fontWeight: FontWeight.w600),
                  ),
                  Text(
                    "${cart.totalPrice.toStringAsFixed(2)} TMT",
                    style: GoogleFonts.nunito(fontSize: 14, color: const Color(0xFF1E293B), fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              if (deliveryFee > 0) ...[
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isRu ? "Стоимость доставки" : "Eltip bermek tölegi",
                      style: GoogleFonts.nunito(fontSize: 13.5, color: const Color(0xFF64748B), fontWeight: FontWeight.w600),
                    ),
                    Text(
                      "+${deliveryFee.toStringAsFixed(2)} TMT",
                      style: GoogleFonts.nunito(fontSize: 14, color: const Color(0xFF1E293B), fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ],
              if (offerDiscount > 0) ...[
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isRu ? 'Скидка по акции ресторана' : 'Ýörite aksiýa arzanladyşy',
                      style: GoogleFonts.nunito(fontSize: 13.5, color: const Color(0xFF10B981), fontWeight: FontWeight.w700),
                    ),
                    Text(
                      "-${offerDiscount.toStringAsFixed(2)} TMT",
                      style: GoogleFonts.nunito(fontSize: 14, color: const Color(0xFF10B981), fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ],
              if (_discountAmount > 0) ...[
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "${isRu ? 'Скидка по купону' : 'Kupon arzanladyşy'} (${_appliedCampaign?.code ?? ''})",
                      style: GoogleFonts.nunito(fontSize: 13.5, color: const Color(0xFF10B981), fontWeight: FontWeight.w700),
                    ),
                    Text(
                      "-${_discountAmount.toStringAsFixed(2)} TMT",
                      style: GoogleFonts.nunito(fontSize: 14, color: const Color(0xFF10B981), fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ],
              if (luckyDiscount > 0) ...[
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "${isRu ? 'Скидка колеса удачи' : 'Bagt Çarhy arzanladyşy'} (${isRu ? activeReward!.titleRu : activeReward!.titleTm})",
                      style: GoogleFonts.nunito(fontSize: 13.5, color: const Color(0xFF10B981), fontWeight: FontWeight.w700),
                    ),
                    Text(
                      "-${luckyDiscount.toStringAsFixed(2)} TMT",
                      style: GoogleFonts.nunito(fontSize: 14, color: const Color(0xFF10B981), fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ],
              if (activeReward != null && activeReward.type == 'free_delivery') ...[
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isRu ? "Доставка (Колесо удачи)" : "Eltip bermek (Bagt Çarhy)",
                      style: GoogleFonts.nunito(fontSize: 13.5, color: const Color(0xFF06B6D4), fontWeight: FontWeight.w700),
                    ),
                    Text(
                      isRu ? "БЕСПЛАТНО" : "MUGT (0.00 TMT)",
                      style: GoogleFonts.nunito(fontSize: 13.5, color: const Color(0xFF06B6D4), fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ],
              if (_isFreeDeliveryBySpecialOffer(cart.totalPrice)) ...[
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        isRu
                            ? "Доставка (Акция: ${_restaurant?.name ?? ''})"
                            : "Eltip bermek (Aksiýa: ${_restaurant?.name ?? ''})",
                        style: GoogleFonts.nunito(fontSize: 13.5, color: const Color(0xFF10B981), fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      isRu ? "БЕСПЛАТНО" : "MUGT (0.00 TMT)",
                      style: GoogleFonts.nunito(fontSize: 13.5, color: const Color(0xFF10B981), fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ],
              if (_isGiftSpecialOffer(cart.totalPrice)) ...[
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        "🎁 ${isRu ? 'Подарок' : 'Ýörite sowgat'}: ${_restaurant?.specialOfferText ?? ''}",
                        style: GoogleFonts.nunito(fontSize: 13.5, color: const Color(0xFF10B981), fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      isRu ? "ВКЛЮЧЕНО" : "MUGT",
                      style: GoogleFonts.nunito(fontSize: 13, color: const Color(0xFF10B981), fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ],
              if (_useWalletBalance && walletDiscount > 0) ...[
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isRu ? "Заработанные баллы" : "Gazanan Kupon Balansy",
                      style: GoogleFonts.nunito(fontSize: 13.5, color: const Color(0xFF10B981), fontWeight: FontWeight.w700),
                    ),
                    Text(
                      "-${walletDiscount.toStringAsFixed(2)} TMT",
                      style: GoogleFonts.nunito(fontSize: 14, color: const Color(0xFF10B981), fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              const Divider(color: Color(0xFFF1F5F9), thickness: 1),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isRu ? "Итого к оплате" : "Jemi tölenmeli",
                    style: GoogleFonts.nunito(fontSize: 15.5, color: const Color(0xFF1E293B), fontWeight: FontWeight.w900),
                  ),
                  Text(
                    "${finalPrice.toStringAsFixed(2)} TMT",
                    style: GoogleFonts.nunito(fontSize: 18, color: const Color(0xFF531ABF), fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBottomCheckoutBar(
    BuildContext context,
    CartProvider cart,
    Address? address,
    LanguageProvider lang,
  ) {
    final luckyProvider = context.watch<LuckyRewardProvider>();
    final activeReward = luckyProvider.reward;
    final double luckyDiscount = activeReward != null ? activeReward.calculateDiscount(cart.totalPrice) : 0.0;
    final double pepsiCost = (activeReward != null && activeReward.type == 'pepsi') ? 1.0 : 0.0;
    final double offerDiscount = _getRestaurantOfferDiscount(cart.totalPrice);

    double walletDiscount = 0.0;
    if (_useWalletBalance) {
      final authProvider = context.read<app_auth.AuthProvider>();
      final double availableWallet = authProvider.walletBalance;
      final double remainingTotal = cart.totalPrice + pepsiCost - _discountAmount - luckyDiscount - offerDiscount;
      if (availableWallet > 0) {
        walletDiscount = availableWallet >= remainingTotal ? remainingTotal : availableWallet;
      }
    }

    final (activeZone, minOrderAmount) = _resolveZoneAndMinOrder(cart, address);
    final double baseDeliveryFee = (activeZone != null && activeZone.fee > 0)
        ? activeZone.fee
        : (_restaurant?.deliveryFee ?? cart.deliveryFee);
    final bool hasFreeDeliveryOffer = _isFreeDeliveryBySpecialOffer(cart.totalPrice);
    final double deliveryFee = (hasFreeDeliveryOffer || (activeReward != null && activeReward.type == 'free_delivery'))
        ? 0.0
        : baseDeliveryFee;
    final double finalPrice = (cart.totalPrice + pepsiCost + deliveryFee - _discountAmount - walletDiscount - luckyDiscount - offerDiscount).clamp(0.0, double.infinity);
    final double totalSaved = _discountAmount + walletDiscount + luckyDiscount + offerDiscount;
    final bool isBelowMinOrder = minOrderAmount > 0 && finalPrice < minOrderAmount;
    final double minRemaining = (minOrderAmount - finalPrice).clamp(0.0, double.infinity);
    final paymentProvider = context.read<PaymentProvider>();

    if (isBelowMinOrder && _restaurant != null && !_isLoading && !_orderSubmitted && !_isMinOrderDialogOpen) {
      final String autoKey = "${_restaurant!.id}_${minOrderAmount.toStringAsFixed(2)}_${finalPrice.toStringAsFixed(2)}";
      if (_lastAutoShownMinKey != autoKey) {
        _lastAutoShownMinKey = autoKey;
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!mounted || _isMinOrderDialogOpen) return;
          _isMinOrderDialogOpen = true;
          try {
            await showMinOrderInfoDialog(
              context: context,
              minOrderAmount: minOrderAmount,
              subtotal: finalPrice,
              originalSubtotal: cart.totalPrice,
              remainingAmount: minRemaining,
              totalSaved: totalSaved,
              lang: lang,
              onAddItems: () => Navigator.of(context).pop(),
            );
          } finally {
            _isMinOrderDialogOpen = false;
          }
        });
      }
    } else if (!isBelowMinOrder) {
      _lastAutoShownMinKey = null;
    }

    final mq = MediaQuery.of(context);
    final double systemBottom = [
      mq.padding.bottom,
      mq.viewPadding.bottom,
    ].fold<double>(0.0, (prev, elem) => elem > prev ? elem : prev);
    final double bottomPad = systemBottom > 0 ? (systemBottom + 28.0) : 48.0;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 14, 20, bottomPad),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
        border: const Border(
          top: BorderSide(color: Color(0xFFF1F5F9), width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  lang.translate('total_price'),
                  style: GoogleFonts.nunito(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF130A2A),
                  ),
                ),
                Text(
                  "${finalPrice.toStringAsFixed(2)} TMT",
                  style: GoogleFonts.nunito(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF130A2A),
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
            if (totalSaved > 0) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    lang.selectedLang == 'RU' ? "Ваша скидка:" : "Gazanan peýdaňyz:",
                    style: GoogleFonts.nunito(color: const Color(0xFF059669), fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    "-${totalSaved.toStringAsFixed(2)} TMT",
                    style: GoogleFonts.nunito(color: const Color(0xFF059669), fontSize: 13.5, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ],
            if (isBelowMinOrder) ...[
              const SizedBox(height: 10),
              InkWell(
                onTap: () => showMinOrderInfoDialog(
                  context: context,
                  minOrderAmount: minOrderAmount,
                  subtotal: finalPrice,
                  originalSubtotal: cart.totalPrice,
                  remainingAmount: minRemaining,
                  totalSaved: totalSaved,
                  lang: lang,
                  onAddItems: () => Navigator.of(context).pop(),
                ),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded, color: Color(0xFFD97706), size: 17),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          lang.get('min_order_warning')
                              .replaceAll('{min}', minOrderAmount.toStringAsFixed(0))
                              .replaceAll('{rem}', minRemaining.toStringAsFixed(2)),
                          style: GoogleFonts.nunito(
                            color: const Color(0xFF92400E),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: (_isLoading || _orderSubmitted)
                    ? null
                    : (isBelowMinOrder
                        ? () => showMinOrderInfoDialog(
                              context: context,
                              minOrderAmount: minOrderAmount,
                              subtotal: finalPrice,
                              originalSubtotal: cart.totalPrice,
                              remainingAmount: minRemaining,
                              totalSaved: totalSaved,
                              lang: lang,
                              onAddItems: () => Navigator.of(context).pop(),
                            )
                        : () => _sendOrderToFirebase(context, cart, address, paymentProvider, lang)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isBelowMinOrder ? Colors.grey.shade300 : const Color(0xFFFFD500),
                  disabledBackgroundColor: Colors.grey.shade300,
                  foregroundColor: const Color(0xFF130A2A),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          isBelowMinOrder ? lang.get('below_min_amount') : lang.translate('complete_order').toUpperCase(),
                          maxLines: 1,
                          softWrap: false,
                          style: GoogleFonts.nunito(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF130A2A),
                            letterSpacing: 0.3,
                            height: 1.15,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      color: Color(0xFF130A2A),
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  LatLng _getCheckoutCityCoords(String city) {
    final c = city.toLowerCase();
    if (c.contains('aşgabat') || c.contains('asgabat')) {
      return const LatLng(37.96, 58.32);
    } else if (c.contains('türkmenbaşy') || c.contains('turkmenbasy') || c.contains('awaza')) {
      return const LatLng(40.02, 52.96);
    } else if (c.contains('mary')) {
      return const LatLng(37.60, 61.83);
    } else if (c.contains('türkmenabat') || c.contains('turkmenabat')) {
      return const LatLng(39.07, 63.58);
    } else if (c.contains('daşoguz') || c.contains('dasoguz')) {
      return const LatLng(41.83, 59.96);
    } else if (c.contains('änew') || c.contains('anew')) {
      return const LatLng(37.89, 58.53);
    }
    return const LatLng(39.51, 54.36); // Default: Balkanabat
  }
}

class _FocusableCardContainer extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? overrideBorderColor;

  const _FocusableCardContainer({
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
    this.overrideBorderColor,
  });

  @override
  State<_FocusableCardContainer> createState() => _FocusableCardContainerState();
}

class _FocusableCardContainerState extends State<_FocusableCardContainer> {
  bool _hasFocus = false;

  @override
  Widget build(BuildContext context) {
    final borderColor = widget.overrideBorderColor ??
        (_hasFocus ? const Color(0xFF531ABF) : Colors.transparent);

    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (hasFocus) {
        if (_hasFocus != hasFocus) {
          setState(() => _hasFocus = hasFocus);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: widget.padding,
        child: widget.child,
      ),
    );
  }
}

