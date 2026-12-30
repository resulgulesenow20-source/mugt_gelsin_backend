import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mugut_gelsin/models/address_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AddressProvider with ChangeNotifier {
  final List<Address> _addresses = [];
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  static const String _localKey = 'local_addresses_v1';

  AddressProvider() {
    _loadLocalAddresses();
    _auth.authStateChanges().listen((user) {
      if (user != null) {
        fetchAddresses();
      } else {
        _loadLocalAddresses();
      }
    });
  }

  Future<void> _loadLocalAddresses() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_localKey);
      if (raw != null && raw.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(raw);
        final loaded = decoded.map((e) => Address.fromMap(Map<String, dynamic>.from(e))).toList();
        if (loaded.isNotEmpty && _addresses.isEmpty) {
          _addresses.addAll(loaded);
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint("Local address load error: $e");
    }
  }

  Future<void> _saveLocalAddresses() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(_addresses.map((a) => a.toMap()).toList());
      await prefs.setString(_localKey, encoded);
    } catch (e) {
      debugPrint("Local address save error: $e");
    }
  }

  List<Address> get addresses => _addresses;

  Address? get defaultAddress {
    try {
      if (_addresses.isEmpty) return null;
      return _addresses.firstWhere((a) => a.isDefault, orElse: () => _addresses.first);
    } catch (_) {
      return null;
    }
  }

  // Kullanıcının adreslerini Firestore'dan çek
  Future<void> fetchAddresses() async {
    final user = _auth.currentUser;
    if (user == null) {
      debugPrint("FETCH: Kullanıcı oturumu açık değil.");
      return;
    }

    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('addresses')
          .get()
          .timeout(const Duration(seconds: 10));

      _addresses.clear();
      for (final doc in snapshot.docs) {
        final data = Map<String, dynamic>.from(doc.data());
        if ((data['id'] ?? '').toString().trim().isEmpty) {
          data['id'] = doc.id;
        }
        _addresses.add(Address.fromMap(data));
      }
      await _saveLocalAddresses();
      notifyListeners();
      debugPrint("FETCH: ${_addresses.length} adet adres başarıyla getirildi.");
    } catch (e) {
      debugPrint("FETCH HATASI: $e");
    }
  }

  Future<void> addAddress(Address address) async {
    final user = _auth.currentUser;

    try {
      debugPrint("ADD: Adres ekleniyor... user=${user?.uid}");
      
      // İlk adresi varsayılan yap
      if (_addresses.isEmpty) {
        address.isDefault = true;
      }

      // Önce yerel listeye anında ekle (UI beklemesin)
      if (!_addresses.any((a) => a.id == address.id)) {
        _addresses.add(address);
      }
      await _saveLocalAddresses();
      notifyListeners();

      // Arka planda Firestore'a kaydet (oturum açıksa; zaman aşımı olursa hataya düşmesin)
      if (user != null) {
        try {
          await _firestore
              .collection('users')
              .doc(user.uid)
              .collection('addresses')
              .doc(address.id)
              .set(address.toMap())
              .timeout(const Duration(seconds: 6));
          debugPrint("ADD: Firestore'a başarıyla kaydedildi.");
        } catch (e) {
          debugPrint("ADD FIRESTORE UYARISI (yerelde kaydedildi): $e");
        }
      }
    } on FirebaseException catch (fe) {
      debugPrint("ADD FIREBASE HATASI [${fe.code}]: ${fe.message}");
      throw "Firebase Hatası: ${fe.message}";
    } catch (e) {
      debugPrint("ADD GENEL HATA: $e");
      throw "Bilinmeyen bir hata oluştu: $e";
    }
  }

  Future<void> updateAddress(String oldId, Address newAddress) async {
    final index = _addresses.indexWhere((a) => a.id == oldId);
    if (index != -1) {
      _addresses[index] = newAddress;
      await _saveLocalAddresses();
      notifyListeners();
    }

    final user = _auth.currentUser;
    if (user == null) return;

    try {
      final col = _firestore.collection('users').doc(user.uid).collection('addresses');
      if (oldId.isNotEmpty) {
        await col.doc(oldId).set(newAddress.toMap(), SetOptions(merge: true)).timeout(const Duration(seconds: 6));
      }
      debugPrint("UPDATE: Adres güncellendi.");
    } catch (e) {
      debugPrint("UPDATE FIRESTORE UYARISI (yerelde güncellendi): $e");
    }
  }

  Future<void> setDefaultAddress(String addressId) async {
    for (final addr in _addresses) {
      addr.isDefault = (addr.id == addressId);
    }
    await _saveLocalAddresses();
    notifyListeners();

    final user = _auth.currentUser;
    if (user == null) return;

    try {
      final batch = _firestore.batch();
      for (final addr in _addresses) {
        final ref = _firestore
            .collection('users')
            .doc(user.uid)
            .collection('addresses')
            .doc(addr.id);
        batch.set(ref, {'isDefault': addr.isDefault}, SetOptions(merge: true));
      }
      await batch.commit().timeout(const Duration(seconds: 6));
      debugPrint("DEFAULT: Varsayılan adres Firestore'da güncellendi -> $addressId");
    } catch (e) {
      debugPrint("DEFAULT FIRESTORE UYARISI: $e");
    }
  }

  Future<void> deleteAddress(String id) async {
    final bool wasDefault = _addresses.any((a) => a.id == id && a.isDefault);
    _addresses.removeWhere((a) => a.id == id);

    // Eğer silinen adres varsayılan idiyse ve başka adres kaldıysa ilkini varsayılan yap
    String? promotedDefaultId;
    if (_addresses.isNotEmpty && (wasDefault || !_addresses.any((a) => a.isDefault))) {
      _addresses.first.isDefault = true;
      promotedDefaultId = _addresses.first.id;
    }

    await _saveLocalAddresses();
    notifyListeners();

    final user = _auth.currentUser;
    if (user == null) {
      debugPrint("DELETE: Adres yerelden silindi (misafir). id=$id");
      return;
    }

    try {
      final col = _firestore.collection('users').doc(user.uid).collection('addresses');
      if (id.isNotEmpty) {
        await col.doc(id).delete().timeout(const Duration(seconds: 6));
      }
      // Firestore doc.id ile alan içindeki id farklıysa onu da temizle
      final matchedDocs = await col.where('id', isEqualTo: id).get().timeout(const Duration(seconds: 6));
      for (final doc in matchedDocs.docs) {
        await doc.reference.delete().timeout(const Duration(seconds: 6));
      }
      if (promotedDefaultId != null && promotedDefaultId.isNotEmpty) {
        await col.doc(promotedDefaultId).set({'isDefault': true}, SetOptions(merge: true)).timeout(const Duration(seconds: 6));
      }
      debugPrint("DELETE: Adres Firestore ve yerelden silindi -> $id");
    } catch (e) {
      debugPrint("DELETE FIRESTORE UYARISI (yerelden silindi): $e");
    }
  }
}
