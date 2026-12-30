import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/analytics_service.dart';

class AuthProvider with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? _user;
  Map<String, dynamic>? _userData;
  final bool _isAutoLoggingIn = false;
  bool _isInitialized = false;
  bool _hasPersistedLogin = false;
  String? _savedUserId;
  String? _savedPhone;
  String? _savedName;
  String? _verificationId;
  final GlobalKey<ScaffoldMessengerState>? _messengerKey;
  GlobalKey<ScaffoldMessengerState>? get messengerKey => _messengerKey;
  StreamSubscription<DocumentSnapshot>? _userDataSubscription;

  User? get user => _user;
  Map<String, dynamic>? get userData => _userData;
  String? get userId => _user?.uid ?? _savedUserId;
  
  double get walletBalance {
    if (_userData == null || !_userData!.containsKey('walletBalance')) return 0.0;
    return double.tryParse(_userData!['walletBalance'].toString()) ?? 0.0;
  }

  bool get isLoggedIn => _user != null || (_hasPersistedLogin && _savedUserId != null);
  bool get isAutoLoggingIn => _isAutoLoggingIn;
  bool get isInitialized => _isInitialized;
  bool get hasPersistedLogin => _hasPersistedLogin;

  String? get savedPhone => _savedPhone;
  String? get phone {
    final p = _userData?['phoneNumber'] ?? _userData?['phone'] ?? _savedPhone ?? _user?.phoneNumber;
    return p?.toString();
  }

  bool get isAdmin {
    if (_userData == null) return false;
    final role = _userData!['role']?.toString().toLowerCase();
    final isAdminFlag = _userData!['isAdmin'] == true;
    final p = phone ?? '';
    return role == 'admin' || isAdminFlag || p.contains('62752609');
  }

  AuthProvider([this._messengerKey]) {
    _init();
  }

  Future<String> ensureUserIdentified(String phone, String name) async {
    if (userId != null && userId!.isNotEmpty) {
      if (_userDataSubscription == null) {
        _listenToUserData(userId!);
      }
      return userId!;
    }
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final newUid = cleanPhone.isNotEmpty ? "user_$cleanPhone" : "user_${DateTime.now().millisecondsSinceEpoch}";
    _savedUserId = newUid;
    _savedPhone = phone;
    _savedName = name;
    _hasPersistedLogin = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('saved_uid', newUid);
      await prefs.setString('saved_phone', phone);
      await prefs.setString('saved_name', name);
      await prefs.setBool('isLoggedIn', true);
    } catch (_) {}
    _listenToUserData(newUid);
    unawaited(AnalyticsService.syncUserToInstallRecord());
    notifyListeners();
    return newUid;
  }

  void _listenToUserData(String uid) {
    _userDataSubscription?.cancel();
    _userDataSubscription = _firestore
        .collection('users')
        .doc(uid)
        .snapshots()
        .listen((doc) async {
      if (doc.exists) {
        _userData = doc.data();
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('saved_user_data', jsonEncode(_userData));
          final p = (_userData?['phone'] ?? _userData?['phoneNumber'] ?? '').toString().trim();
          final n = (_userData?['name'] ?? '').toString().trim();
          if (p.isNotEmpty) await prefs.setString('saved_phone', p);
          if (n.isNotEmpty) await prefs.setString('saved_name', n);
        } catch (_) {}
        unawaited(AnalyticsService.syncUserToInstallRecord());
        notifyListeners();
      }
    }, onError: (error) {
      debugPrint("Kullanıcı verisi dinleme hatası: $error");
    });
  }

  void _cancelUserDataSubscription() {
    _userDataSubscription?.cancel();
    _userDataSubscription = null;
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    _hasPersistedLogin = prefs.getBool('isLoggedIn') ?? false;
    _savedUserId = prefs.getString('saved_uid');
    _savedPhone = prefs.getString('saved_phone');
    _savedName = prefs.getString('saved_name');
    final savedDataStr = prefs.getString('saved_user_data');
    if (savedDataStr != null && savedDataStr.isNotEmpty) {
      try {
        _userData = jsonDecode(savedDataStr);
      } catch (_) {}
    }

    if (_hasPersistedLogin && _savedUserId != null && _userData == null) {
      _userData = {
        'uid': _savedUserId,
        'phone': _savedPhone ?? '',
        'name': _savedName ?? 'Kullanıcı',
      };
    }

    try {
      await _auth.setPersistence(Persistence.LOCAL);
    } catch (e) {
      debugPrint("Persistence desteklenmiyor veya zaten ayarlı: $e");
    }
    
    // 1. Durum değişikliklerini dinle
    _auth.authStateChanges().listen((User? user) async {
      _user = user;
      if (user == null) {
        if (!_hasPersistedLogin) {
          _userData = null;
          _cancelUserDataSubscription();
        }
      } else {
        _savedUserId = user.uid;
        _hasPersistedLogin = true;
        await prefs.setString('saved_uid', user.uid);
        await prefs.setBool('isLoggedIn', true);
        if (user.phoneNumber != null && user.phoneNumber!.isNotEmpty) {
          await prefs.setString('saved_phone', user.phoneNumber!);
        }
        _listenToUserData(user.uid);
      }
      
      if (_isInitialized) {
        notifyListeners();
      }
    });

    // 2. Firebase currentUser kontrolü
    _user = _auth.currentUser;
    if (_user != null) {
      _savedUserId = _user!.uid;
      _hasPersistedLogin = true;
      await prefs.setString('saved_uid', _user!.uid);
      await prefs.setBool('isLoggedIn', true);
      _listenToUserData(_user!.uid);
    } else if (_savedUserId != null) {
      _listenToUserData(_savedUserId!);
    }

    // 3. UI'a uygulamanın hazır olduğunu bildir
    _isInitialized = true;
    notifyListeners();
  }

  int? _resendToken;

  String _getFriendlyAuthError(FirebaseAuthException e) {
    final msg = (e.message ?? '').toLowerCase();
    if (msg.contains('recaptcha') ||
        msg.contains('dependencies') ||
        e.code == 'internal-error' ||
        e.code == 'web-context-cancelled') {
      return 'SMS doğrulama ulgamyna birikmek başartmady (reCAPTCHA). Internediňizi ýa-da VPN-i barlap gaýtadan synanyşyň.';
    }
    switch (e.code) {
      case 'session-expired':
        return 'SMS kodyň möhleti gutardy. "Kody gaýtadan iber" düwmesine basyp täze kod alyň.';
      case 'invalid-verification-code':
        return 'Girizilen SMS kody nädogry. Kody barlap gaýtadan giriziň.';
      case 'invalid-verification-id':
        return 'Doğrulama sessiýasy nädogry. Kody gaýtadan iberiň.';
      case 'too-many-requests':
        return 'Gaty köp synanyşyk edildi. Az salym garaşyp, soňra synanyşyň.';
      case 'quota-exceeded':
        return 'SMS limiti doldu. Az salymdan soň synanyşyň.';
      case 'network-request-failed':
        return 'Internet birikmesi ýalňyşlygy. Internediňizi barlaň.';
      default:
        return e.message ?? 'Doğrulama ýalňyşlygy ýüze çykdy.';
    }
  }

  // --- REAL PHONE AUTHENTICATION ---

  static const String _adminTestDigits = '62752609';
  static const String _reviewDemoDigits = '65000111';

  bool _isBypassTestPhone(String phoneNumber) {
    return phoneNumber.contains(_adminTestDigits) ||
        phoneNumber.contains(_reviewDemoDigits);
  }

  String _verificationIdForPhone(String phoneNumber) {
    return phoneNumber.contains(_reviewDemoDigits)
        ? "test_demo_verification_id"
        : "test_verification_id";
  }

  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required Function(String code) onCodeSent,
    required Function(String error) onError,
    bool forPhoneUpdate = false,
  }) async {
    // 🧪 TEST NUMARALARI İÇİN ANINDA DOĞRULAMA (SMS ve Web reCAPTCHA gerektirmez)
    if (_isBypassTestPhone(phoneNumber)) {
      _verificationId = _verificationIdForPhone(phoneNumber);
      onCodeSent(_verificationId!);
      return;
    }

    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        timeout: const Duration(seconds: 120),
        forceResendingToken: _resendToken,
        verificationCompleted: (PhoneAuthCredential credential) async {
          try {
            if (forPhoneUpdate) {
              final current = _auth.currentUser;
              if (current != null && !current.isAnonymous) {
                await current.updatePhoneNumber(credential);
                await updateUserData({'phone': phoneNumber, 'phoneNumber': phoneNumber});
              }
            } else {
              await _auth.signInWithCredential(credential);
              notifyListeners();
            }
          } catch (e) {
            debugPrint("Auto verification error: $e");
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          debugPrint("verifyPhoneNumber verificationFailed: ${e.code} - ${e.message}");
          if (_isBypassTestPhone(phoneNumber)) {
            _verificationId = _verificationIdForPhone(phoneNumber);
            onCodeSent(_verificationId!);
            return;
          }
          onError(_getFriendlyAuthError(e));
        },
        codeSent: (String verificationId, int? resendToken) {
          _verificationId = verificationId;
          _resendToken = resendToken;
          onCodeSent(verificationId);
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
      );
    } catch (e) {
      debugPrint("verifyPhoneNumber exception: $e");
      if (_isBypassTestPhone(phoneNumber)) {
        _verificationId = _verificationIdForPhone(phoneNumber);
        onCodeSent(_verificationId!);
        return;
      }
      if (e is FirebaseAuthException) {
        onError(_getFriendlyAuthError(e));
        return;
      }
      final errStr = e.toString().toLowerCase();
      if (errStr.contains('recaptcha') || errStr.contains('dependencies')) {
        onError('SMS doğrulama ulgamyna birikmek başartmady (reCAPTCHA). Internediňizi ýa-da VPN-i barlap gaýtadan synanyşyň.');
        return;
      }
      onError(e.toString());
    }
  }

  Future<void> signInWithOTP(String smsCode, {String? name, String? referralCode}) async {
    if (_verificationId == null) throw "Doğrulama kimligi tapylmady. Kody gaýtadan iberiň.";

    final bool isAdminTest = _verificationId == "test_verification_id";
    final bool isReviewDemo = _verificationId == "test_demo_verification_id";

    if ((isAdminTest || isReviewDemo) && smsCode == "121212") {
      final String testPhone = isReviewDemo ? '+99365000111' : '+99362752609';
      final String defaultName = isReviewDemo ? 'Demo User' : 'Resul';
      UserCredential userCredential;
      try {
        userCredential = await _auth.signInAnonymously();
      } catch (e) {
        debugPrint("Test signInAnonymously fallback: $e");
        _savedUserId = isReviewDemo ? "demo_65000111" : "admin_62752609";
        _savedPhone = testPhone;
        _savedName = name ?? defaultName;
        _userData = {
          'uid': _savedUserId,
          'phone': testPhone,
          'name': name ?? defaultName,
          'role': isReviewDemo ? 'user' : 'admin',
          'isAdmin': !isReviewDemo,
        };
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('saved_uid', _savedUserId!);
        await prefs.setString('saved_phone', testPhone);
        await prefs.setString('saved_name', _savedName!);
        await prefs.setBool('isLoggedIn', true);
        await prefs.setString('saved_user_data', jsonEncode(_userData));
        _hasPersistedLogin = true;
        notifyListeners();
        return;
      }

      final user = userCredential.user!;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('saved_uid', user.uid);
      await prefs.setString('saved_phone', testPhone);
      await prefs.setString('saved_name', name ?? defaultName);
      await prefs.setBool('isLoggedIn', true);
      _savedUserId = user.uid;
      _savedPhone = testPhone;
      _savedName = name ?? defaultName;
      _hasPersistedLogin = true;
      await _saveUserToFirestore(user, name: name ?? defaultName, referralCode: referralCode);
      await _fetchUserData(user.uid);
      notifyListeners();
      return;
    }

    try {
      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: smsCode,
      );

      UserCredential userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user!;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('saved_uid', user.uid);
      if (user.phoneNumber != null) await prefs.setString('saved_phone', user.phoneNumber!);
      if (name != null) await prefs.setString('saved_name', name);
      await prefs.setBool('isLoggedIn', true);
      _savedUserId = user.uid;
      _hasPersistedLogin = true;
      
      await _saveUserToFirestore(user, name: name, referralCode: referralCode);
      await _fetchUserData(user.uid);
    } on FirebaseAuthException catch (e) {
      debugPrint("signInWithOTP FirebaseAuthException: ${e.code} - ${e.message}");
      throw _getFriendlyAuthError(e);
    }
  }

  Future<void> _saveUserToFirestore(User user, {String? name, String? referralCode}) async {
    try {
      debugPrint("Auth Service: Firestore'a kullanıcı kaydediliyor/güncelleniyor.");
      
      final userDoc = _firestore.collection('users').doc(user.uid);
      
      // Get the document (but catch timeout so it doesn't break the silent backend task)
      try {
        final doc = await userDoc.get().timeout(const Duration(seconds: 8));
        
        if (!doc.exists) {
          final Map<String, dynamic> newUserData = {
            'name': name ?? 'Kullanıcı',
            'phone': (user.phoneNumber != null && user.phoneNumber!.isNotEmpty)
                ? user.phoneNumber!
                : (_savedPhone ?? '+99362752609'),
            'email': user.email ?? '',
            'uid': user.uid,
            'createdAt': FieldValue.serverTimestamp(),
            'status': 'active',
            'lastLogin': FieldValue.serverTimestamp(),
            'balance': 0.0,
            'points': 0,
          };
          if (referralCode != null && referralCode.trim().isNotEmpty) {
            newUserData['referredByCode'] = referralCode.trim().toUpperCase();
          }
          await userDoc.set(newUserData).timeout(const Duration(seconds: 3));
        } else {
          Map<String, dynamic> updates = {'lastLogin': FieldValue.serverTimestamp()};
          if (name != null) updates['name'] = name;
          await userDoc.update(updates).timeout(const Duration(seconds: 3));
        }
      } catch (e) {
        // Eğer Get işlemi timeout yemişse (örneğin Emulator kaynaklı gRPC bağlantı sorunu),
        // Mevcut kullanıcının puan/bakiye gibi önemli verilerini sıfırlamamak için 
        // balance ve points alanlarını buradan kaldırıyoruz (sadece merge ile temel alanları güncelliyoruz).
        Map<String, dynamic> offlineData = {
          'phone': user.phoneNumber ?? '',
          'uid': user.uid,
          'lastLogin': FieldValue.serverTimestamp(),
        };
        if (name != null) offlineData['name'] = name;
        await userDoc.set(offlineData, SetOptions(merge: true)).timeout(const Duration(seconds: 3));
      }
    } catch (e) {
      debugPrint("!!!!!!!! FIRESTORE KAYIT HATASI !!!!!!!!: $e");
    }
  }



  // Kullanıcı verilerini Firestore'dan çek
  Future<void> _fetchUserData(String uid) async {
    try {
      // Ağı beklemek yerine varsa önbellekten de hızlıca alabilmesi için timeout koyuyoruz
      final DocumentSnapshot doc = await _firestore.collection('users').doc(uid).get().timeout(const Duration(seconds: 5));
      if (doc.exists) {
        _userData = doc.data() as Map<String, dynamic>;
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Kullanıcı verisi çekme hatası (veya Timeout): $e");
    }
  }

  // Kullanıcı verilerini güncelle (isim, e-posta, telefon vb.)
  Future<void> updateUserData(Map<String, dynamic> data) async {
    final String? targetUid = userId;
    if (targetUid == null || targetUid.trim().isEmpty) {
      throw 'Hasap tapylmady. Gaýtadan giriş ediň.';
    }

    final Map<String, dynamic> firestorePayload = Map<String, dynamic>.from(data)
      ..['uid'] = targetUid
      ..['updatedAt'] = FieldValue.serverTimestamp();

    try {
      await _firestore
          .collection('users')
          .doc(targetUid)
          .set(firestorePayload, SetOptions(merge: true))
          .timeout(const Duration(seconds: 6));
    } on TimeoutException {
      debugPrint("updateUserData Firestore zaman aşımı (yerel önbelleğe kaydedildi).");
    }

    // Yerel durum ve SharedPreferences'ı anında güncelle
    _userData = {
      ...(_userData ?? {}),
      ...data,
      'uid': targetUid,
    };

    if (data.containsKey('name')) {
      final newName = (data['name'] ?? '').toString().trim();
      _savedName = newName;
      if (_auth.currentUser != null && newName.isNotEmpty) {
        unawaited(_auth.currentUser!.updateDisplayName(newName).catchError((_) {}));
      }
    }
    if (data.containsKey('phone') || data.containsKey('phoneNumber')) {
      final newPhone = (data['phone'] ?? data['phoneNumber'] ?? '').toString().trim();
      if (newPhone.isNotEmpty) {
        _savedPhone = newPhone;
      }
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      if (_savedName != null) {
        await prefs.setString('saved_name', _savedName!);
      }
      if (_savedPhone != null && _savedPhone!.isNotEmpty) {
        await prefs.setString('saved_phone', _savedPhone!);
      }
      final safeCache = <String, dynamic>{};
      _userData?.forEach((k, v) {
        if (v is String || v is num || v is bool || v == null) {
          safeCache[k] = v;
        }
      });
      await prefs.setString('saved_user_data', jsonEncode(safeCache));
    } catch (e) {
      debugPrint("updateUserData SharedPreferences uyarısı: $e");
    }

    notifyListeners();
  }

  /// Telefon numarasını SMS doğrulama kodu (OTP) ile güvenli şekilde değiştirir.
  Future<void> confirmPhoneChangeWithOTP({
    required String newPhone,
    required String smsCode,
  }) async {
    final normalizedPhone = newPhone.trim().startsWith('+')
        ? newPhone.trim()
        : '+${newPhone.trim()}';
    final code = smsCode.trim();

    if (_verificationId == null) {
      throw 'Doğrulama sessiýasy tapylmady. Kody gaýtadan iberiň.';
    }
    if (code.length < 6) {
      throw '6 belgili SMS kodyny doly giriziň.';
    }

    final bool isAdminTest = _verificationId == 'test_verification_id';
    final bool isReviewDemo = _verificationId == 'test_demo_verification_id';

    if (isAdminTest || isReviewDemo) {
      if (code != '121212') {
        throw 'Girizilen SMS kody nädogry. Kody barlap gaýtadan giriziň.';
      }
      await updateUserData({
        'phone': normalizedPhone,
        'phoneNumber': normalizedPhone,
      });
      return;
    }

    try {
      final PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: code,
      );

      final User? current = _auth.currentUser;
      if (current != null && !current.isAnonymous) {
        await current.updatePhoneNumber(credential);
      } else if (current != null && current.isAnonymous) {
        try {
          await current.linkWithCredential(credential);
        } on FirebaseAuthException catch (e) {
          if (e.code == 'provider-already-linked') {
            await current.updatePhoneNumber(credential);
          } else {
            rethrow;
          }
        }
      } else {
        // Eski saved_uid oturumu: OTP kodunu Firebase Auth ile doğrula ve mevcut profili koru
        final prevUid = _savedUserId;
        final prevProfile = Map<String, dynamic>.from(_userData ?? {});
        final credResult = await _auth.signInWithCredential(credential);
        final authedUser = credResult.user;
        if (authedUser != null) {
          if (prevUid != null && prevUid.isNotEmpty && prevUid != authedUser.uid && prevProfile.isNotEmpty) {
            final cleanCopy = <String, dynamic>{};
            prevProfile.forEach((k, v) {
              if (k != 'uid' && k != 'phone' && k != 'phoneNumber') {
                cleanCopy[k] = v;
              }
            });
            await _firestore.collection('users').doc(authedUser.uid).set(cleanCopy, SetOptions(merge: true));
          }
          _user = authedUser;
          _savedUserId = authedUser.uid;
          _hasPersistedLogin = true;
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('saved_uid', authedUser.uid);
          _listenToUserData(authedUser.uid);
        }
      }

      await updateUserData({
        'phone': normalizedPhone,
        'phoneNumber': normalizedPhone,
      });
    } on FirebaseAuthException catch (e) {
      debugPrint("confirmPhoneChangeWithOTP FirebaseAuthException: ${e.code} - ${e.message}");
      if (e.code == 'credential-already-in-use' || e.code == 'account-exists-with-different-credential') {
        throw 'Bu telefon belgisi eýýäm başga bir hasapda ulanylýar.';
      }
      if (e.code == 'requires-recent-login') {
        throw 'Howpsuzlyk üçin hasapdan çykyp täzeden giriň we täzeden synanyşyň.';
      }
      throw _getFriendlyAuthError(e);
    }
  }

  Future<void> _clearLocalSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('saved_uid');
    await prefs.remove('saved_phone');
    await prefs.remove('saved_name');
    await prefs.remove('saved_user_data');
    await prefs.setBool('isLoggedIn', false);
    _user = null;
    _savedUserId = null;
    _savedPhone = null;
    _savedName = null;
    _hasPersistedLogin = false;
    _userData = null;
    _cancelUserDataSubscription();
    notifyListeners();
  }

  /// Kalıcı olarak kullanıcı hesabını ve profil verilerini siler (App Store 5.1.1(v)).
  Future<void> deleteAccount() async {
    final String? uidToDelete = _user?.uid ?? _savedUserId;

    if (uidToDelete != null && uidToDelete.isNotEmpty) {
      try {
        await _firestore
            .collection('users')
            .doc(uidToDelete)
            .delete()
            .timeout(const Duration(seconds: 6));
      } catch (e) {
        debugPrint("Firestore kullanıcı silme uyarısı: $e");
      }
    }

    final User? currentUser = _auth.currentUser;
    if (currentUser != null) {
      try {
        await currentUser.delete();
      } on FirebaseAuthException catch (e) {
        if (e.code == 'requires-recent-login') {
          throw 'Hesabınızı silmek için güvenlik nedeniyle çıkış yapıp tekrar giriş yaptıktan hemen sonra deneyin.';
        }
        rethrow;
      }
    }

    await _clearLocalSession();
  }

  // Çıkış Yap
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (_) {}
    await _clearLocalSession();
  }
}
