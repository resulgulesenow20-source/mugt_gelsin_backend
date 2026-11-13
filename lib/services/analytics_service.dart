import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';

class _PresenceLifecycleObserver extends WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      AnalyticsService.setOnline(true);
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      AnalyticsService.setOnline(false);
    }
  }
}

class AnalyticsService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static String? _deviceId;
  static String _currentScreen = "Ana Sayfa";
  static String _screenDetail = "Uygulama açıldı";
  static String? _currentRestaurantName;
  static String? _currentRestaurantId;
  static bool _isOnline = true;
  static Timer? _heartbeatTimer;
  static bool _isInitialized = false;
  static final _PresenceLifecycleObserver _lifecycleObserver = _PresenceLifecycleObserver();

  /// Varlık ve Canlı Ekran Takip Sistemini Başlatır
  static Future<void> initializePresence() async {
    if (_isInitialized) return;
    _isInitialized = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      _deviceId = prefs.getString('gelsin_presence_device_id');
      if (_deviceId == null || _deviceId!.isEmpty) {
        final rand = Random().nextInt(90000) + 10000;
        _deviceId = 'dev_${DateTime.now().millisecondsSinceEpoch}_$rand';
        await prefs.setString('gelsin_presence_device_id', _deviceId!);
      }

      WidgetsBinding.instance.addObserver(_lifecycleObserver);

      // İlk varlık kaydı
      await _pingPresence(isNewSession: true);

      // 20 saniyede bir nabız (heartbeat)
      _heartbeatTimer?.cancel();
      _heartbeatTimer = Timer.periodic(const Duration(seconds: 20), (_) {
        if (_isOnline) {
          _pingPresence();
        }
      });
    } catch (e) {
      debugPrint('[AnalyticsService] initializePresence error: $e');
    }
  }

  static String _getPlatform() {
    if (kIsWeb) return 'Web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'Android';
      case TargetPlatform.iOS:
        return 'iOS';
      case TargetPlatform.macOS:
        return 'macOS';
      case TargetPlatform.windows:
        return 'Windows';
      default:
        return 'Mobil';
    }
  }

  /// Firestore 'live_presence' dokümanına anlık durumu kaydeder
  static Future<void> _pingPresence({bool isNewSession = false}) async {
    try {
      if (_deviceId == null || _deviceId!.isEmpty) return;
      final user = _auth.currentUser;
      final String userName = (user?.displayName != null && user!.displayName!.isNotEmpty)
          ? user.displayName!
          : (user?.phoneNumber != null && user!.phoneNumber!.isNotEmpty
              ? user.phoneNumber!
              : 'Misafir Müşteri');
      final String userPhone = user?.phoneNumber ?? '';
      final String uid = user?.uid ?? '';

      final Map<String, dynamic> data = {
        'deviceId': _deviceId,
        'userId': uid,
        'userName': userName,
        'userPhone': userPhone,
        'platform': _getPlatform(),
        'currentScreen': _currentScreen,
        'screenDetail': _screenDetail,
        'restaurantName': _currentRestaurantName ?? '',
        'restaurantId': _currentRestaurantId ?? '',
        'isOnline': _isOnline,
        'lastPing': FieldValue.serverTimestamp(),
      };

      if (isNewSession) {
        data['startedAt'] = FieldValue.serverTimestamp();
      }

      await _firestore.collection('live_presence').doc(_deviceId).set(data, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[AnalyticsService] _pingPresence error: $e');
    }
  }

  /// Kullanıcı bir sayfaya/ekrana geçtiğinde çağrılır (Canlı Radar için)
  static Future<void> trackScreen(
    String screenName, {
    String? detail,
    String? restaurantName,
    String? restaurantId,
  }) async {
    try {
      _currentScreen = screenName;
      _screenDetail = detail ?? screenName;
      if (restaurantName != null) {
        _currentRestaurantName = restaurantName;
      } else if (screenName == 'Ana Sayfa') {
        _currentRestaurantName = '';
      }
      if (restaurantId != null) {
        _currentRestaurantId = restaurantId;
      } else if (screenName == 'Ana Sayfa') {
        _currentRestaurantId = '';
      }
      _isOnline = true;
      await _pingPresence();
    } catch (e) {
      debugPrint('[AnalyticsService] trackScreen error: $e');
    }
  }

  /// Çevrim içi / Çevrim dışı durumunu günceller
  static Future<void> setOnline(bool online) async {
    _isOnline = online;
    if (!online) {
      _screenDetail = "Arka planda / Kilitli";
    }
    await _pingPresence();
  }

  /// Kullanıcı uygulamayı açtığında veya ön plana geldiğinde çağrılır
  static Future<void> trackAppOpen() async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        await _firestore.collection('users').doc(user.uid).set({
          'lastActive': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('[AnalyticsService] trackAppOpen error: $e');
    }
  }

  /// Müşteri bir restoran/kafe detayını incelediğinde çağrılır
  static Future<void> trackRestaurantVisit(Restaurant restaurant) async {
    try {
      final now = FieldValue.serverTimestamp();
      final String docId = (restaurant.docId != null && restaurant.docId!.isNotEmpty)
          ? restaurant.docId!
          : restaurant.id;
      final restaurantName = restaurant.name.isNotEmpty ? restaurant.name : 'İsimsiz Restoran';

      // 1. Canlı radar varlık bilgisini güncelle
      trackScreen(
        "$restaurantName (Menü)",
        detail: "$restaurantName menüsü inceleniyor",
        restaurantName: restaurantName,
        restaurantId: docId,
      );

      // 2. Dükkan genel görüntüleme/keşif sayacını artır
      if (docId.isNotEmpty) {
        _firestore.collection('Dukkanlar').doc(docId).set({
          'viewCount': FieldValue.increment(1),
          'lastVisitedAt': now,
        }, SetOptions(merge: true)).catchError((e) {
          debugPrint('[AnalyticsService] Dukkan viewCount error: $e');
        });
      }

      // 3. Giriş yapmış kullanıcının kendi ziyaret istatistiklerini güncelle
      final user = _auth.currentUser;
      if (user != null) {
        final userRef = _firestore.collection('users').doc(user.uid);

        userRef.set({
          'lastActive': now,
          'lastVisitedRestaurant': restaurantName,
          'lastVisitedRestaurantId': docId,
          'totalVisits': FieldValue.increment(1),
        }, SetOptions(merge: true)).catchError((e) {
          debugPrint('[AnalyticsService] User stats error: $e');
        });

        // Kullanıcının en çok gezdiği mekanları listelemek için alt koleksiyon
        userRef.collection('visited_restaurants').doc(docId).set({
          'restaurantId': docId,
          'restaurantName': restaurantName,
          'visitCount': FieldValue.increment(1),
          'lastVisited': now,
        }, SetOptions(merge: true)).catchError((e) {
          debugPrint('[AnalyticsService] visited_restaurants error: $e');
        });
      }
    } catch (e) {
      debugPrint('[AnalyticsService] trackRestaurantVisit error: $e');
    }
  }

  /// Sepet durumunu Firestore'a senkronize eder (Terk edilen sepet takibi için)
  static Future<void> syncCartState({
    required int itemCount,
    required double totalPrice,
    required String? restaurantName,
    required String? restaurantId,
    required List<String> itemsSummary,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;

      final cartDoc = _firestore.collection('abandoned_carts').doc(user.uid);

      if (itemCount > 0) {
        await cartDoc.set({
          'userId': user.uid,
          'userPhone': user.phoneNumber ?? '',
          'itemCount': itemCount,
          'totalPrice': totalPrice,
          'restaurantName': restaurantName ?? '',
          'restaurantId': restaurantId ?? '',
          'itemsSummary': itemsSummary,
          'updatedAt': FieldValue.serverTimestamp(),
          'status': 'active',
        }, SetOptions(merge: true));
      } else {
        await cartDoc.delete();
      }
    } catch (e) {
      debugPrint('[AnalyticsService] syncCartState error: $e');
    }
  }

  /// Sipariş tamamlandığında veya sepet boşaltıldığında sepet kaydını siler
  static Future<void> clearCartState() async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        await _firestore.collection('abandoned_carts').doc(user.uid).delete();
      }
    } catch (_) {}
  }
}
