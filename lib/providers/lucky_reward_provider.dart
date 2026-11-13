import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LuckyReward {
  final String id;
  final String type; // 'coupon_100', 'pepsi', 'coupon_20', 'free_delivery', 'balance_10'
  final String titleTm;
  final String titleRu;
  final String descriptionTm;
  final String descriptionRu;
  final double discountAmount;
  final DateTime wonAt;
  final DateTime expiresAt;
  bool isUsed;

  LuckyReward({
    required this.id,
    required this.type,
    required this.titleTm,
    required this.titleRu,
    required this.descriptionTm,
    required this.descriptionRu,
    required this.discountAmount,
    required this.wonAt,
    required this.expiresAt,
    this.isUsed = false,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  Duration get remainingDuration {
    final now = DateTime.now();
    if (now.isAfter(expiresAt)) return Duration.zero;
    return expiresAt.difference(now);
  }

  String get remainingFormatted {
    final duration = remainingDuration;
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return "$minutes:$seconds";
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'titleTm': titleTm,
    'titleRu': titleRu,
    'descriptionTm': descriptionTm,
    'descriptionRu': descriptionRu,
    'discountAmount': discountAmount,
    'wonAt': wonAt.toIso8601String(),
    'expiresAt': expiresAt.toIso8601String(),
    'isUsed': isUsed,
  };

  factory LuckyReward.fromJson(Map<String, dynamic> json) => LuckyReward(
    id: json['id'] ?? '',
    type: json['type'] ?? '',
    titleTm: json['titleTm'] ?? '',
    titleRu: json['titleRu'] ?? '',
    descriptionTm: json['descriptionTm'] ?? '',
    descriptionRu: json['descriptionRu'] ?? '',
    discountAmount: (json['discountAmount'] as num?)?.toDouble() ?? 0.0,
    wonAt: DateTime.tryParse(json['wonAt'] ?? '') ?? DateTime.now(),
    expiresAt: DateTime.tryParse(json['expiresAt'] ?? '') ??
        DateTime.now().add(const Duration(minutes: 30)),
    isUsed: json['isUsed'] ?? false,
  );
}

class LuckyRewardProvider with ChangeNotifier {
  static const String _prefKey = 'active_lucky_reward';
  static const String _prefNextSpinKey = 'lucky_wheel_next_spin_time';

  LuckyReward? _reward;
  DateTime? _nextSpinTime;
  Timer? _countdownTimer;

  LuckyRewardProvider() {
    _loadFromPrefs();
  }

  LuckyReward? get reward {
    if (_reward != null && (_reward!.isExpired || _reward!.isUsed)) {
      _cleanUpReward();
      return null;
    }
    return _reward;
  }

  bool get hasActiveReward => reward != null;
  bool get isFreePepsi => reward?.type == 'pepsi';
  bool get isFreeDelivery => reward?.type == 'free_delivery';
  double get discountAmount => reward?.discountAmount ?? 0.0;
  String get remainingFormatted => reward?.remainingFormatted ?? "00:00";

  // --- 24-HOUR LUCKY WHEEL COOLDOWN ---
  DateTime? get nextSpinTime => _nextSpinTime;

  bool get canSpin {
    if (_nextSpinTime == null) return true;
    return DateTime.now().isAfter(_nextSpinTime!);
  }

  Duration get remainingSpinCooldown {
    if (_nextSpinTime == null) return Duration.zero;
    final now = DateTime.now();
    if (now.isAfter(_nextSpinTime!)) return Duration.zero;
    return _nextSpinTime!.difference(now);
  }

  String get remainingSpinFormatted {
    final duration = remainingSpinCooldown;
    if (duration <= Duration.zero) return "00:00:00";
    final hours = duration.inHours.toString().padLeft(2, '0');
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return "$hours:$minutes:$seconds";
  }

  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString(_prefKey);
      if (jsonStr != null) {
        final data = jsonDecode(jsonStr);
        final loaded = LuckyReward.fromJson(data);
        if (!loaded.isExpired && !loaded.isUsed) {
          _reward = loaded;
        } else {
          await prefs.remove(_prefKey);
        }
      }

      final nextSpinMs = prefs.getInt(_prefNextSpinKey);
      if (nextSpinMs != null) {
        final savedTime = DateTime.fromMillisecondsSinceEpoch(nextSpinMs);
        if (DateTime.now().isBefore(savedTime)) {
          _nextSpinTime = savedTime;
        } else {
          await prefs.remove(_prefNextSpinKey);
          _nextSpinTime = null;
        }
      }

      if (_reward != null || _nextSpinTime != null) {
        _startTimer();
      }
      notifyListeners();
    } catch (e) {
      debugPrint("LuckyRewardProvider yükleme hatası: $e");
    }
  }

  void _startTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      bool needNotify = false;

      if (_reward != null) {
        if (_reward!.isExpired || _reward!.isUsed) {
          _cleanUpReward();
          needNotify = true;
        } else {
          needNotify = true;
        }
      }

      if (_nextSpinTime != null) {
        if (DateTime.now().isAfter(_nextSpinTime!)) {
          _nextSpinTime = null;
          _clearNextSpinPref();
          needNotify = true;
        } else {
          needNotify = true;
        }
      }

      if (_reward == null && _nextSpinTime == null) {
        timer.cancel();
      }

      if (needNotify) {
        notifyListeners();
      }
    });
  }

  Future<void> recordSpin({int cooldownHours = 24}) async {
    final now = DateTime.now();
    _nextSpinTime = now.add(Duration(hours: cooldownHours));
    _startTimer();
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefNextSpinKey, _nextSpinTime!.millisecondsSinceEpoch);
    } catch (e) {
      debugPrint("LuckyRewardProvider recordSpin hatası: $e");
    }
  }

  Future<void> resetSpinCooldown() async {
    _nextSpinTime = null;
    notifyListeners();
    await _clearNextSpinPref();
  }

  Future<void> _clearNextSpinPref() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefNextSpinKey);
    } catch (_) {}
  }

  Future<void> claimReward({
    required String type,
    required String titleTm,
    required String titleRu,
    required String descriptionTm,
    required String descriptionRu,
    required double discountAmount,
    int durationMinutes = 30,
  }) async {
    final now = DateTime.now();
    final expiresAt = now.add(Duration(minutes: durationMinutes));

    _reward = LuckyReward(
      id: 'wheel_${now.millisecondsSinceEpoch}',
      type: type,
      titleTm: titleTm,
      titleRu: titleRu,
      descriptionTm: descriptionTm,
      descriptionRu: descriptionRu,
      discountAmount: discountAmount,
      wonAt: now,
      expiresAt: expiresAt,
      isUsed: false,
    );

    _startTimer();
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, jsonEncode(_reward!.toJson()));
    } catch (e) {
      debugPrint("LuckyRewardProvider kaydetme hatası: $e");
    }
  }

  Future<void> useReward() async {
    if (_reward != null) {
      _reward!.isUsed = true;
      _reward = null;
      notifyListeners();

      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_prefKey);
      } catch (e) {
        debugPrint("LuckyRewardProvider useReward hatası: $e");
      }
    }
  }

  Future<void> _cleanUpReward() async {
    _reward = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefKey);
    } catch (_) {}
  }


  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }
}
