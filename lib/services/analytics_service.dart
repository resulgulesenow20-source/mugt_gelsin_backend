import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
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
  static const MethodChannel _deviceInstallChannel = MethodChannel('com.gelsin.app/device_install');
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

      // Kurulum & cihaz bilgilerini Firestore 'app_installs' koleksiyonuna işle
      unawaited(_trackAppInstall(prefs));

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

  static Future<Map<String, String>> _resolveUserMeta([SharedPreferences? existingPrefs]) async {
    final prefs = existingPrefs ?? await SharedPreferences.getInstance();
    final user = _auth.currentUser;
    final savedUid = prefs.getString('saved_uid') ?? '';
    final savedPhone = prefs.getString('saved_phone') ?? '';
    final savedName = prefs.getString('saved_name') ?? '';

    final String uid = (user?.uid != null && user!.uid.isNotEmpty) ? user.uid : savedUid;
    final String phone = (user?.phoneNumber != null && user!.phoneNumber!.isNotEmpty)
        ? user.phoneNumber!
        : savedPhone;
    final String name = (user?.displayName != null && user!.displayName!.isNotEmpty)
        ? user.displayName!
        : (savedName.isNotEmpty ? savedName : (phone.isNotEmpty ? phone : 'Misafir Müşteri'));

    return {
      'userId': uid,
      'userPhone': phone,
      'userName': name,
    };
  }

  static Future<void> _trackAppInstall(SharedPreferences prefs) async {
    try {
      if (_deviceId == null || _deviceId!.isEmpty) return;

      Map<String, dynamic> nativeInfo = {};
      if (!kIsWeb) {
        try {
          final res = await _deviceInstallChannel
              .invokeMapMethod<String, dynamic>('getDeviceAndInstallInfo')
              .timeout(const Duration(seconds: 4));
          if (res != null) nativeInfo = res;
        } catch (e) {
          debugPrint('[AnalyticsService] native device_install fallback: $e');
        }
      }

      final platform = (nativeInfo['platform'] ?? _getPlatform()).toString();
      final brand = (nativeInfo['brand'] ?? (kIsWeb ? 'Web' : '')).toString();
      final model = (nativeInfo['model'] ?? (kIsWeb ? 'Tarayıcı' : platform)).toString();
      final deviceName = (nativeInfo['deviceName'] ?? '$brand $model'.trim()).toString();
      final osVersion = (nativeInfo['osVersion'] ?? (kIsWeb ? 'Web' : platform)).toString();
      final appVersion = (nativeInfo['appVersion'] ?? '').toString();
      final installerPkg = (nativeInfo['installerPackageName'] ?? '').toString();
      final installReferrer = (nativeInfo['installReferrer'] ?? '').toString();

      String installSource;
      if (kIsWeb || platform == 'Web') {
        installSource = 'Web';
      } else if (platform == 'Android') {
        if (installerPkg == 'com.android.vending' ||
            installReferrer.toLowerCase().contains('google-play')) {
          installSource = 'Google Play';
        } else if (installerPkg.isNotEmpty) {
          installSource = installerPkg;
        } else {
          installSource = 'APK / Direkt';
        }
      } else if (platform == 'iOS') {
        installSource = installerPkg.isNotEmpty ? installerPkg : 'App Store';
      } else {
        installSource = platform;
      }

      final int nowMs = DateTime.now().millisecondsSinceEpoch;
      int firstOpenMs = prefs.getInt('app_install_first_open_ms_v1') ?? 0;
      final bool isFirstRecord = !(prefs.getBool('app_install_recorded_v1') ?? false);
      if (firstOpenMs <= 0) {
        firstOpenMs = nowMs;
        await prefs.setInt('app_install_first_open_ms_v1', firstOpenMs);
      }

      final int installBeginSec = (nativeInfo['installBeginTimestampSeconds'] as num?)?.toInt() ?? 0;
      final int referrerClickSec = (nativeInfo['referrerClickTimestampSeconds'] as num?)?.toInt() ?? 0;
      final int firstInstallTimeMs = (nativeInfo['firstInstallTimeMs'] as num?)?.toInt() ?? 0;

      int? downloadDurationSec;
      if (installBeginSec > 0 && firstInstallTimeMs > 0) {
        final diff = (firstInstallTimeMs ~/ 1000) - installBeginSec;
        if (diff >= 0 && diff <= 86400) {
          downloadDurationSec = diff;
        }
      }

      final int installStartMs = installBeginSec > 0
          ? installBeginSec * 1000
          : (firstInstallTimeMs > 0 ? firstInstallTimeMs : firstOpenMs);

      final userMeta = await _resolveUserMeta(prefs);

      final Map<String, dynamic> docData = {
        'deviceId': _deviceId,
        'platform': platform,
        'brand': brand,
        'model': model,
        'deviceName': deviceName,
        'osVersion': osVersion,
        'appVersion': appVersion,
        'installSource': installSource,
        'installerPackage': installerPkg,
        'installReferrer': installReferrer,
        'userId': userMeta['userId'],
        'userPhone': userMeta['userPhone'],
        'userName': userMeta['userName'],
        'lastActiveAt': FieldValue.serverTimestamp(),
      };

      if (isFirstRecord) {
        docData['firstOpenAt'] = FieldValue.serverTimestamp();
        docData['firstOpenMs'] = firstOpenMs;
        docData['installStartMs'] = installStartMs;
        if (firstInstallTimeMs > 0) docData['firstInstallTimeMs'] = firstInstallTimeMs;
        if (installBeginSec > 0) docData['installBeginTimestampSec'] = installBeginSec;
        if (referrerClickSec > 0) docData['referrerClickTimestampSec'] = referrerClickSec;
        if (downloadDurationSec != null) docData['downloadDurationSec'] = downloadDurationSec;
      }

      await _firestore
          .collection('app_installs')
          .doc(_deviceId)
          .set(docData, SetOptions(merge: true));

      if (isFirstRecord) {
        await prefs.setBool('app_install_recorded_v1', true);
      }
    } catch (e) {
      debugPrint('[AnalyticsService] _trackAppInstall error: $e');
    }
  }

  /// Kullanıcı giriş yaptığında telefon numarasını ve adını cihaz kurulum kaydıyla eşleştirir
  static Future<void> syncUserToInstallRecord() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final devId = _deviceId ?? prefs.getString('gelsin_presence_device_id');
      if (devId == null || devId.isEmpty) return;
      final userMeta = await _resolveUserMeta(prefs);
      await _firestore.collection('app_installs').doc(devId).set({
        'userId': userMeta['userId'],
        'userPhone': userMeta['userPhone'],
        'userName': userMeta['userName'],
        'lastActiveAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await _pingPresence();
    } catch (e) {
      debugPrint('[AnalyticsService] syncUserToInstallRecord error: $e');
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
      final userMeta = await _resolveUserMeta();
      final String userName = userMeta['userName'] ?? 'Misafir Müşteri';
      final String userPhone = userMeta['userPhone'] ?? '';
      final String uid = userMeta['userId'] ?? '';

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

      // 2. Dükkan genel görüntüleme/keşif sayacını artır (yalnızca mevcut doc'a yaz, hayalet stub oluşturma)
      if (docId.isNotEmpty) {
        _firestore.collection('Dukkanlar').doc(docId).update({
          'viewCount': FieldValue.increment(1),
          'lastVisitedAt': now,
        }).catchError((e) {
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
