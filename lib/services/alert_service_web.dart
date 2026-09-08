import 'dart:js_interop';

@JS('playCustomerChime')
external void _jsPlayCustomerChime();

@JS('requestNotificationPermission')
external JSPromise<JSString>? _jsRequestNotificationPermission();

@JS('getNotificationPermission')
external JSString? _jsGetNotificationPermission();

@JS('showCustomerNotification')
external void _jsShowCustomerNotification(JSString title, JSString body, JSString notifId);

@JS('unlockAudio')
external void _jsUnlockAudio();

@JS('requestWakeLock')
external void _jsRequestWakeLock();

@JS('enableBackgroundKeepAlive')
external void _jsEnableBackgroundKeepAlive();

class AlertServicePlatform {
  static void enableBackgroundKeepAlive() {
    try {
      _jsEnableBackgroundKeepAlive();
    } catch (_) {}
  }
  static void playChime() {
    try {
      _jsPlayCustomerChime();
    } catch (_) {}
  }

  static Future<String> requestNotificationPermission() async {
    try {
      final promise = _jsRequestNotificationPermission();
      if (promise != null) {
        final result = await promise.toDart;
        return result.toDart;
      }
    } catch (_) {}
    return 'default';
  }

  static String getNotificationPermission() {
    try {
      final res = _jsGetNotificationPermission();
      return res?.toDart ?? 'default';
    } catch (_) {
      return 'default';
    }
  }

  static void showNotification({
    required String title,
    required String body,
    String? notifId,
  }) {
    try {
      _jsShowCustomerNotification(title.toJS, body.toJS, (notifId ?? '').toJS);
    } catch (_) {}
  }

  static void unlockAudio() {
    try {
      _jsUnlockAudio();
    } catch (_) {}
  }

  static void requestWakeLock() {
    try {
      _jsRequestWakeLock();
    } catch (_) {}
  }
}
