import 'package:flutter/foundation.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Arka planda mesaj gelince tetiklenir
  debugPrint("Arka planda bildirim geldi: ${message.messageId}");
}

class NotificationService {
  static FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  static Future<void> _waitForApnsTokenOnIos() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    for (int i = 0; i < 8; i++) {
      try {
        final apnsToken = await _messaging.getAPNSToken();
        if (apnsToken != null && apnsToken.isNotEmpty) {
          return;
        }
      } catch (_) {}
      await Future.delayed(const Duration(milliseconds: 500));
    }
  }

  static Future<void> initialize() async {
    try {
      NotificationSettings settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      final bool hasPermission =
          settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;

      if (hasPermission) {
        debugPrint('Bildirim izni verildi.');

        // iOS'ta uygulama açıkken de bildirim banner ve sesi görünsün
        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
          try {
            await _messaging.setForegroundNotificationPresentationOptions(
              alert: true,
              badge: true,
              sound: true,
            );
          } catch (e) {
            debugPrint("iOS foreground presentation option note: $e");
          }
          await _waitForApnsTokenOnIos();
        }

        // 1. Kampanya ve genel bildirim konularına abone ol (Uygulama kapalıyken de bildirim düşer)
        try {
          await _messaging.subscribeToTopic('campaigns');
          await _messaging.subscribeToTopic('all_users');
          debugPrint('FCM konularına (campaigns, all_users) başarıyla abone olundu.');
        } catch (e) {
          debugPrint("FCM Topic abone olma hatası: $e");
        }

        // 2. Cihaz token'ını al ve Firestore'a kaydet (Kullanıcı giriş yapmamış olsa bile)
        await saveDeviceToken();

        // 3. Kullanıcı oturum açtığında/değiştiğinde token'ı eşleştir
        FirebaseAuth.instance.authStateChanges().listen((User? user) {
          if (user != null) {
            saveDeviceToken();
          }
        });

        // 4. Token yenilendiğinde güncelle
        _messaging.onTokenRefresh.listen((newToken) {
          saveDeviceToken(newToken);
        });

        try {
          FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
        } catch (e) {
          debugPrint("Background message handler hatası: $e");
        }

        // Ön plandayken bildirim dinleme
        try {
          FirebaseMessaging.onMessage.listen((RemoteMessage message) {
            debugPrint('Ön planda bildirim geldi: ${message.notification?.title}');
          });
        } catch (e) {
          debugPrint("OnMessage listen hatası: $e");
        }
      } else {
        debugPrint('Bildirim izni verilmedi.');
      }
    } catch (e) {
      debugPrint("Initialize hatası: $e");
    }
  }

  static Future<void> saveDeviceToken([String? tokenParam]) async {
    try {
      String? token = tokenParam;
      if (token == null) {
        await _waitForApnsTokenOnIos();
        try {
          token = await _messaging.getToken();
        } catch (e) {
          debugPrint("FCM getToken() note: $e");
        }
      }
      if (token != null && token.isNotEmpty) {
        String? effectiveUid = FirebaseAuth.instance.currentUser?.uid;
        if (effectiveUid == null || effectiveUid.isEmpty) {
          try {
            final prefs = await SharedPreferences.getInstance();
            effectiveUid = prefs.getString('saved_uid');
          } catch (_) {}
        }

        // Global device_tokens koleksiyonuna kaydet (Tüm cihazlar)
        await FirebaseFirestore.instance.collection('device_tokens').doc(token).set({
          'token': token,
          'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
          'uid': effectiveUid,
          'lastActive': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        debugPrint("FCM Device Token kaydedildi: $token");

        // Kullanıcı giriş yapmışsa users belgesine de senkronize et
        if (effectiveUid != null && effectiveUid.isNotEmpty) {
          await FirebaseFirestore.instance.collection('users').doc(effectiveUid).set({
            'fcmToken': token,
            'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
            'lastActive': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
          debugPrint("FCM Token users tablosuna bağlandı: $effectiveUid");
        }
      }
    } catch (e) {
      debugPrint("Device token kaydetme hatası: $e");
    }
  }

  static Future<void> saveTokenToDatabase(String uid) async {
    await saveDeviceToken();
  }
}
