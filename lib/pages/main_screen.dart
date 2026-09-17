import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/pages/home/home_page.dart';
import 'package:mugut_gelsin/pages/cart/cart_page.dart';
import 'package:mugut_gelsin/pages/profile/profile_page.dart';
import 'package:mugut_gelsin/pages/profile/orders_page.dart';
import 'package:mugut_gelsin/pages/dashboard/dashboard_page.dart'; // Added DashboardPage
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/cart_provider.dart';
import 'package:mugut_gelsin/pages/orders/order_tracking_page.dart';
import 'package:mugut_gelsin/pages/home/widgets/guest_welcome_overlay.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart';
import 'package:provider/provider.dart';
import 'package:add_to_cart_animation/add_to_cart_animation.dart';
import '../services/alert_service.dart';
import '../services/api_service.dart';
import '../models/flash_discount_model.dart';
import '../models/restaurant_model.dart';
import 'home/widgets/flash_discount_banner.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final GlobalKey<NavigatorState> _dashboardNavKey = GlobalKey<NavigatorState>();
  final GlobalKey<NavigatorState> _ordersNavKey = GlobalKey<NavigatorState>();
  final GlobalKey<NavigatorState> _homeNavKey = GlobalKey<NavigatorState>();
  final GlobalKey<NavigatorState> _cartNavKey = GlobalKey<NavigatorState>();
  final GlobalKey<NavigatorState> _profileNavKey = GlobalKey<NavigatorState>();

  // AddToCartAnimation Keys
  GlobalKey<CartIconKey> cartKey = GlobalKey<CartIconKey>();
  late Function(GlobalKey) runAddToCartAnimation;

  static bool _hasShownWelcomeDialog = false;
  Timer? _welcomeTimer;
  String _notificationPermission = AlertService.getNotificationPermission();
  bool _showNotificationModal = true;
  FlashDiscountCampaign? _flashCampaign;
  List<Restaurant> _allRestaurants = [];
  bool _isHomeRoot = true;

  @override
  void initState() {
    super.initState();

    // Flaş İndirim Kampanyasını ve Restoranları yükle
    ApiService().fetchFlashDiscount().then((camp) {
      if (mounted) setState(() => _flashCampaign = camp);
    });
    ApiService().fetchRestaurants().then((res) {
      if (mounted) setState(() => _allRestaurants = res);
    });

    // Arka plan bildirim & kilit ekranı ses motorunu canlı tut
    AlertService.enableBackgroundKeepAlive();
    AlertService.unlockAudio();
    AlertService.requestWakeLock();

    // 5 saniye sonra misafir kullanıcı için giriş kaydı modalı
    if (!_hasShownWelcomeDialog) {
      _welcomeTimer = Timer(const Duration(seconds: 5), () {
        if (!mounted) return;
        final auth = context.read<AuthProvider>();
        if (!auth.isLoggedIn && !_hasShownWelcomeDialog) {
          _hasShownWelcomeDialog = true;
          GuestWelcomeOverlay.show(context);
        }
      });
    }

    // ✅ Navigasyon sinyallerini dinle
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final navProvider = context.read<NavigationProvider>();
      // Navigasyon bildirimlerini dinle
      navProvider.addListener(() {
        if (!mounted) return;
        final orderId = navProvider.orderToTrack;
        if (orderId != null) {
          // Takip sinyalini hemen temizleyelim (tekrar tetiklenmesin)
          navProvider.clearOrderTrackingSignal();
          
          // Siparişler sekmesinin (sekme 1) navigator'ına sayfayı bas
          _ordersNavKey.currentState?.push(
            MaterialPageRoute(
              builder: (context) => OrderTrackingPage(orderId: orderId),
            ),
          );
        }
      });
    });
  }

  @override
  void dispose() {
    _welcomeTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final navProvider = context.watch<NavigationProvider>();
    final langProvider = context.watch<LanguageProvider>();
    final selectedIndex = navProvider.selectedIndex;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        
        final currentKey = _getSelectedNavigatorKey(selectedIndex);
        if (currentKey.currentState?.canPop() ?? false) {
          currentKey.currentState?.pop();
        } else if (selectedIndex != 2) {
          navProvider.setIndex(2);
        }
      },
      child: AddToCartAnimation(
        cartKey: cartKey,
        height: 30,
        width: 30,
        opacity: 0.85,
        dragAnimation: const DragToCartAnimationOptions(
          rotation: true,
        ),
        jumpAnimation: const JumpAnimationOptions(),
        createAddToCartAnimation: (runAddToCartAnimation) {
          this.runAddToCartAnimation = runAddToCartAnimation;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            context.read<NavigationProvider>().setAddToCartAnimationFunction(runAddToCartAnimation);
          });
        },
        child: Scaffold(
        backgroundColor: AppColors.background,
        extendBody: true, // Allow body to scroll behind floating nav bar
        body: Stack(
          children: [
            IndexedStack(
              index: selectedIndex,
              children: [
                _buildTabNavigator(_dashboardNavKey, const DashboardPage()),
                _buildTabNavigator(_ordersNavKey, const OrdersPage()),
                _buildTabNavigator(_homeNavKey, const HomePage()),
                _buildTabNavigator(_cartNavKey, const CartPage()),
                _buildTabNavigator(_profileNavKey, const ProfilePage()),
              ],
            ),
            if (_notificationPermission != 'granted' && _showNotificationModal)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withOpacity(0.78),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  alignment: Alignment.center,
                  child: Material(
                    elevation: 20,
                    borderRadius: BorderRadius.circular(28),
                    color: const Color(0xFF2B0F6B),
                    child: Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(maxWidth: 380),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: const Color(0xFFFFD500), width: 2.5),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFFD500).withOpacity(0.4),
                            blurRadius: 35,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Kapatma Butonu (Sağ Üst)
                          Align(
                            alignment: Alignment.topRight,
                            child: InkWell(
                              onTap: () {
                                setState(() {
                                  _showNotificationModal = false;
                                });
                              },
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.close, color: Colors.white, size: 20),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          // Büyük Parlayan Zil İkonu
                          Container(
                            width: 84,
                            height: 84,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFFFFD500).withOpacity(0.15),
                              border: Border.all(color: const Color(0xFFFFD500), width: 2.5),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFFFD500).withOpacity(0.45),
                                  blurRadius: 25,
                                ),
                              ],
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.notifications_active_rounded,
                                color: Color(0xFFFFD500),
                                size: 46,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            "Gelsin Bildirimleri",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFFFFD500),
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            "Kampanya indirimleri, hediye bakiye ve sipariş bildirimlerini ekran kapalıyken bile sesli alabilmek için lütfen bildirimlere izin verin!",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFFEDE8F5),
                              fontSize: 14,
                              height: 1.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 26),
                          // Kocaman İzin Ver Butonu
                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFFD500),
                                foregroundColor: const Color(0xFF2B0F6B),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                elevation: 6,
                                shadowColor: const Color(0xFFFFD500).withOpacity(0.6),
                              ),
                              onPressed: () async {
                                final res = await AlertService.requestNotificationPermission();
                                AlertService.enableBackgroundKeepAlive();
                                AlertService.unlockAudio();
                                AlertService.playChime();
                                AlertService.showNotification(
                                  title: "🎉 Gelsin",
                                  body: "Bildirimleriniz ve sesli uyarılarınız aktif edildi!",
                                  notifId: "test_welcome_flutter",
                                );
                                setState(() {
                                  _notificationPermission = res;
                                  _showNotificationModal = false;
                                });
                              },
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.notifications_active_rounded, size: 24),
                                  SizedBox(width: 8),
                                  Text(
                                    "BİLDİRİMLERE İZİN VER",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          InkWell(
                            onTap: () {
                              setState(() {
                                _showNotificationModal = false;
                              });
                            },
                            child: const Padding(
                              padding: EdgeInsets.all(6),
                              child: Text(
                                "Daha Sonra",
                                style: TextStyle(
                                  color: Color(0xFFABA0CA),
                                  fontSize: 13,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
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
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selectedIndex == 2 && _isHomeRoot && _flashCampaign != null && _flashCampaign!.isActive)
              FlashDiscountBanner(
                campaign: _flashCampaign!,
                allRestaurants: _allRestaurants,
              ),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                bottom: true,
                minimum: const EdgeInsets.only(bottom: 14),
                child: SizedBox(
                  height: 64,
                  child: Row(
                    children: [
                      _buildNavItem(0, Icons.dashboard, Icons.dashboard_outlined, langProvider.translate('nav_deals'), selectedIndex, navProvider),
                      _buildNavItem(1, Icons.receipt_long, Icons.receipt_long, langProvider.translate('nav_orders'), selectedIndex, navProvider),
                      _buildCenterNavItem(2, selectedIndex, navProvider, langProvider),
                      _buildNavItem(3, Icons.shopping_cart, Icons.shopping_cart_outlined, langProvider.translate('nav_cart'), selectedIndex, navProvider),
                      _buildNavItem(4, Icons.person, Icons.person_outline, langProvider.translate('nav_profile'), selectedIndex, navProvider),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ));
  }

  Widget _buildNavItem(int index, IconData activeIcon, IconData inactiveIcon, String label, int selectedIndex, NavigationProvider navProvider) {
    bool isSelected = selectedIndex == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (index == 2 && selectedIndex == 2) {
            _homeNavKey.currentState?.popUntil((route) => route.isFirst);
            navProvider.triggerHomeReset();
          } else {
            navProvider.setIndex(index);
          }
        },
        child: Container(
          color: Colors.transparent,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Handle Cart Icon separately for animation
            if (index == 3)
              Consumer<CartProvider>(
                builder: (context, cart, child) {
                  final int itemCount = cart.items.fold(0, (sum, item) => sum + item.quantity);
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      AddToCartIcon(
                        key: cartKey,
                        icon: Icon(
                          isSelected ? activeIcon : inactiveIcon,
                          color: isSelected ? const Color(0xFF5D3EBC) : Colors.black87,
                          size: 26,
                        ),
                        badgeOptions: const BadgeOptions(active: false),
                      ),
                      if (itemCount > 0)
                        Positioned(
                          right: -4,
                          top: -4,
                          child: Container(
                            padding: const EdgeInsets.all(5),
                            decoration: const BoxDecoration(
                              color: AppColors.accent,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              itemCount.toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              )
            else if (index == 4)
              CircleAvatar(
                radius: 18,
                backgroundColor: isSelected ? const Color(0xFF5D3EBC).withOpacity(0.12) : Colors.transparent,
                child: Icon(
                  isSelected ? activeIcon : inactiveIcon,
                  color: isSelected ? const Color(0xFF5D3EBC) : Colors.black87,
                  size: 24,
                ),
              )
            else
              Icon(
                isSelected ? activeIcon : inactiveIcon,
                color: isSelected ? const Color(0xFF5D3EBC) : Colors.black87,
                size: 26,
              ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                color: isSelected ? const Color(0xFF5D3EBC) : Colors.black54,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

  GlobalKey<NavigatorState> _getSelectedNavigatorKey(int index) {
    switch (index) {
      case 0: return _dashboardNavKey;
      case 1: return _ordersNavKey;
      case 2: return _homeNavKey;
      case 3: return _cartNavKey;
      case 4: return _profileNavKey;
      default: return _homeNavKey;
    }
  }

  Widget _buildCenterNavItem(int index, int selectedIndex, NavigationProvider navProvider, LanguageProvider langProvider) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (selectedIndex == 2) {
            _homeNavKey.currentState?.popUntil((route) => route.isFirst);
            navProvider.triggerHomeReset();
          } else {
            navProvider.setIndex(2);
          }
        },
        child: Container(
          color: Colors.transparent,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD700),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFFD700).withOpacity(0.4),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(Icons.delivery_dining, color: Colors.black, size: 28),
              ),
              const SizedBox(height: 3),
              Text(
                langProvider.translate('nav_order_now'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFB8860B),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabNavigator(GlobalKey<NavigatorState> key, Widget page) {
    return Container(
      color: AppColors.background,
      child: Navigator(
        key: key,
        observers: [
          if (key == _homeNavKey) _HomeNavigatorObserver(
            onRouteChanged: (isRoot) {
              if (_isHomeRoot != isRoot) {
                setState(() {
                  _isHomeRoot = isRoot;
                });
              }
            },
          ),
        ],
        onGenerateRoute: (settings) => MaterialPageRoute(
          builder: (context) => page,
        ),
      ),
    );
  }
}

class _HomeNavigatorObserver extends NavigatorObserver {
  final Function(bool isRoot) onRouteChanged;
  int _routeCount = 0;

  _HomeNavigatorObserver({required this.onRouteChanged});

  @override
  void didPush(Route route, Route? previousRoute) {
    super.didPush(route, previousRoute);
    _routeCount++;
    onRouteChanged(_routeCount <= 1);
  }

  @override
  void didPop(Route route, Route? previousRoute) {
    super.didPop(route, previousRoute);
    if (_routeCount > 0) _routeCount--;
    onRouteChanged(_routeCount <= 1);
  }

  @override
  void didRemove(Route route, Route? previousRoute) {
    super.didRemove(route, previousRoute);
    if (_routeCount > 0) _routeCount--;
    onRouteChanged(_routeCount <= 1);
  }

  @override
  void didReplace({Route? newRoute, Route? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    onRouteChanged(_routeCount <= 1);
  }
}

