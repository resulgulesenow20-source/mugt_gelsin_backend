import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationProvider extends ChangeNotifier {
  static const String _kLastReadTimeKey = 'last_read_notification_timestamp';
  
  int _unreadCount = 0;
  int get unreadCount => _unreadCount;
  bool get hasUnread => _unreadCount > 0;

  StreamSubscription<QuerySnapshot>? _subscription;
  int? _lastReadTime;

  NotificationProvider() {
    _init();
  }

  Future<void> _init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _lastReadTime = prefs.getInt(_kLastReadTimeKey);

      // Listen to Firestore notifications collection
      _subscription = FirebaseFirestore.instance
          .collection('notifications')
          .orderBy('timestamp', descending: true)
          .snapshots()
          .listen((snapshot) {
        _calculateUnread(snapshot.docs);
      }, onError: (e) {
        debugPrint("NotificationProvider Firestore error: $e");
        if (_lastReadTime == null) {
          _unreadCount = 3;
        } else {
          _unreadCount = 0;
        }
        notifyListeners();
      });
    } catch (e) {
      debugPrint("NotificationProvider init error: $e");
    }
  }

  void _calculateUnread(List<QueryDocumentSnapshot> docs) {
    if (_lastReadTime == null) {
      // User has never opened notifications yet
      _unreadCount = docs.isNotEmpty ? docs.length : 3;
    } else {
      int count = 0;
      for (var doc in docs) {
        final data = doc.data() as Map<String, dynamic>?;
        final timestamp = data?['timestamp'] as Timestamp?;
        if (timestamp != null) {
          if (timestamp.millisecondsSinceEpoch > _lastReadTime!) {
            count++;
          }
        }
      }
      _unreadCount = count;
    }
    notifyListeners();
  }

  Future<void> markAllAsRead() async {
    _unreadCount = 0;
    _lastReadTime = DateTime.now().millisecondsSinceEpoch;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kLastReadTimeKey, _lastReadTime!);
    } catch (e) {
      debugPrint("Error saving last read timestamp: $e");
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
