import 'dart:ui';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart'; // Paket burada
import 'package:mugut_gelsin/providers/cart_provider.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart' as app_auth;
import 'package:mugut_gelsin/pages/main_screen.dart';
import 'package:mugut_gelsin/providers/address_provider.dart'; // ✅ Bunu ekle
import 'package:mugut_gelsin/core/theme/app_theme.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mugut_gelsin/providers/payment_provider.dart';
import 'package:mugut_gelsin/providers/coupon_provider.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/region_provider.dart';
import 'package:mugut_gelsin/pages/splash_page.dart';
import 'package:mugut_gelsin/providers/order_tracking_provider.dart';
import 'package:mugut_gelsin/services/notification_service.dart';
import 'package:mugut_gelsin/providers/notification_provider.dart';
import 'package:mugut_gelsin/providers/lucky_reward_provider.dart';
import 'package:mugut_gelsin/services/analytics_service.dart';
import 'firebase_options.dart';

final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Global Crash Prevention: Beklenmedik hataların uygulamayı kapatmasını önle
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint("FlutterError yakalandı: ${details.exception}");
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint("Asenkron hata yakalandı (Çökme önlendi): $error");
    return true; // Uygulamanın çökmesini engelle
  };
  
  // Splash fontlarını Firebase başlatılırken paralel önden yükle (Flutter ilk karesinde sıçramayı önler)
  GoogleFonts.nunito(fontWeight: FontWeight.w900);
  GoogleFonts.dancingScript(fontWeight: FontWeight.w500);
  final Future<void> fontWarmup = GoogleFonts.pendingFonts()
      .timeout(const Duration(milliseconds: 500))
      .catchError((_) {});

  if (!kIsWeb) {
    // Yana çevrilmeyi engelle - Dikey yöne kilitle (Web'de gereksiz gecikme yapmaz)
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
    );
  }

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint("Firebase initialized successfully.");
  } catch (e) {
    debugPrint("Firebase initialize error: $e");
  }
  if (!kIsWeb) await fontWarmup;

  // Enable offline persistence and unlimited cache before any Firestore instance call
  try {
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
    debugPrint("Firestore offline persistence initialized successfully.");
  } catch (e) {
    debugPrint("Error initializing Firestore persistence: $e");
  }

  // Defer presence & push permission until after the first UI frame mounts safely under UIScene
  WidgetsBinding.instance.addPostFrameCallback((_) {
    try {
      AnalyticsService.initializePresence();
    } catch (e) {
      debugPrint("AnalyticsService error: $e");
    }
    try {
      NotificationService.initialize();
    } catch (e) {
      debugPrint("NotificationService error: $e");
    }
  });

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => app_auth.AuthProvider(scaffoldMessengerKey)),
        ChangeNotifierProvider(create: (_) => AddressProvider()),
        ChangeNotifierProvider(create: (_) => PaymentProvider()),
        ChangeNotifierProvider(create: (_) => CouponProvider()),
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ChangeNotifierProvider(create: (_) => RegionProvider()),
        ChangeNotifierProvider(create: (_) => OrderTrackingProvider()),
        ChangeNotifierProxyProvider<app_auth.AuthProvider, NotificationProvider>(
          create: (_) => NotificationProvider(messengerKey: scaffoldMessengerKey),
          update: (_, auth, notif) {
            final provider = notif ?? NotificationProvider(messengerKey: scaffoldMessengerKey);
            provider.syncUser(auth.userId, phone: auth.phone);
            return provider;
          },
          lazy: false,
        ),
        ChangeNotifierProvider(create: (_) => LuckyRewardProvider()),
      ],
      child: const MugutGelsinApp(),
    ),
  );
}

class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
      };
}

class MugutGelsinApp extends StatelessWidget {
  const MugutGelsinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      scaffoldMessengerKey: scaffoldMessengerKey,
      debugShowCheckedModeBanner: false,
      title: 'Gelsin',
      theme: AppTheme.lightTheme,
      scrollBehavior: const AppScrollBehavior(),
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        final isLandscapeOnPhone = mediaQuery.size.width > mediaQuery.size.height && mediaQuery.size.height < 550;

        // Clamp text scale to prevent OS system font scaling from distorting the UI on different phones
        final clampedMediaQuery = mediaQuery.copyWith(
          textScaler: mediaQuery.textScaler.clamp(
            minScaleFactor: 0.9,
            maxScaleFactor: 1.1,
          ),
        );

        if (isLandscapeOnPhone) {
          return Directionality(
            textDirection: TextDirection.ltr,
            child: Scaffold(
              backgroundColor: const Color(0xFF3D1B87),
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.screen_lock_portrait_rounded,
                          color: Color(0xFFFFD500),
                          size: 48,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        "Telefonuňyzy dik tutuň",
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "Lütfen cihazınızı dikey tutunuz\nПожалуйста, поверните устройство вертикально",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          color: Colors.white.withOpacity(0.75),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        // Tablet ve büyük ekranlarda aşırı yayılmayı önleyen, telefonda ise tam ekran olan akıllı responsive sarıcı
        return MediaQuery(
          data: clampedMediaQuery,
          child: Container(
            color: kIsWeb ? Colors.transparent : const Color(0xFF531ABF), // Web'de splash arkası SVG'nin görünmesi için şeffaf
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 600, // Tabletlerde temiz, büyük telefonlarda tam ekran
              ),
              child: SizedBox.expand(
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          ),
        );
      },
      home: const SplashPage(),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    // Uygulama açıldığında direkt ana ekrana geç, kayıt veya giriş sorma
    return const MainScreen();
  }
}

