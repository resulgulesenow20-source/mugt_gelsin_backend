import 'package:flutter/material.dart';
import '../models/coupon_model.dart';

class CouponProvider with ChangeNotifier {
  List<Coupon> _coupons = [];
  bool _isLoading = false;

  List<Coupon> get coupons => _coupons;
  bool get isLoading => _isLoading;

  Future<void> fetchCoupons([String lang = 'TM']) async {
    _isLoading = true;
    notifyListeners();

    // Mocking a delay and data
    await Future.delayed(const Duration(milliseconds: 400));

    final isRu = lang == 'RU';

    _coupons = [
      Coupon(
        id: '1',
        code: 'MUGT20',
        title: isRu ? 'Приветственная скидка' : 'Hoş geldiňiz arzanladyşy',
        description: isRu ? 'Скидка 20% на ваш первый заказ!' : 'Ilkinji sargydyňyza ýörite 20% arzanladyş!',
        discountAmount: 20,
        expiryDate: DateTime.now().add(const Duration(days: 30)),
        type: 'percentage',
      ),
      Coupon(
        id: '2',
        code: 'MUGT50',
        title: isRu ? 'Mugt 50 TMT' : 'Mugt 50 TMT',
        description: isRu ? 'Скидка 50 TMT на заказы от 150 TMT!' : '150 TMT we ýokary sargytlarda 50 TMT arzanladyş!',
        discountAmount: 50,
        expiryDate: DateTime.now().add(const Duration(days: 15)),
        type: 'fixed',
      ),
    ];

    _isLoading = false;
    notifyListeners();
  }
}
