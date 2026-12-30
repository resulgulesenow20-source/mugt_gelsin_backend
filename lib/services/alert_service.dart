import 'alert_service_stub.dart'
    if (dart.library.js_interop) 'alert_service_web.dart';

class AlertService {
  static void enableBackgroundKeepAlive() {
    AlertServicePlatform.enableBackgroundKeepAlive();
  }

  static void playChime() {
    AlertServicePlatform.playChime();
  }

  static void playReviewReplyChime() {
    AlertServicePlatform.playReviewReplyChime();
  }

  static Future<String> requestNotificationPermission() {
    return AlertServicePlatform.requestNotificationPermission();
  }

  static String getNotificationPermission() {
    return AlertServicePlatform.getNotificationPermission();
  }

  static void showNotification({
    required String title,
    required String body,
    String? notifId,
  }) {
    AlertServicePlatform.showNotification(
      title: title,
      body: body,
      notifId: notifId,
    );
  }

  static void unlockAudio() {
    AlertServicePlatform.unlockAudio();
  }

  static void requestWakeLock() {
    AlertServicePlatform.requestWakeLock();
  }

  static int getSplashRemainingMs() {
    return AlertServicePlatform.getSplashRemainingMs();
  }

  static void finishWebSplash() {
    AlertServicePlatform.finishWebSplash();
  }
}
