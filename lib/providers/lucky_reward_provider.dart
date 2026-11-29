import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LuckyReward {
  final String id;
  final String type; // 'coupon_100', 'coupon_20', 'balance_10', 'balance_2', 'balance_1', 'percentage_50', 'percentage_15', 'percentage_10', 'pepsi', 'free_delivery'
  final String titleTm;
  final String titleRu;
  final String descriptionTm;
  final String descriptionRu;
  final double discountAmount;
  final int percentage;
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
    this.percentage = 0,
    required this.wonAt,
    required this.expiresAt,
    this.isUsed = false,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  bool get isPercentage => percentage > 0 || type.startsWith('percentage_') || type.startsWith('discount_');

  int get percentageValue {
    if (percentage > 0) return percentage;
    if (type == 'percentage_15' || type == 'discount_15') return 15;
    if (type == 'percentage_50' || type == 'discount_50') return 50;
    if (type == 'percentage_10' || type == 'discount_10') return 10;
    return 0;
  }

  double calculateDiscount(double subtotal) {
    if (isPercentage) {
      final p = percentageValue;
      return double.parse((subtotal * (p / 100.0)).toStringAsFixed(2)).clamp(0.0, subtotal);
    }
    if (type == 'free_delivery' || type == 'pepsi') {
      return 0.0;
    }
    return discountAmount.clamp(0.0, subtotal);
  }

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
    'percentage': percentage,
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
    percentage: (json['percentage'] as num?)?.toInt() ?? 0,
    wonAt: DateTime.tryParse(json['wonAt'] ?? '') ?? DateTime.now(),
    expiresAt: DateTime.tryParse(json['expiresAt'] ?? '') ??
        DateTime.now().add(const Duration(minutes: 30)),
    isUsed: json['isUsed'] ?? false,
  );
}

class LuckyRewardProvider with ChangeNotifier {
  static const String _prefKey = 'active_lucky_reward';
  static const String _prefNextSpinKey = 'lucky_wheel_next_spin_time';
  static const String _prefResetTokenKey = 'lucky_wheel_last_reset_token';

  LuckyReward? _reward;
  DateTime? _nextSpinTime;
  Timer? _countdownTimer;
  StreamSubscription<DocumentSnapshot>? _wheelConfigSubscription;

  // Admin Paneli Senkronize Verileri
  Map<String, int> _dailyLimits = {};
  Map<String, int> _todayDistributed = {};
  Map<String, int> _userBonusSpins = {};
  Map<String, String> _userGuaranteedPrizes = {};
  int _defaultDailySpins = 1;
  bool _disableCooldown = false;

  LuckyRewardProvider() {
    _loadFromPrefs();
    _initFirestoreListener();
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
  bool get isPercentage => reward?.isPercentage ?? false;
  int get percentageValue => reward?.percentageValue ?? 0;
  double get discountAmount => reward?.discountAmount ?? 0.0;
  String get remainingFormatted => reward?.remainingFormatted ?? "00:00";

  double calculateDiscount(double subtotal) {
    if (reward == null) return 0.0;
    return reward!.calculateDiscount(subtotal);
  }

  // --- 24-HOUR LUCKY WHEEL COOLDOWN & VIP SPINS ---
  DateTime? get nextSpinTime => _disableCooldown ? null : _nextSpinTime;
  bool get disableCooldown => _disableCooldown;

  Map<String, int> get dailyLimits => _dailyLimits;
  Map<String, int> get todayDistributed => _todayDistributed;
  Map<String, int> get userBonusSpins => _userBonusSpins;
  Map<String, String> get userGuaranteedPrizes => _userGuaranteedPrizes;
  int get defaultDailySpins => _defaultDailySpins;

  String _normalizePhone(String? phone) {
    if (phone == null) return '';
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 8) {
      return digits.substring(digits.length - 8);
    }
    return digits;
  }

  // Kullanıcıya admin tarafından garanti edilmiş özel bir ödül var mı?
  String? getUserGuaranteedPrize(String? phone) {
    final userNorm = _normalizePhone(phone);
    for (final entry in _userGuaranteedPrizes.entries) {
      final keyLower = entry.key.toLowerCase();
      if (keyLower == 'all' || keyLower == 'test') {
        return entry.value;
      }
      if (userNorm.isNotEmpty && _normalizePhone(entry.key) == userNorm) {
        return entry.value;
      }
    }
    if (userNorm.isEmpty) {
      for (final entry in _userGuaranteedPrizes.entries) {
        if (_normalizePhone(entry.key) == '62752609') {
          return entry.value;
        }
      }
    }
    return null;
  }

  // Kullanıcının tanımlanmış ekstra çevirme hakkı var mı?
  int getUserBonusSpins(String? phone) {
    final userNorm = _normalizePhone(phone);

    for (final entry in _userBonusSpins.entries) {
      final keyLower = entry.key.toLowerCase();
      if (keyLower == 'all' || keyLower == 'test') {
        return entry.value;
      }
      if (userNorm.isNotEmpty && _normalizePhone(entry.key) == userNorm) {
        return entry.value;
      }
    }

    // Kullanıcı telefonu boş ise veya admin telefonu 62752609 ile eşleşiyorsa
    if (userNorm.isEmpty) {
      for (final entry in _userBonusSpins.entries) {
        if (_normalizePhone(entry.key) == '62752609') {
          return entry.value;
        }
      }
    }

    return 0;
  }

  dynamic _lastResetToken;

  // Kullanıcı çarkı çevirebilir mi?
  bool canUserSpin(String? phone) {
    if (_disableCooldown) return true; // Test modu açık ise bekleme süresi yok

    final bonus = getUserBonusSpins(phone);
    if (bonus > 0) return true; // Özel hak tanımlanmışsa anında çevirebilir

    if (_nextSpinTime == null) return true;
    return DateTime.now().isAfter(_nextSpinTime!);
  }

  bool get canSpin => canUserSpin(null);

  Future<void> resetCooldown() async {
    _nextSpinTime = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefNextSpinKey);
    } catch (_) {}
    notifyListeners();
  }

  // Belirli bir ödülün günlük kotası doldu mu?
  bool isPrizeAvailable(String type) {
    if (type == 'pass') return true;
    final limit = _dailyLimits[type];
    if (limit == null) return true; // Limit girilmemişse sınırsız
    final distributed = _todayDistributed[type] ?? 0;
    return distributed < limit;
  }

  Duration get remainingSpinCooldown {
    if (_disableCooldown || _nextSpinTime == null) return Duration.zero;
    final now = DateTime.now();
    if (now.isAfter(_nextSpinTime!)) return Duration.zero;
    return _nextSpinTime!.difference(now);
  }

  String get remainingSpinFormatted {
    if (_disableCooldown) return "00:00:00";
    final duration = remainingSpinCooldown;
    if (duration <= Duration.zero) return "00:00:00";
    final hours = duration.inHours.toString().padLeft(2, '0');
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return "$hours:$minutes:$seconds";
  }

  void _initFirestoreListener() {
    try {
      _wheelConfigSubscription?.cancel();
      _wheelConfigSubscription = FirebaseFirestore.instance
          .collection('SystemSettings')
          .doc('LuckyWheel')
          .snapshots()
          .listen((snapshot) {
        if (snapshot.exists && snapshot.data() != null) {
          final data = snapshot.data()!;

          _defaultDailySpins = (data['defaultDailySpins'] as num?)?.toInt() ?? 1;
          _disableCooldown = data['disableCooldown'] == true || data['testMode'] == true;

          final resetTokenRaw = data['resetCooldownTimestamp'] ?? data['globalResetCooldown'];
          final String? resetToken = resetTokenRaw?.toString();
          if (resetToken != null) {
            if (_lastResetToken == null) {
              // Uygulama ilk açıldığında mevcut token'ı hafızaya al, sıfırlama yapma!
              _lastResetToken = resetToken;
              SharedPreferences.getInstance().then((p) => p.setString(_prefResetTokenKey, resetToken));
            } else if (resetToken != _lastResetToken) {
              // Yalnızca Firestore'da token yeni bir değere güncellendiğinde sıfırla!
              _lastResetToken = resetToken;
              SharedPreferences.getInstance().then((p) => p.setString(_prefResetTokenKey, resetToken));
              resetCooldown();
            }
          }

          if (_disableCooldown) {
            _nextSpinTime = null;
          }

          if (data['dailyLimits'] is Map) {
            final raw = data['dailyLimits'] as Map;
            _dailyLimits = raw.map((k, v) => MapEntry(k.toString(), (v as num).toInt()));
          }

          if (data['todayDistributed'] is Map) {
            final raw = data['todayDistributed'] as Map;
            _todayDistributed = raw.map((k, v) => MapEntry(k.toString(), (v as num).toInt()));
          }

          if (data['userBonusSpins'] is Map) {
            final raw = data['userBonusSpins'] as Map;
            _userBonusSpins = raw.map((k, v) => MapEntry(k.toString(), (v as num).toInt()));
          }

          if (data['userGuaranteedPrizes'] is Map) {
            final raw = data['userGuaranteedPrizes'] as Map;
            _userGuaranteedPrizes = raw.map((k, v) => MapEntry(k.toString(), v.toString()));
          }

          notifyListeners();
        }
      }, onError: (e) {
        debugPrint("LuckyWheel firestore dinleme hatası: $e");
      });
    } catch (e) {
      debugPrint("Firestore listener başlatılamadı: $e");
    }
  }

  // Çevirme hakkını kullan ve Firestore'da kaydet
  Future<void> consumeSpin(String? phone, {required String wonPrizeType}) async {
    final bonus = getUserBonusSpins(phone);
    final userNorm = _normalizePhone(phone);

    if (bonus > 0) {
      // Eşleşen tüm anahtarları bul
      final matchingKeys = <String>[];
      for (final entry in _userBonusSpins.entries) {
        final keyLower = entry.key.toLowerCase();
        if (keyLower == 'all' || keyLower == 'test') {
          matchingKeys.add(entry.key);
        } else if (userNorm.isNotEmpty && _normalizePhone(entry.key) == userNorm) {
          matchingKeys.add(entry.key);
        } else if (userNorm.isEmpty && _normalizePhone(entry.key) == '62752609') {
          matchingKeys.add(entry.key);
        }
      }

      final Map<String, dynamic> updates = {};

      if (bonus < 999 && matchingKeys.isNotEmpty) {
        final newCount = (bonus - 1).clamp(0, 9999);
        for (final k in matchingKeys) {
          if (newCount <= 0) {
            updates['userBonusSpins.$k'] = FieldValue.delete();
          } else {
            updates['userBonusSpins.$k'] = newCount;
          }
        }
      }

      // Kullanılan garanti ödülü sil
      final matchingPrizeKeys = <String>[];
      for (final entry in _userGuaranteedPrizes.entries) {
        final keyLower = entry.key.toLowerCase();
        if (keyLower == 'all' || keyLower == 'test' || (userNorm.isNotEmpty && _normalizePhone(entry.key) == userNorm)) {
          matchingPrizeKeys.add(entry.key);
        } else if (userNorm.isEmpty && _normalizePhone(entry.key) == '62752609') {
          matchingPrizeKeys.add(entry.key);
        }
      }
      for (final k in matchingPrizeKeys) {
        updates['userGuaranteedPrizes.$k'] = FieldValue.delete();
      }

      if (updates.isNotEmpty) {
        try {
          await FirebaseFirestore.instance
              .collection('SystemSettings')
              .doc('LuckyWheel')
              .update(updates);
        } catch (e) {
          debugPrint("Bonus spin güncelleme hatası: $e");
        }
      }

      // Bonus kullanıldıktan sonra eğer başka bonus kalmadıysa 24 saatlik süreyi başlat
      if (bonus <= 1 && !_disableCooldown) {
        await recordSpin(cooldownHours: 24);
      }
    } else if (!_disableCooldown) {
      // Standart kullanıcı ve test modu kapalıysa: 24 saatlik süre başlat
      await recordSpin(cooldownHours: 24);
    }

    // Eğer hediye kazanıldıysa, günlük dağıtılan sayacını Firestore'da artır
    if (wonPrizeType != 'pass') {
      try {
        await FirebaseFirestore.instance
            .collection('SystemSettings')
            .doc('LuckyWheel')
            .update({
          'todayDistributed.$wonPrizeType': FieldValue.increment(1),
        });
      } catch (e) {
        debugPrint("todayDistributed artırma hatası: $e");
      }
    }
  }

  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _lastResetToken = prefs.getString(_prefResetTokenKey);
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
    int percentage = 0,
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
      percentage: percentage,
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
    _wheelConfigSubscription?.cancel();
    _countdownTimer?.cancel();
    super.dispose();
  }
}
