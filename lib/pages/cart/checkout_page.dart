import 'package:flutter/material.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mugut_gelsin/providers/cart_provider.dart';
import 'package:mugut_gelsin/providers/address_provider.dart';
import 'package:mugut_gelsin/providers/payment_provider.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart' as app_auth;
import 'package:mugut_gelsin/models/address_model.dart';
import 'package:mugut_gelsin/pages/orders/order_tracking_page.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:mugut_gelsin/services/api_service.dart';
import 'package:mugut_gelsin/pages/profile/my_addresses_page.dart';
import 'package:mugut_gelsin/models/campaign_model.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  bool _isLoading = false;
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
    // Sayfa açıldığında adresleri yükle
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AddressProvider>().fetchAddresses();
      context.read<PaymentProvider>().fetchCards();
      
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

  Future<void> _applyCoupon(CartProvider cart, LanguageProvider lang) async {
    final code = _couponController.text.trim().toUpperCase();
    if (code.isEmpty) return;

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
              backgroundColor: Colors.green,
            ),
          );
        }
        return;
      }

      final apiService = ApiService();
      final campaigns = await apiService.fetchCampaigns();
      
      final campaign = campaigns.firstWhere(
        (c) => c.code?.toUpperCase() == code && (c.shopId == cart.restaurantId),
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
            backgroundColor: Colors.green,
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

  Future<void> _sendOrderToFirebase(
    BuildContext context,
    CartProvider cart,
    Address? address,
    PaymentProvider paymentProvider,
    LanguageProvider lang,
  ) async {
    if (_isLoading) return;

    if (address == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(lang.get('select_address_error'))),
      );
      return;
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

    try {
      final authProvider = context.read<app_auth.AuthProvider>();
      final customerName = _nameController.text.trim();
      final customerPhone = _phoneController.text.trim();
      final orderNote = _noteController.text.trim();
      final customerUid = authProvider.user?.uid;
      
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

      double walletDiscount = 0.0;
      if (_useWalletBalance) {
        final double availableWallet = authProvider.walletBalance;
        final double remainingTotal = cart.totalPrice - _discountAmount;
        if (availableWallet > 0) {
          walletDiscount = availableWallet >= remainingTotal ? remainingTotal : availableWallet;
        }
      }

      final orderRef = FirebaseFirestore.instance.collection('Emirler').doc();
      final firestoreId = orderRef.id;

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
        'summary': cart.items
            .map((item) => "${item.quantity}x ${item.food.name}${item.note != null ? " (${item.note})" : ""}")
            .join(", "),
        'note': orderNote,
        'total': (cart.totalPrice - _discountAmount - walletDiscount).toStringAsFixed(2),
        'totalPrice': cart.totalPrice - _discountAmount - walletDiscount,
        'originalPrice': cart.totalPrice,
        'discountAmount': _discountAmount,
        'walletDiscountAmount': walletDiscount,
        'couponCode': _appliedCampaign?.code,
        'status': 'onay bekliyor',
        'payment': _paymentMethod == 'online_kart' ? 'Onlaýn Töleg' : (_paymentMethod == 'kapida_nakit' ? 'Gapda Nagt' : 'Gapda Kredi Karty'),
        'paymentMethod': _paymentMethod,
        'platform': 'MUGUT GELSİN', 
        'items': cart.items.map((item) => {
          'name': item.food.name,
          'quantity': item.quantity,
          'price': item.food.price,
          'note': item.note,
          'imageUrl': item.food.imageUrl,
        }).toList(),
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
        'deliveryTime': '30-45 dk',
        'latitude': address.latitude,
        'longitude': address.longitude,
        'time': DateTime.now().toLocal().toString().substring(11, 16),
        'timestamp': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      };

      await orderRef.set(orderData);
      
      final double orderFinalPrice = cart.totalPrice - _discountAmount;
      final double earnedReward = orderFinalPrice >= 60.0 ? 2.0 : 0.0;

      if (customerUid != null) {
        final userRef = FirebaseFirestore.instance.collection('users').doc(customerUid);
        final double netChange = earnedReward - walletDiscount;
        if (netChange != 0.0) {
          await userRef.set({
            'walletBalance': FieldValue.increment(netChange),
          }, SetOptions(merge: true));
        }
      }

      cart.clearCart();
      if (mounted) {
        final navProvider = context.read<NavigationProvider>();
        final rootContext = Navigator.of(context, rootNavigator: true).context;
        
        Navigator.pop(context);
        navProvider.switchToOrdersWithTracking(firestoreId);

        Future.delayed(const Duration(milliseconds: 400), () {
          showDialog(
            context: rootContext,
            barrierDismissible: false,
            builder: (BuildContext dialogContext) {
              return AlertDialog(
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                title: Row(
                  children: [
                    Icon(earnedReward > 0 ? Icons.stars : Icons.check_circle, 
                         color: earnedReward > 0 ? Colors.amber : const Color(0xFF6BCC5E), size: 28),
                    const SizedBox(width: 8),
                    Text(earnedReward > 0 ? lang.translate('order_congrats_title') : lang.translate('order_success_title'), 
                         style: const TextStyle(color: Color(0xFF130A2A), fontWeight: FontWeight.bold)),
                  ],
                ),
                content: Text(
                  earnedReward > 0 
                    ? lang.translate('order_congrats_desc')
                    : lang.translate('order_success_desc'),
                  style: const TextStyle(fontSize: 15, color: Color(0xFF130A2A)),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: Text(lang.translate('ok'), style: const TextStyle(color: Color(0xFF2B0F6B), fontWeight: FontWeight.bold)),
                  ),
                ],
              );
            },
          );
        });
      }

    } catch (e) {
      debugPrint("Sipariş gönderme hatası: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = context.watch<CartProvider>();
    final addressProvider = context.watch<AddressProvider>();
    final langProvider = context.watch<LanguageProvider>();

    final selectedAddress = addressProvider.addresses.isNotEmpty
        ? addressProvider.addresses.firstWhere(
            (a) => a.isDefault,
            orElse: () => addressProvider.addresses.first,
          )
        : null;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FC),
      appBar: AppBar(
        title: Text(
          langProvider.translate('complete_order'),
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 20,
            letterSpacing: -0.5,
            color: Color(0xFF130A2A),
          ),
        ),
        backgroundColor: const Color(0xFFF8F7FC),
        foregroundColor: const Color(0xFF130A2A),
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF130A2A), size: 26),
          onPressed: () => Navigator.pop(context),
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
                      _buildWalletCard(context.read<app_auth.AuthProvider>(), langProvider),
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
              color: Colors.black.withValues(alpha: 0.3),
              child: const Center(
                child: CircularProgressIndicator(color: Color(0xFFFFD500)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDeliveryAddressCard(dynamic selectedAddress, LanguageProvider lang) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            lang.translate('delivery_address'),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: Color(0xFF130A2A),
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 130,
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
                            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.mugut.gelsin',
                          ),
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: LatLng(selectedAddress.latitude!, selectedAddress.longitude!),
                                width: 44,
                                height: 44,
                                child: Container(
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF130A2A),
                                    shape: BoxShape.circle,
                                    boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 6)],
                                  ),
                                  child: const Icon(Icons.location_on, color: Colors.white, size: 26),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      color: const Color(0xFFF3F2F8),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: const BoxDecoration(
                                color: Color(0xFF130A2A),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.location_on, color: Colors.white, size: 28),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const MyAddressesPage()),
              );
            },
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      color: Color(0xFF130A2A),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.location_on, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          selectedAddress != null ? selectedAddress.title : (lang.selectedLang == 'RU' ? "Другое" : "Başga"),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF130A2A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          selectedAddress != null ? selectedAddress.fullAddress : "233 kwartal, Balkanabat",
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: Color(0xFF130A2A), size: 26),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodsSection(BuildContext context, LanguageProvider langProvider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              langProvider.translate('payment_methods'),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: Color(0xFF130A2A),
              ),
            ),
            Row(
              children: [
                Icon(Icons.lock_outline, size: 15, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Text(
                  langProvider.translate('safe_payment'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 15,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Column(
            children: [
              _buildPaymentOptionRow(
                value: 'kapida_nakit',
                title: langProvider.translate('payment_cash_door'),
                isSelected: _paymentMethod == 'kapida_nakit',
              ),
              const Divider(color: Color(0xFFF0EFF5), height: 1, thickness: 1),
              _buildPaymentOptionRow(
                value: 'kapida_kart',
                title: langProvider.translate('payment_card_door'),
                isSelected: _paymentMethod == 'kapida_kart',
              ),
              const Divider(color: Color(0xFFF0EFF5), height: 1, thickness: 1),
              _buildPaymentOptionRow(
                value: 'online_kart',
                title: langProvider.translate('payment_card_online'),
                isSelected: _paymentMethod == 'online_kart',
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
    required bool isSelected,
  }) {
    return InkWell(
      onTap: () {
        setState(() {
          _paymentMethod = value;
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: isSelected
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFFD500), width: 1.5),
              )
            : null,
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? const Color(0xFFFFD500) : Colors.grey.shade400,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFFFFD500),
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF130A2A),
                ),
              ),
            ),
            if (isSelected)
              const Icon(Icons.check, color: Color(0xFFFFD500), size: 22)
            else
              const Icon(Icons.chevron_right, color: Color(0xFF130A2A), size: 22),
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
        style: const TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w800,
          color: Color(0xFF130A2A),
        ),
      ),
    );
  }

  Widget _buildCustomerNameCard(LanguageProvider langProvider) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF2B0F6B).withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person_rounded, color: Color(0xFF2B0F6B), size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _nameController,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF130A2A)),
              decoration: InputDecoration(
                hintText: langProvider.translate('customer_name_label'),
                hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhoneCard(LanguageProvider langProvider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(langProvider.translate('phone')),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF2B0F6B).withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.phone_rounded, color: Color(0xFF2B0F6B), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF130A2A)),
                  decoration: InputDecoration(
                    hintText: "+993 ...",
                    hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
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
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF2B0F6B).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.note_add_rounded, color: Color(0xFF2B0F6B), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _noteController,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF130A2A)),
                  decoration: InputDecoration(
                    hintText: "...",
                    hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCouponCard(CartProvider cart, LanguageProvider lang) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _couponController,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF130A2A)),
              decoration: InputDecoration(
                hintText: lang.translate('coupon_input_hint'),
                hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13.5),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
              textCapitalization: TextCapitalization.characters,
            ),
          ),
          if (_isCheckingCoupon)
            const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2B0F6B)))
          else
            InkWell(
              onTap: () => _applyCoupon(cart, lang),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Text(
                  _appliedCampaign != null ? lang.translate('remove_coupon_btn') : lang.translate('apply_coupon_btn'),
                  style: const TextStyle(
                    color: Color(0xFFFFB800),
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildWalletCard(app_auth.AuthProvider auth, LanguageProvider langProvider) {
    final double balance = auth.walletBalance;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F3FB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2B0F6B).withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF2B0F6B).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF2B0F6B), size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  langProvider.translate('use_wallet_balance'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: Color(0xFF130A2A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  langProvider.translate('available_balance_label').replaceAll('{bal}', balance.toStringAsFixed(2)),
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _useWalletBalance,
            activeColor: Colors.white,
            activeTrackColor: const Color(0xFFFFD500),
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: Colors.grey.shade300,
            onChanged: (val) {
              setState(() {
                _useWalletBalance = val;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildOrderSummaryCard(CartProvider cart, LanguageProvider langProvider) {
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
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            children: [
              ...cart.items.map((item) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          "${item.quantity}x ${item.food.name}",
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFF130A2A),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        "${(item.food.price * item.quantity).toStringAsFixed(2)} TMT",
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF130A2A),
                        ),
                      ),
                    ],
                  ),
                );
              }),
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
    double walletDiscount = 0.0;
    if (_useWalletBalance) {
      final authProvider = context.read<app_auth.AuthProvider>();
      final double availableWallet = authProvider.walletBalance;
      final double remainingTotal = cart.totalPrice - _discountAmount;
      if (availableWallet > 0) {
        walletDiscount = availableWallet >= remainingTotal ? remainingTotal : availableWallet;
      }
    }

    final double minOrderAmount = cart.minOrderAmount;
    final double finalPrice = cart.totalPrice - _discountAmount - walletDiscount;
    final bool isBelowMinOrder = finalPrice < minOrderAmount;
    final paymentProvider = context.read<PaymentProvider>();

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  lang.translate('total_price'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF130A2A),
                  ),
                ),
                Text(
                  "${finalPrice.toStringAsFixed(2)} TMT",
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF130A2A),
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
            if (_discountAmount > 0) ...[
              const SizedBox(height: 4),
              Text(
                lang.translate('discount_label').replaceAll('{amount}', _discountAmount.toStringAsFixed(2)),
                style: const TextStyle(color: Colors.green, fontSize: 13, fontWeight: FontWeight.bold),
                textAlign: TextAlign.right,
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: (_isLoading || isBelowMinOrder)
                    ? null
                    : () => _sendOrderToFirebase(context, cart, address, paymentProvider, lang),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFD500),
                  disabledBackgroundColor: Colors.grey.shade300,
                  foregroundColor: const Color(0xFF130A2A),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      isBelowMinOrder ? lang.get('below_min_amount') : lang.translate('complete_order').toUpperCase(),
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF130A2A),
                        letterSpacing: 0.5,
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
}
