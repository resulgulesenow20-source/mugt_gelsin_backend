import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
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
import 'package:mugut_gelsin/pages/restaurant/all_restaurants_page.dart';
import 'package:mugut_gelsin/pages/home/widgets/guest_welcome_overlay.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart';
import 'package:mugut_gelsin/providers/lucky_reward_provider.dart';
import 'package:provider/provider.dart';
import 'package:add_to_cart_animation/add_to_cart_animation.dart';
import '../services/alert_service.dart';
import '../services/api_service.dart';
import '../models/flash_discount_model.dart';
import '../models/restaurant_model.dart';
import 'home/widgets/draggable_flash_bubble.dart';
import '../services/analytics_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/notification_service.dart';
import '../services/app_update_service.dart';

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
  bool _showNotificationModal = false;
  FlashDiscountCampaign? _flashCampaign;
  List<Restaurant> _allRestaurants = [];
  StreamSubscription<List<Restaurant>>? _restaurantsSub;
  bool _isFlashDiscountEnabled = false; // ⚡ Resul'ün isteğiyle şimdilik gizlendi, istendiğinde true yapılacak
  bool _isHomeRoot = true;
  bool _isLuckyRewardExpanded = false;
  late final _HomeNavigatorObserver _homeObserver = _HomeNavigatorObserver(
    onRouteChanged: (isRoot) {
      if (_isHomeRoot != isRoot && mounted) {
        setState(() {
          _isHomeRoot = isRoot;
        });
      }
    },
  );

  void _checkNotificationPrompt() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bool shouldShowAfterAuth = prefs.getBool('show_notification_prompt_after_auth') ?? false;
      final bool alreadyPrompted = prefs.getBool('notification_permission_prompted_v1') ?? false;

      if (shouldShowAfterAuth && !alreadyPrompted) {
        await prefs.remove('show_notification_prompt_after_auth');
        await prefs.setBool('notification_permission_prompted_v1', true);
        if (mounted) {
          setState(() {
            _showNotificationModal = true;
          });
        }
      } else {
        if (_showNotificationModal && mounted) {
          setState(() {
            _showNotificationModal = false;
          });
        }
      }
    } catch (e) {
      debugPrint("Notification prompt check error: $e");
    }
  }

  @override
  void initState() {
    super.initState();

    _checkNotificationPrompt();

    // Google Play mağaza güncellemesini arka planda kontrol et ve doğrudan güncelle
    AppUpdateService().checkForUpdates();

    // Kullanıcı canlılık/aktiflik durumunu kaydet
    AnalyticsService.trackAppOpen();
    AnalyticsService.trackScreen("Ana Sayfa", detail: "Ana vitrin & Restoranları geziyor");

    // Flaş İndirim Kampanyasını ve Restoranları yalnızca aktifse yükle (Root IndexedStack rebuild yükünü önler)
    if (_isFlashDiscountEnabled) {
      ApiService().fetchFlashDiscount().then((camp) {
        if (mounted) setState(() => _flashCampaign = camp);
      });
      ApiService().fetchRestaurants().then((res) {
        if (mounted) setState(() => _allRestaurants = res);
      });
      _restaurantsSub = ApiService().getRestaurantsStream().listen((res) {
        if (mounted && res.isNotEmpty) {
          setState(() => _allRestaurants = res);
        }
      }, onError: (_) {});
    }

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
      int lastHomeReset = navProvider.resetHomeCounter;
      int lastCartReset = navProvider.resetCartCounter;
      // Navigasyon bildirimlerini dinle
      navProvider.addListener(() {
        if (!mounted) return;
        if (navProvider.resetHomeCounter > lastHomeReset) {
          lastHomeReset = navProvider.resetHomeCounter;
          _homeNavKey.currentState?.popUntil((route) => route.isFirst);
        }
        if (navProvider.resetCartCounter > lastCartReset) {
          lastCartReset = navProvider.resetCartCounter;
          _cartNavKey.currentState?.popUntil((route) => route.isFirst);
        }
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
    _restaurantsSub?.cancel();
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
        } else if (selectedIndex == 2 && (navProvider.isHomeSearchActive?.call() ?? false)) {
          navProvider.onClearHomeSearch?.call();
        } else if (selectedIndex != 0) {
          navProvider.setIndex(0);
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
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarIconBrightness: Brightness.dark,
            systemNavigationBarDividerColor: Colors.transparent,
          ),
          child: Scaffold(
            backgroundColor: const Color(0xFFF9F7FC),
            extendBody: false,
        body: Stack(
          children: [
            _buildSmoothTabs(selectedIndex),
            if (_notificationPermission != 'granted' && _showNotificationModal)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withOpacity(0.78),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  alignment: Alignment.center,
                  child: Material(
                    elevation: 20,
                    borderRadius: BorderRadius.circular(28),
                    color: Colors.white,
                    child: Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(maxWidth: 380),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.12),
                            blurRadius: 30,
                            offset: const Offset(0, 10),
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
                              onTap: () async {
                                final prefs = await SharedPreferences.getInstance();
                                await prefs.setBool('notification_permission_prompted_v1', true);
                                await prefs.remove('show_notification_prompt_after_auth');
                                if (mounted) {
                                  setState(() {
                                    _showNotificationModal = false;
                                  });
                                }
                              },
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.close, color: Colors.black54, size: 20),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          // Büyük Sarı Zil İkonu
                          Container(
                            width: 84,
                            height: 84,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFFFFFBEA),
                              border: Border.all(color: const Color(0xFFFFD500), width: 2.5),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFFFD500).withOpacity(0.35),
                                  blurRadius: 20,
                                  offset: const Offset(0, 4),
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
                          Text(
                            langProvider.selectedLang == 'RU'
                                ? "Уведомления Gelsin"
                                : (langProvider.selectedLang == 'TM' ? "Gelsin Bildirişleri" : "Gelsin Bildirimleri"),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFF2B0F6B),
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            langProvider.selectedLang == 'RU'
                                ? "Чтобы получать скидки, подарки и статус заказов, пожалуйста, включите уведомления!"
                                : (langProvider.selectedLang == 'TM'
                                    ? "Aksiýa arzanladyşlaryny, sowgat balanslaryny we sargyt habarlaryny wagtynda almak üçin bildirişlere rugsat beriň!"
                                    : "Kampanya indirimleri, hediye bakiye ve sipariş bildirimlerini ekran kapalıyken bile sesli alabilmek için lütfen bildirimlere izin verin!"),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFF6B7280),
                              fontSize: 14,
                              height: 1.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 26),
                          // Sarı İzin Ver Butonu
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
                                elevation: 0,
                              ),
                              onPressed: () async {
                                final prefs = await SharedPreferences.getInstance();
                                await prefs.setBool('notification_permission_prompted_v1', true);
                                await prefs.remove('show_notification_prompt_after_auth');
                                final res = await AlertService.requestNotificationPermission();
                                try {
                                  await NotificationService.initialize();
                                } catch (_) {}
                                AlertService.enableBackgroundKeepAlive();
                                AlertService.unlockAudio();
                                AlertService.playChime();
                                AlertService.showNotification(
                                  title: "🎉 Gelsin",
                                  body: "Bildirimleriniz ve sesli uyarılarınız aktif edildi!",
                                  notifId: "test_welcome_flutter",
                                );
                                if (mounted) {
                                  setState(() {
                                    _notificationPermission = res;
                                    _showNotificationModal = false;
                                  });
                                }
                              },
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.notifications_active_rounded, size: 24, color: Color(0xFF2B0F6B)),
                                  const SizedBox(width: 8),
                                  Text(
                                    langProvider.selectedLang == 'RU'
                                        ? "РАЗРЕШИТЬ УВЕДОМЛЕНИЯ"
                                        : (langProvider.selectedLang == 'TM'
                                            ? "BILDIRIŞLERE RUGSAT BER"
                                            : "BİLDİRİMLERE İZİN VER"),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                      letterSpacing: 0.3,
                                      color: Color(0xFF2B0F6B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          InkWell(
                            onTap: () async {
                              final prefs = await SharedPreferences.getInstance();
                              await prefs.setBool('notification_permission_prompted_v1', true);
                              await prefs.remove('show_notification_prompt_after_auth');
                              if (mounted) {
                                setState(() {
                                  _showNotificationModal = false;
                                });
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Text(
                                langProvider.selectedLang == 'RU'
                                    ? "Позже"
                                    : (langProvider.selectedLang == 'TM' ? "Soňrak" : "Daha Sonra"),
                                style: const TextStyle(
                                  color: Color(0xFF9CA3AF),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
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
            // ⚡ Flaş İndirim Baloncuğu & Geri Sayım (Resul'ün isteğiyle şimdilik gizlendi, istendiğinde açılacak)
            if (_isFlashDiscountEnabled &&
                !navProvider.isFlashDiscountExpired &&
                _flashCampaign != null &&
                _flashCampaign!.isActive &&
                selectedIndex == 2)
              DraggableFlashBubble(
                campaign: _flashCampaign!,
                allRestaurants: _allRestaurants,
                onDismiss: () {
                  navProvider.expireFlashDiscount();
                },
              ),
          ],
        ),
        bottomNavigationBar: Consumer<LuckyRewardProvider>(
          builder: (context, luckyProv, child) {
            final activeReward = luckyProv.reward;
            final isRu = langProvider.selectedLang == 'RU';

            final mq = MediaQuery.of(context);
            final double systemBottom = [
              mq.padding.bottom,
              mq.viewPadding.bottom,
            ].fold<double>(0.0, (prev, elem) => elem > prev ? elem : prev);
            // Getir / Esnaf Kurye tarzı: alt butonların altında rahat, ferah ve güvenli boşluk
            final double bottomPad = systemBottom > 0 ? (systemBottom + 14.0) : 30.0;

            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: Color(0xFFEEEEEE), width: 1.0),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x0C000000),
                    blurRadius: 10,
                    offset: Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                bottom: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (activeReward != null && selectedIndex == 2)
                      _buildBottomNavLuckyRewardBar(activeReward, luckyProv, isRu, navProvider),
                    Padding(
                      padding: EdgeInsets.only(top: 8, bottom: bottomPad + 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _buildNavItem(0, Icons.grid_view_rounded, Icons.grid_view_outlined, langProvider.translate('nav_deals'), selectedIndex, navProvider),
                          _buildNavItem(1, Icons.receipt_long_rounded, Icons.receipt_long_outlined, langProvider.translate('nav_orders'), selectedIndex, navProvider),
                          _buildCenterNavItem(2, selectedIndex, navProvider, langProvider),
                          _buildNavItem(3, Icons.shopping_cart_rounded, Icons.shopping_cart_outlined, langProvider.translate('nav_cart'), selectedIndex, navProvider),
                          _buildNavItem(4, Icons.person_rounded, Icons.person_outline_rounded, langProvider.translate('nav_profile'), selectedIndex, navProvider),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    ),
    ),
  );
}

  Map<String, String> _getRewardDetails(LuckyReward reward, bool isRu) {
    switch (reward.type) {
      case 'coupon_100':
        return {
          'title': isRu ? 'Скидочный купон 100 TMT' : '100 TMT Arzanladyş Kupony',
          'badge': '100 TMT',
          'desc': isRu
              ? '🎉 Поздравляем! Эта скидка вычитается напрямую из общей суммы вашего заказа в корзине. Выберите любой ресторан и оформите заказ в течение 30 минут!'
              : '🎉 Gutlaýarys! Bu sowgat sargydyňyzyň umumy jeminden 100 TMT gös-göni aýyrylýar. 30 minudyň içinde islendik restorandan tagam saýlap sargyt ediň!',
        };
      case 'coupon_20':
        return {
          'title': isRu ? 'Скидочный купон 20 TMT' : '20 TMT Arzanladyş Kupony',
          'badge': '20 TMT',
          'desc': isRu
              ? '🎉 Поздравляем! Скидка 20 TMT автоматически спишется из суммы заказа в вашей корзине. Успейте оформить заказ в течение 30 минут!'
              : '🎉 Gutlaýarys! Sargydyňyz tassyklananda sebediňizden 20 TMT arzanladyş awtomatiki ulanylar. 30 minudyň içinde sargyt ediň!',
        };
      case 'pepsi':
        return {
          'title': isRu ? 'Бесплатная Pepsi 0.5L' : 'Mugt 0.5L Pepsi',
          'badge': '0.5L',
          'desc': isRu
              ? '🥤 К вашему заказу из любого ресторана в подарок бесплатно добавится холодная Pepsi 0.5L (0.00 TMT). Успейте оформить заказ в течение 30 минут!'
              : '🥤 Islendik restorandan sargyt eden tagamlaryňyzyň ýanyna sowuk 0.5L Pepsi sowgat hökmünde (0.00 TMT) goşular. 30 minudyň içinde peýdalanyň!',
        };
      case 'free_delivery':
        return {
          'title': isRu ? 'Бесплатная доставка' : 'Mugt Eltip Bermek',
          'badge': isRu ? '0 TMT' : '0 TMT',
          'desc': isRu
              ? '🚚 Стоимость доставки вашего заказа составит 0 TMT (полностью бесплатно). Действует в течение 30 минут в любом ресторане!'
              : '🚚 Sargydyňyzyň eltip berme tölegi doly mugt bolar (0 TMT). 30 minudyň içinde islendik restorandan tagam saýlaň we sargyt ediň!',
        };
      case 'balance_10':
        return {
          'title': isRu ? '10 TMT на баланс' : '10 TMT Balans Sowgady',
          'badge': '10 TMT',
          'desc': isRu
              ? '💰 10 TMT зачислены на ваш баланс и автоматически уменьшат сумму следующего заказа. Действует 30 минут в любом ресторане!'
              : '💰 Sargyt wagtynda sebediňizden 10 TMT arzanladyş hökmünde aýrylar. 30 minudyň içinde islendik restorandan peýdalanyň!',
        };
      default:
        return {
          'title': isRu ? reward.titleRu : reward.titleTm,
          'badge': isRu ? '30 МИН' : '30 DK',
          'desc': isRu ? reward.descriptionRu : reward.descriptionTm,
        };
    }
  }

  Widget _buildBottomNavLuckyRewardBar(LuckyReward reward, LuckyRewardProvider luckyProv, bool isRu, NavigationProvider navProvider) {
    final details = _getRewardDetails(reward, isRu);

    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOutCubic,
      child: _isLuckyRewardExpanded
          ? Container(
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 0),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.09),
                    blurRadius: 18,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Üst başlık & Kapatma butonu
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: Color(0xFF5D3EBC),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.stars_rounded, color: Color(0xFFFFD500), size: 18),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              details['title']!,
                              style: GoogleFonts.nunito(
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                                color: const Color(0xFF130A2A),
                              ),
                            ),
                            Text(
                              isRu ? "Действует 30 минут" : "30 minut möhleti bar",
                              style: GoogleFonts.nunito(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF4B5563),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Kalan süre rozeti
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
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
                            const Icon(Icons.timer_outlined, color: Color(0xFF0F172A), size: 13),
                            const SizedBox(width: 4),
                            ValueListenableBuilder<int>(
                              valueListenable: luckyProv.ticker,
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
                      const SizedBox(width: 6),
                      // Kapatma/Aşağı katlama butonu
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _isLuckyRewardExpanded = false;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Color(0xFFF3F4F6),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF1F2937), size: 20),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Detaylı Açıklama Kutusu
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFE5E7EB),
                      ),
                    ),
                    child: Text(
                      details['desc']!,
                      style: GoogleFonts.nunito(
                        fontSize: 13,
                        height: 1.45,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF111827),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Adım Adım Rehber
                  Row(
                    children: [
                      _buildStepBadge(1, isRu ? "Ресторан" : "Restoran", Icons.storefront_rounded),
                      const SizedBox(width: 6),
                      const Icon(Icons.arrow_forward_ios_rounded, size: 10, color: Color(0xFF9CA3AF)),
                      const SizedBox(width: 6),
                      _buildStepBadge(2, isRu ? "Корзина" : "Sebet", Icons.shopping_basket_rounded),
                      const SizedBox(width: 6),
                      const Icon(Icons.arrow_forward_ios_rounded, size: 10, color: Color(0xFF9CA3AF)),
                      const SizedBox(width: 6),
                      _buildStepBadge(3, isRu ? "Авто-скидка" : "Awtomatiki", Icons.check_circle_rounded),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Restoran Seç ve Sipariş Ver Butonu (Mor)
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _isLuckyRewardExpanded = false;
                      });
                      navProvider.setIndex(2); // Sargyt et / Restoranlar sekmesi
                      _homeNavKey.currentState?.push(
                        MaterialPageRoute(
                          builder: (context) => AllRestaurantsPage(
                            restaurants: _allRestaurants.isNotEmpty ? _allRestaurants : null,
                            title: isRu ? "Выберите ресторан" : "Restoran saýlaň",
                          ),
                        ),
                      );
                    },
                    child: Container(
                      width: double.infinity,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF5D3EBC),
                            Color(0xFF7C3AED),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF5D3EBC).withOpacity(0.32),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.restaurant_menu_rounded, color: Colors.white, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            isRu ? "Выбрать ресторан и заказать" : "Restoran saýlaň & Sargyt ediň",
                            style: GoogleFonts.nunito(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 16),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            )
          : GestureDetector(
              onTap: () {
                setState(() {
                  _isLuckyRewardExpanded = true;
                });
              },
              child: Container(
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 0),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: Color(0xFF5D3EBC),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.stars_rounded, color: Color(0xFFFFD500), size: 18),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            details['title']!,
                            style: GoogleFonts.nunito(
                              fontWeight: FontWeight.w900,
                              fontSize: 13.5,
                              color: const Color(0xFF130A2A),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isRu
                                ? "Нажмите для подробного описания 👆"
                                : "Doly maglumaty okamak üçin basyň 👆",
                            style: GoogleFonts.nunito(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF1F2937),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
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
                          const Icon(Icons.timer_outlined, color: Color(0xFF0F172A), size: 13),
                          const SizedBox(width: 4),
                          ValueListenableBuilder<int>(
                            valueListenable: luckyProv.ticker,
                            builder: (_, _, _) => Text(
                              reward.remainingFormatted,
                              style: GoogleFonts.nunito(
                                color: const Color(0xFF0F172A),
                                fontWeight: FontWeight.w900,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Color(0xFFF3F4F6),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.keyboard_arrow_up_rounded, color: Color(0xFF1F2937), size: 18),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStepBadge(int stepNum, String title, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 12, color: const Color(0xFF5D3EBC)),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                title,
                style: GoogleFonts.nunito(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF374151),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData activeIcon, IconData inactiveIcon, String label, int selectedIndex, NavigationProvider navProvider) {
    bool isSelected = selectedIndex == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (selectedIndex == index) {
            // Aktif sekmenin butonuna tekrar basıldığında iç içe açılmış sayfadan geri çık
            final navKey = _getSelectedNavigatorKey(index);
            if (navKey.currentState?.canPop() ?? false) {
              navKey.currentState?.pop();
            } else if (index == 2) {
              _homeNavKey.currentState?.popUntil((route) => route.isFirst);
              navProvider.triggerHomeReset();
              AnalyticsService.trackScreen("Ana Sayfa", detail: "Ana vitrin & Restoranları geziyor");
            }
          } else {
            ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
            if (index == 2 || navProvider.selectedIndex == 2) {
              navProvider.onClearHomeSearch?.call();
            }
            navProvider.setIndex(index);
            final titles = [
              "Fırsatlar & Kampanyalar",
              "Siparişlerim",
              "Ana Sayfa",
              "Sepetim",
              "Profilim",
            ];
            final details = [
              "Günün fırsatları ve indirimler sekmesinde",
              "Geçmiş ve aktif siparişlerini inceliyor",
              "Ana vitrinde restoranları inceliyor",
              "Sepetindeki ürünleri kontrol ediyor",
              "Profil ve kullanıcı ayarları sekmesinde",
            ];
            if (index >= 0 && index < titles.length) {
              AnalyticsService.trackScreen(titles[index], detail: details[index]);
            }
          }
        },
        child: Container(
          color: Colors.transparent,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              SizedBox(
                height: 50,
                child: Center(
                  child: index == 3
                      ? Consumer<CartProvider>(
                          builder: (context, cart, child) {
                            final int itemCount = cart.items.fold(0, (sum, item) => sum + item.quantity);
                            return Stack(
                              clipBehavior: Clip.none,
                              children: [
                                AddToCartIcon(
                                  key: cartKey,
                                  icon: Icon(
                                    isSelected ? activeIcon : inactiveIcon,
                                    color: isSelected ? const Color(0xFF531ABF) : Colors.black,
                                    size: 28,
                                  ),
                                  badgeOptions: const BadgeOptions(active: false),
                                ),
                                if (itemCount > 0)
                                  Positioned(
                                    right: -9,
                                    top: -4,
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(
                                        color: AppColors.accent,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Text(
                                        itemCount.toString(),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        )
                      : Icon(
                          isSelected ? activeIcon : inactiveIcon,
                          color: isSelected ? const Color(0xFF531ABF) : Colors.black,
                          size: 28,
                        ),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                strutStyle: const StrutStyle(
                  fontSize: 11.5,
                  height: 1.2,
                  forceStrutHeight: true,
                ),
                style: GoogleFonts.nunito(
                  fontSize: 11.5,
                  height: 1.2,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? const Color(0xFF531ABF) : Colors.black,
                  letterSpacing: -0.2,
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
    bool isSelected = selectedIndex == 2;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (selectedIndex == 2) {
            if (_homeNavKey.currentState?.canPop() ?? false) {
              _homeNavKey.currentState?.pop();
            } else {
              _homeNavKey.currentState?.popUntil((route) => route.isFirst);
              navProvider.triggerHomeReset();
            }
            AnalyticsService.trackScreen("Ana Sayfa", detail: "Ana vitrin & Restoranları geziyor");
          } else {
            ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
            navProvider.onClearHomeSearch?.call();
            navProvider.setIndex(2);
            AnalyticsService.trackScreen("Ana Sayfa", detail: "Ana vitrin & Restoranları geziyor");
          }
        },
        child: Container(
          color: Colors.transparent,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              SizedBox(
                height: 50,
                child: Center(
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFF531ABF),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF5D2CE6).withValues(alpha: 0.42),
                          blurRadius: 18,
                          spreadRadius: 2.0,
                          offset: const Offset(0, 3),
                        ),
                        BoxShadow(
                          color: const Color(0xFF7C4DFF).withValues(alpha: 0.22),
                          blurRadius: 26,
                          spreadRadius: 4.0,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/nav_g_purple_button.png',
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                langProvider.translate('nav_order_now'),
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                strutStyle: const StrutStyle(
                  fontSize: 11.5,
                  height: 1.2,
                  forceStrutHeight: true,
                ),
                style: GoogleFonts.nunito(
                  fontSize: 11.5,
                  height: 1.2,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  letterSpacing: -0.2,
                  color: isSelected ? const Color(0xFF531ABF) : Colors.black,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSmoothTabs(int selectedIndex) {
    return _FadeIndexedStack(
      index: selectedIndex,
      children: [
        TickerMode(
          enabled: selectedIndex == 0,
          child: _buildTabNavigator(_dashboardNavKey, const DashboardPage()),
        ),
        TickerMode(
          enabled: selectedIndex == 1,
          child: _buildTabNavigator(_ordersNavKey, const OrdersPage()),
        ),
        TickerMode(
          enabled: selectedIndex == 2,
          child: _buildTabNavigator(_homeNavKey, const HomePage()),
        ),
        TickerMode(
          enabled: selectedIndex == 3,
          child: _buildTabNavigator(_cartNavKey, const CartPage()),
        ),
        TickerMode(
          enabled: selectedIndex == 4,
          child: _buildTabNavigator(_profileNavKey, const ProfilePage()),
        ),
      ],
    );
  }

  Widget _buildTabNavigator(GlobalKey<NavigatorState> key, Widget page) {
    return Container(
      color: const Color(0xFFF9F7FC),
      child: Navigator(
        key: key,
        observers: [
          if (key == _homeNavKey) _homeObserver,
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

class FloatingNavBarPainter extends CustomPainter {
  final Color shadowColor;
  final Color fillColor;

  const FloatingNavBarPainter({
    this.shadowColor = const Color(0x18000000),
    this.fillColor = Colors.white,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double domeH = 16.0;
    final double pillTop = domeH;
    final double cx = w / 2;

    final Path path = Path();
    // 1. Sol ýokarky gyradan başla
    path.moveTo(0, pillTop);

    // 2. Ortadaky güberçek günbäze çenli düz çyzyk
    final double domeSpread = 46.0;
    final double domePeakR = 26.0;

    path.lineTo(cx - domeSpread, pillTop);

    // 3. 'g' sary düwmesi üçin ýumşak günbäz
    path.cubicTo(
      cx - domeSpread * 0.52, pillTop,
      cx - domePeakR * 0.92, 0,
      cx, 0,
    );
    path.cubicTo(
      cx + domePeakR * 0.92, 0,
      cx + domeSpread * 0.52, pillTop,
      cx + domeSpread, pillTop,
    );

    // 4. Sag ýokarky gyra çenli düz çyzyk
    path.lineTo(w, pillTop);

    // 5. Sag aşaky burça (ekranyň iň düybüne) çenli dik in
    path.lineTo(w, h);

    // 6. Sol aşaky burça çenli (aşaky giňişligi 100% ak reňk bilen doldur, aşakdan hiç zat görünmesin)
    path.lineTo(0, h);

    // 7. Sol ýokarky gyra birikdir
    path.close();

    // Ýokary tarap ýumşak kölege
    canvas.drawShadow(path, shadowColor, 12.0, true);
    canvas.drawShadow(path, const Color(0x0C0B132B), 4.0, true);

    // Arassa ak reňk bilen doldur (aşakdaky kontentler asla görünmez)
    final Paint fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, fillPaint);

    // Ýokarky çyzyk üçin inçe we arassa gyra
    final Path topBorderPath = Path()
      ..moveTo(0, pillTop)
      ..lineTo(cx - domeSpread, pillTop)
      ..cubicTo(
        cx - domeSpread * 0.52, pillTop,
        cx - domePeakR * 0.92, 0,
        cx, 0,
      )
      ..cubicTo(
        cx + domePeakR * 0.92, 0,
        cx + domeSpread * 0.52, pillTop,
        cx + domeSpread, pillTop,
      )
      ..lineTo(w, pillTop);

    final Paint borderPaint = Paint()
      ..color = const Color(0xFFF1F1F4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawPath(topBorderPath, borderPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FadeIndexedStack extends StatefulWidget {
  final int index;
  final List<Widget> children;

  const _FadeIndexedStack({
    required this.index,
    required this.children,
  });

  @override
  State<_FadeIndexedStack> createState() => _FadeIndexedStackState();
}

class _FadeIndexedStackState extends State<_FadeIndexedStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
      value: 1.0,
    );
    _opacity = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void didUpdateWidget(covariant _FadeIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _controller.forward(from: 0.72);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: IndexedStack(
        index: widget.index,
        children: widget.children,
      ),
    );
  }
}

