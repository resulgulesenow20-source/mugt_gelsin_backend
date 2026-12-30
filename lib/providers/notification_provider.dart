import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/alert_service.dart';

class NotificationProvider extends ChangeNotifier {
  static const String _kLastReadTimeKey = 'last_read_notification_timestamp';
  
  int _unreadCount = 0;
  int get unreadCount => _unreadCount;
  bool get hasUnread => _unreadCount > 0;

  final GlobalKey<ScaffoldMessengerState>? _messengerKey;
  StreamSubscription<QuerySnapshot>? _subscription;
  StreamSubscription<User?>? _authSub;
  int? _lastReadTime;
  bool _initialLoadDone = false;
  final Map<String, int> _knownNotificationTimestamps = {};
  List<QueryDocumentSnapshot> _latestDocs = [];
  String? _currentUid;
  String? _currentPhone;
  String _selectedLang = 'TM';

  static String _digitsOnly(String raw) => raw.replaceAll(RegExp(r'[^0-9]'), '');

  /// Checks recipient matching regardless of whether the notification type
  /// should appear inside the bell-icon inbox list.
  static bool matchesRecipient(
    Map<String, dynamic> data,
    String? currentUid, {
    String? currentPhone,
  }) {
    final targetUid = (data['targetUid'] ?? data['userId'] ?? '').toString().trim();
    final targetPhone = (data['targetPhone'] ?? '').toString().trim();
    if (targetUid.isEmpty && targetPhone.isEmpty) return true;

    final uid = (currentUid ?? '').trim();
    if (uid.isNotEmpty && targetUid.isNotEmpty && targetUid == uid) {
      return true;
    }

    final cleanTargetPhone = _digitsOnly(targetPhone);
    final cleanCurrentPhone = _digitsOnly(currentPhone ?? '');
    if (cleanTargetPhone.isNotEmpty && cleanCurrentPhone.isNotEmpty) {
      if (cleanTargetPhone == cleanCurrentPhone ||
          cleanTargetPhone.endsWith(cleanCurrentPhone) ||
          cleanCurrentPhone.endsWith(cleanTargetPhone)) {
        return true;
      }
    }

    // Fallback: match user_<digits> UID format against phone
    if (uid.isNotEmpty && cleanTargetPhone.isNotEmpty && _digitsOnly(uid).endsWith(cleanTargetPhone)) {
      return true;
    }
    if (cleanCurrentPhone.isNotEmpty && targetUid.isNotEmpty && _digitsOnly(targetUid).endsWith(cleanCurrentPhone)) {
      return true;
    }

    return false;
  }

  /// Returns true if a notification document is either global (no targetUid/userId/targetPhone)
  /// or specifically targeted to [currentUid] / [currentPhone].
  static bool isForUser(
    Map<String, dynamic> data,
    String? currentUid, {
    String? currentPhone,
  }) {
    // Yorum / cevap bildirimleri zil ikonuna düşmesin (sadece sipariş takip / Sargytlarym ekranında görünsün)
    final type = (data['type'] ?? '').toString();
    if (type == 'review_reply' || type == 'review_submitted') {
      return false;
    }

    return matchesRecipient(data, currentUid, currentPhone: currentPhone);
  }

  NotificationProvider({GlobalKey<ScaffoldMessengerState>? messengerKey})
      : _messengerKey = messengerKey {
    _init();
  }

  void syncUser(String? uid, {String? phone}) {
    final cleanUid = (uid ?? '').trim();
    final effective = cleanUid.isNotEmpty
        ? cleanUid
        : (FirebaseAuth.instance.currentUser?.uid ?? '');
    final cleanPhone = (phone ?? '').trim();
    final nextUid = effective.isNotEmpty ? effective : null;
    final nextPhone = cleanPhone.isNotEmpty ? cleanPhone : _currentPhone;
    if (_currentUid != nextUid || _currentPhone != nextPhone) {
      _currentUid = nextUid;
      _currentPhone = nextPhone;
      _calculateUnread(_latestDocs);
    }
  }

  Future<void> _init() async {
    try {
      AlertService.enableBackgroundKeepAlive();

      final prefs = await SharedPreferences.getInstance();
      _lastReadTime = prefs.getInt(_kLastReadTimeKey);
      _selectedLang = prefs.getString('selected_lang') ?? 'TM';
      final savedUid = prefs.getString('saved_uid');
      final savedPhone = prefs.getString('saved_phone');
      _currentUid = FirebaseAuth.instance.currentUser?.uid ??
          ((savedUid != null && savedUid.trim().isNotEmpty) ? savedUid.trim() : null);
      if (savedPhone != null && savedPhone.trim().isNotEmpty) {
        _currentPhone = savedPhone.trim();
      }

      _authSub = FirebaseAuth.instance.authStateChanges().listen((User? user) async {
        if (user != null) {
          _currentUid = user.uid;
          if (user.phoneNumber != null && user.phoneNumber!.trim().isNotEmpty) {
            _currentPhone = user.phoneNumber!.trim();
          }
        } else {
          final p = await SharedPreferences.getInstance();
          final sUid = p.getString('saved_uid');
          final sPhone = p.getString('saved_phone');
          _currentUid = (sUid != null && sUid.trim().isNotEmpty) ? sUid.trim() : null;
          _currentPhone = (sPhone != null && sPhone.trim().isNotEmpty) ? sPhone.trim() : null;
        }
        _calculateUnread(_latestDocs);
      });

      // Listen to Firestore notifications collection without orderBy so pending serverTimestamp writes arrive immediately
      _subscription = FirebaseFirestore.instance
          .collection('notifications')
          .limit(150)
          .snapshots()
          .listen((snapshot) {
        _handleSnapshot(snapshot);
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

  int _extractMillis(Map<String, dynamic> data) {
    final ts = data['timestamp'] as Timestamp?;
    return ts?.millisecondsSinceEpoch ?? 0;
  }

  String _localizedTitle(Map<String, dynamic> data) {
    if (_selectedLang == 'RU') {
      final ru = data['titleRu']?.toString().trim() ?? '';
      if (ru.isNotEmpty) return ru;
    } else if (_selectedLang == 'TR') {
      final tr = data['titleTr']?.toString().trim() ?? '';
      if (tr.isNotEmpty) return tr;
    }
    return data['title']?.toString() ?? '🔔 Gelsin';
  }

  String _localizedBody(Map<String, dynamic> data) {
    if (_selectedLang == 'RU') {
      final ru = data['bodyRu']?.toString().trim() ?? '';
      if (ru.isNotEmpty) return ru;
    } else if (_selectedLang == 'TR') {
      final tr = data['bodyTr']?.toString().trim() ?? '';
      if (tr.isNotEmpty) return tr;
    }
    return data['body']?.toString() ?? 'Täze bildiriş geldi!';
  }

  void _showInAppBanner(String title, String body, {bool isReviewReply = false}) {
    final messenger = _messengerKey?.currentState;
    if (messenger == null) return;
    try {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            backgroundColor: const Color(0xFF4B1BBF),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            duration: const Duration(seconds: 4),
            content: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD500).withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isReviewReply ? Icons.reply_rounded : Icons.notifications_active_rounded,
                    color: const Color(0xFFFFD500),
                    size: 19,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.nunito(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 13.5,
                        ),
                      ),
                      if (body.trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.nunito(
                            color: Colors.white.withValues(alpha: 0.92),
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
    } catch (_) {}
  }

  Future<void> _handleSnapshot(QuerySnapshot snapshot) async {
    _latestDocs = snapshot.docs;
    try {
      final prefs = await SharedPreferences.getInstance();
      _selectedLang = prefs.getString('selected_lang') ?? _selectedLang;
      if (_currentUid == null || _currentUid!.isEmpty) {
        final sUid = prefs.getString('saved_uid');
        _currentUid = FirebaseAuth.instance.currentUser?.uid ??
            ((sUid != null && sUid.trim().isNotEmpty) ? sUid.trim() : null);
      }
      if (_currentPhone == null || _currentPhone!.isEmpty) {
        final sPhone = prefs.getString('saved_phone');
        if (sPhone != null && sPhone.trim().isNotEmpty) {
          _currentPhone = sPhone.trim();
        }
      }
    } catch (_) {}

    if (!_initialLoadDone) {
      _initialLoadDone = true;
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>? ?? {};
        _knownNotificationTimestamps[doc.id] = _extractMillis(data);
      }
      _calculateUnread(snapshot.docs);
      return;
    }

    Map<String, dynamic>? alertData;
    String? alertId;
    Map<String, dynamic>? reviewReplyAlertData;

    bool shouldTriggerReviewReplyAlert(Map<String, dynamic> data) {
      return (data['type'] ?? '').toString() == 'review_reply' &&
          matchesRecipient(data, _currentUid, currentPhone: _currentPhone);
    }

    // 1. Check docChanges (new or updated timestamp)
    for (var change in snapshot.docChanges) {
      if (change.type == DocumentChangeType.removed) continue;
      final data = change.doc.data() as Map<String, dynamic>? ?? {};
      final tsMillis = _extractMillis(data);
      final prevMillis = _knownNotificationTimestamps[change.doc.id];
      final isNewOrUpdated = prevMillis == null || (tsMillis > 0 && tsMillis > prevMillis);
      _knownNotificationTimestamps[change.doc.id] = tsMillis > 0 ? tsMillis : (prevMillis ?? 0);

      if (isNewOrUpdated && isForUser(data, _currentUid, currentPhone: _currentPhone)) {
        alertData = data;
        alertId = change.doc.id;
        break;
      } else if (isNewOrUpdated && reviewReplyAlertData == null && shouldTriggerReviewReplyAlert(data)) {
        reviewReplyAlertData = data;
      }
    }

    // 2. Fallback check all docs in snapshot
    if (alertData == null) {
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>? ?? {};
        final tsMillis = _extractMillis(data);
        final prevMillis = _knownNotificationTimestamps[doc.id];
        final isNewOrUpdated = prevMillis == null || (tsMillis > 0 && tsMillis > prevMillis);
        _knownNotificationTimestamps[doc.id] = tsMillis > 0 ? tsMillis : (prevMillis ?? 0);

        if (isNewOrUpdated && isForUser(data, _currentUid, currentPhone: _currentPhone)) {
          alertData = data;
          alertId = doc.id;
          break;
        } else if (isNewOrUpdated && reviewReplyAlertData == null && shouldTriggerReviewReplyAlert(data)) {
          reviewReplyAlertData = data;
        }
      }
    }

    if (alertData != null) {
      final title = _localizedTitle(alertData);
      final body = _localizedBody(alertData);
      debugPrint("🔔 New Notification Received! Showing in-app & system alert: $title");
      _showInAppBanner(title, body);
      AlertService.playChime();
      AlertService.showNotification(
        title: title,
        body: body,
        notifId: alertId,
      );
    } else if (reviewReplyAlertData != null) {
      final title = _localizedTitle(reviewReplyAlertData);
      final body = _localizedBody(reviewReplyAlertData);
      debugPrint("💬 Review reply received! Playing short review chime: $title");
      _showInAppBanner(title, body, isReviewReply: true);
      AlertService.playReviewReplyChime();
    }

    _calculateUnread(snapshot.docs);
  }

  void _calculateUnread(List<QueryDocumentSnapshot> docs) {
    final visibleDocs = docs.where((doc) {
      final data = doc.data() as Map<String, dynamic>? ?? {};
      return isForUser(data, _currentUid, currentPhone: _currentPhone);
    }).toList();

    if (_lastReadTime == null) {
      // User has never opened notifications yet
      _unreadCount = visibleDocs.length;
    } else {
      int count = 0;
      for (var doc in visibleDocs) {
        final data = doc.data() as Map<String, dynamic>?;
        final timestamp = data?['timestamp'] as Timestamp?;
        final tsMs = timestamp?.millisecondsSinceEpoch ??
            (doc.metadata.hasPendingWrites ? DateTime.now().millisecondsSinceEpoch : 0);
        if (tsMs > _lastReadTime!) {
          count++;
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
    _authSub?.cancel();
    super.dispose();
  }
}
