// Stub implementation for non-web platforms

class AlertServicePlatform {
  static void enableBackgroundKeepAlive() {}

  static void playChime() {}

  static Future<String> requestNotificationPermission() async {
    return 'unsupported';
  }

  static String getNotificationPermission() {
    return 'unsupported';
  }

  static void showNotification({
    required String title,
    required String body,
    String? notifId,
  }) {}

  static void unlockAudio() {}

  static void requestWakeLock() {}
}
