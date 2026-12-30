import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/region_model.dart';

class RegionProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<Region> _regions = [];
  bool _isLoading = false;
  bool _isInitialized = false;
  String? _selectedGuestRegion = 'Balkan';
  String? _selectedGuestDistrict = 'Balkanabat';

  List<Region> get regions => _regions;
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  String? get selectedGuestRegion => _selectedGuestRegion;
  String? get selectedGuestDistrict => _selectedGuestDistrict;

  RegionProvider() {
    loadGuestRegion();
  }

  Future<void> loadGuestRegion() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedRegion = prefs.getString('selectedGuestRegion');
      final savedDistrict = prefs.getString('selectedGuestDistrict');
      final isExplicit = prefs.getBool('guest_region_explicit_v2') ?? false;

      // İlk açılışta veya eski Aşgabat varsayılanından kalan kayıtlarda Balkan / Balkanabat seçilsin;
      // ancak kullanıcı Aşgabat (veya başka bir il) seçtiyse bu tercih korunsun.
      if (savedRegion == null ||
          savedRegion.isEmpty ||
          (!isExplicit && (savedRegion == 'Aşgabat' || savedRegion == 'Aşkabat'))) {
        _selectedGuestRegion = 'Balkan';
        _selectedGuestDistrict = 'Balkanabat';
        await prefs.setString('selectedGuestRegion', 'Balkan');
        await prefs.setString('selectedGuestDistrict', 'Balkanabat');
      } else {
        _selectedGuestRegion = savedRegion;
        _selectedGuestDistrict = (savedDistrict != null && savedDistrict.isNotEmpty) ? savedDistrict : null;
      }
      _isInitialized = true;
      notifyListeners();
    } catch (e) {
      debugPrint("Error loading guest region: $e");
      _selectedGuestRegion = 'Balkan';
      _selectedGuestDistrict = 'Balkanabat';
      _isInitialized = true;
      notifyListeners();
    }
  }

  Future<void> setGuestRegion(String region, {String? district}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('guest_region_explicit_v2', true);
      await prefs.setString('selectedGuestRegion', region);
      if (district != null && district.isNotEmpty) {
        await prefs.setString('selectedGuestDistrict', district);
      } else {
        await prefs.remove('selectedGuestDistrict');
      }
      _selectedGuestRegion = region;
      _selectedGuestDistrict = district;
      _isInitialized = true;
      notifyListeners();
    } catch (e) {
      debugPrint("Error saving guest region: $e");
    }
  }

  final List<Region> _dummyRegions = [
    Region(id: 'balkan', name: 'Balkan', districts: [
      'Balkanabat',
      'Türkmenbaşy',
      'Serdar',
      'Bereket',
      'Etrek',
      'Magtymguly',
    ]),
    Region(id: 'ashgabat', name: 'Aşgabat', districts: [
      'Bagtyýarlyk',
      'Berkararlyk',
      'Büzmeýin',
      'Köpetdag',
    ]),
    Region(id: 'ahal', name: 'Ahal', districts: [
      'Ak bugdaý',
      'Bäherden',
      'Gökdepe',
      'Kaka',
      'Sarahs',
      'Tejen',
    ]),
    Region(id: 'mary', name: 'Mary', districts: [
      'Mary',
      'Baýramaly',
      'Murgap',
      'Sakarçäge',
      'Türkmengala',
      'Ýolöten',
    ]),
    Region(id: 'lebap', name: 'Lebap', districts: [
      'Türkmenabat',
      'Çärjew',
      'Dänew',
      'Kerki',
      'Saýat',
      'Halaç',
    ]),
    Region(id: 'dasoguz', name: 'Daşoguz', districts: [
      'Daşoguz',
      'Boldumsaz',
      'Gubadag',
      'Akdepe',
      'Köneürgenç',
      'Ruhubelent',
    ]),
    Region(id: 'turkmenbasi', name: 'Türkmenbaşı', districts: [
      'Awaza',
      'Kenar',
      'Hazar',
      'Şagadam',
      'Garagum',
      'Port (Liman) çevresi',
      'Aeroport (Havalimanı)',
    ]),
  ];

  Future<void> fetchRegions() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Force use of dummy regions instead of Firestore as requested by the user
      _regions = _dummyRegions;
      
      // If we ever want to use Firestore again, we can uncomment the below:
      /*
      final snapshot = await _firestore.collection('Bolgeler').get();
      if (snapshot.docs.isEmpty) {
        _regions = _dummyRegions;
      } else {
        _regions = snapshot.docs.map((doc) => Region.fromMap(doc.id, doc.data())).toList();
      }
      */
    } catch (e) {
      debugPrint('Error fetching regions: $e');
      _regions = _dummyRegions; // Fallback on error
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Helper function to seed dummy data to Firestore (can be called if needed)
  Future<void> seedDummyRegions() async {
    for (var region in _dummyRegions) {
      await _firestore.collection('Bolgeler').doc(region.id).set(region.toMap());
    }
  }
}
