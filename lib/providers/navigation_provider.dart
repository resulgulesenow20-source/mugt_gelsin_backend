import 'package:flutter/material.dart';

enum HomeMode { normal, allProducts }

class NavigationProvider with ChangeNotifier {
  int _selectedIndex = 0; // Default to DashboardPage (Gelsin Hyzmatlar: Taksi, Market, Su)
  HomeMode _homeMode = HomeMode.normal;
  int _resetHomeCounter = 0;
  String? _orderToTrack; // Takip edilecek aktif sipariş ID'si

  bool _isInsideRestaurant = false;
  bool _isFlashDiscountExpired = false;
  DateTime? _flashSessionEndTime;

  int get selectedIndex => _selectedIndex;
  HomeMode get homeMode => _homeMode;
  int get resetHomeCounter => _resetHomeCounter;
  String? get orderToTrack => _orderToTrack;
  bool get isInsideRestaurant => _isInsideRestaurant;
  bool get isFlashDiscountExpired => _isFlashDiscountExpired;

  void setIsInsideRestaurant(bool val) {
    if (_isInsideRestaurant != val) {
      _isInsideRestaurant = val;
      notifyListeners();
    }
  }

  void expireFlashDiscount() {
    if (!_isFlashDiscountExpired) {
      _isFlashDiscountExpired = true;
      notifyListeners();
    }
  }

  int getFlashRemainingSeconds(int durationMinutes) {
    if (_isFlashDiscountExpired) return 0;
    _flashSessionEndTime ??= DateTime.now().add(Duration(minutes: durationMinutes));
    final remaining = _flashSessionEndTime!.difference(DateTime.now()).inSeconds;
    if (remaining <= 0) {
      _isFlashDiscountExpired = true;
      return 0;
    }
    return remaining;
  }

  // Animation trigger
  Function(GlobalKey)? runAddToCartAnimation;

  // Home search state coordination (for Back button & tab switches)
  bool Function()? isHomeSearchActive;
  VoidCallback? onClearHomeSearch;

  void setAddToCartAnimationFunction(Function(GlobalKey) runAnimation) {
    runAddToCartAnimation = runAnimation;
  }

  void setIndex(int index) {
    _selectedIndex = index;
    notifyListeners();
  }

  void setHomeMode(HomeMode mode) {
    _homeMode = mode;
    notifyListeners();
  }

  // ✅ Ana sayfayı sıfırla (Arama ve modları temizle)
  void triggerHomeReset() {
    _selectedIndex = 2;
    _homeMode = HomeMode.normal;
    _resetHomeCounter++;
    notifyListeners();
  }

  int _allProductsCounter = 0;
  int get allProductsCounter => _allProductsCounter;

  int _resetCartCounter = 0;
  int get resetCartCounter => _resetCartCounter;

  // Özel geçiş fonksiyonu: Sepet sekmesine geç ve sepet kök sayfasını göster
  void switchToCart() {
    _selectedIndex = 3;
    _resetCartCounter++;
    notifyListeners();
  }

  // Özel geçiş fonksiyonu: Ana sayfaya dön ve tüm ürünleri göster
  void switchToHomeWithAllProducts() {
    _selectedIndex = 2;
    _homeMode = HomeMode.allProducts;
    _allProductsCounter++;
    notifyListeners();
  }

  // Normal ana sayfaya dön
  void switchToHomeNormal() {
    _selectedIndex = 2;
    _homeMode = HomeMode.normal;
    notifyListeners();
  }

  // âœ… SipariÅŸ takibine geÃ§ (Sekme 2 iÃ§inde aÃ§Ä±lacak)
  void switchToOrdersWithTracking(String orderId) {
    _selectedIndex = 1; // "SipariÅŸlerim" sekmesi
    _orderToTrack = orderId;
    notifyListeners();
  }

  // âœ… Takip sinyalini temizle
  void clearOrderTrackingSignal() {
    _orderToTrack = null;
  }
}
