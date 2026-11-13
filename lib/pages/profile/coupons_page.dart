import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/coupon_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/language_provider.dart';
import '../../models/coupon_model.dart';
import '../../core/constants/app_colors.dart';
import '../cart/checkout_page.dart';

class CouponsPage extends StatefulWidget {
  const CouponsPage({super.key});

  @override
  State<CouponsPage> createState() => _CouponsPageState();
}

class _CouponsPageState extends State<CouponsPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () {
        if (!mounted) return;
        final lang = context.read<LanguageProvider>().selectedLang;
        context.read<CouponProvider>().fetchCoupons(lang);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = context.watch<LanguageProvider>();
    final isRu = langProvider.selectedLang == 'RU';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        title: Text(isRu ? "Мои купоны" : "Kuponlarym", style: const TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: Consumer<CouponProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }

          if (provider.coupons.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                   Icon(Icons.confirmation_num_outlined, size: 80, color: Colors.grey.shade300),
                   const SizedBox(height: 16),
                   Text(isRu ? "У вас пока нет активных купонов." : "Heniz aktiw kuponyňyz ýok.", style: const TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 150),
            itemCount: provider.coupons.length,
            itemBuilder: (context, index) {
              final coupon = provider.coupons[index];
              return _buildCouponCard(coupon, isRu);
            },
          );
        },
      ),
    );
  }

  Widget _buildCouponCard(Coupon coupon, bool isRu) {
    final bool isExpired = coupon.isExpired;
    final bool isUsed = coupon.isUsed;
    final bool isDisabled = isExpired || isUsed;
    final cart = context.watch<CartProvider>();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: IntrinsicHeight(
          child: Row(
            children: [
              // Left logical part (Badge/Icon)
              Container(
                width: 80,
                decoration: BoxDecoration(
                  color: isDisabled ? Colors.grey.shade400 : AppColors.primary,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      coupon.type == 'percentage' 
                        ? "%${coupon.discountAmount.toInt()}" 
                        : "${coupon.discountAmount.toInt()} TMT",
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    Text(
                      isRu ? "СКИДКА" : "ARZANLADYŞ",
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              
              // Right logical part (Content)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              coupon.title,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: isDisabled ? Colors.grey : AppColors.textPrimary,
                                decoration: isUsed ? TextDecoration.underline : null,
                              ),
                            ),
                          ),
                          if (isDisabled)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: isUsed ? AppColors.primary.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                isUsed 
                                    ? (isRu ? "ИСПОЛЬЗОВАНО" : "ULANYLDY") 
                                    : (isRu ? "ИСТЕК СРОК" : "MÖHLETI GUTARDY"),
                                style: TextStyle(
                                  color: isUsed ? AppColors.primary : Colors.red,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        coupon.description,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          InkWell(
                            onTap: () {
                              Clipboard.setData(ClipboardData(text: coupon.code));
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(isRu ? "Код ${coupon.code} скопирован!" : "${coupon.code} kody göçürildi!"),
                                  backgroundColor: const Color(0xFF2B0F6B),
                                  duration: const Duration(seconds: 2),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        isRu ? "Скопировать код" : "Kody göçür",
                                        style: const TextStyle(fontSize: 10, color: Colors.grey),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(Icons.copy_rounded, size: 11, color: Colors.grey),
                                    ],
                                  ),
                                  Text(
                                    coupon.code,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: isDisabled ? Colors.grey : AppColors.textPrimary,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (!isDisabled && cart.items.isNotEmpty)
                            ElevatedButton(
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: coupon.code));
                                Navigator.of(context, rootNavigator: true).push(
                                  MaterialPageRoute(builder: (context) => const CheckoutPage()),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2B0F6B),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              child: Text(
                                isRu ? "Применить" : "Ulan",
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            )
                          else
                            Text(
                              "${isRu ? 'До' : 'Möhleti'}: ${DateFormat('dd.MM.yyyy').format(coupon.expiryDate)}",
                              style: TextStyle(
                                fontSize: 11,
                                color: isExpired ? Colors.red : Colors.grey,
                              ),
                            ),
                        ],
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
