import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/address_provider.dart';
import 'package:mugut_gelsin/providers/region_provider.dart';
import 'package:mugut_gelsin/utils/region_filter_helper.dart';
import 'package:mugut_gelsin/pages/home/widgets/region_selection_dialog.dart';

/// Taksi Sürücüsü Modeli
class TaxiDriver {
  final String id;
  final String name;
  final String phone;
  final String carModel;
  final String carColor;
  final String carPlate;
  final String carType; // 'standart', 'komfort', 'yuk'
  final double rating;
  final int completedTrips;
  final String locationName;
  final bool isAvailable; // true: Boşda, false: Doly (Meşgul)
  final String priceEstimate;
  final double cityFare;
  final double outOfCityFare;
  final int arrivalMinutes;
  final String? imageAsset;
  final String city;
  final String region;
  final List<String> deliveryDistricts;

  const TaxiDriver({
    required this.id,
    required this.name,
    required this.phone,
    required this.carModel,
    required this.carColor,
    required this.carPlate,
    required this.carType,
    required this.rating,
    required this.completedTrips,
    required this.locationName,
    required this.isAvailable,
    required this.priceEstimate,
    this.cityFare = 15.0,
    this.outOfCityFare = 30.0,
    required this.arrivalMinutes,
    this.imageAsset,
    this.city = 'Balkanabat',
    this.region = 'Balkan',
    this.deliveryDistricts = const [],
  });

  factory TaxiDriver.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final double rawCityFare = (data['cityFare'] as num?)?.toDouble() ??
        (data['standartPrice'] as num?)?.toDouble() ??
        (data['price'] as num?)?.toDouble() ??
        10.0;
    final double cityFare = rawCityFare > 0 ? rawCityFare : 10.0;
    final double rawOutOfCity = (data['outOfCityFare'] as num?)?.toDouble() ?? 30.0;
    final double outOfCityFare = rawOutOfCity > 0 ? rawOutOfCity : 30.0;
    final String priceStr = '${cityFare.toInt() == cityFare ? cityFare.toInt() : cityFare} TMT';

    final double rawRating = (data['rating'] as num?)?.toDouble() ?? 4.9;
    final double rating = rawRating > 0 ? rawRating : 4.9;

    String carModel = (data['carModel'] ?? '').toString().trim();
    if (carModel.isEmpty || carModel == 'Gelsin Taksi Hyzmaty' || carModel == 'null') {
      carModel = 'Toyota Corolla';
    }

    String carPlate = (data['carPlate'] ?? '').toString().trim();
    if (carPlate.isEmpty || carPlate.startsWith('TAXI-') || carPlate == 'null') {
      carPlate = 'BN 71 34 Gh';
    }

    final int rawArrival = (data['arrivalMinutes'] as num?)?.toInt() ?? 5;
    final int arrivalMinutes = (rawArrival > 0 && rawArrival <= 15) ? rawArrival : 5;

    return TaxiDriver(
      id: doc.id,
      name: data['name'] ?? 'Taksi Sürüjisi',
      phone: data['phone'] ?? '',
      carModel: carModel,
      carColor: data['carColor'] ?? 'Ak',
      carPlate: carPlate,
      carType: data['carType'] ?? 'standart',
      rating: rating,
      completedTrips: (data['completedTrips'] as num?)?.toInt() ?? 150,
      locationName: data['locationName'] ?? 'Balkanabat Merkez',
      isAvailable: data['isAvailable'] ?? true,
      priceEstimate: priceStr,
      cityFare: cityFare,
      outOfCityFare: outOfCityFare,
      arrivalMinutes: arrivalMinutes,
      imageAsset: data['imageAsset'] ?? data['logoUrl'] ?? 'assets/images/hd_clean_ill_taxi.png',
      city: (data['city'] ?? 'Balkanabat').toString(),
      region: (data['region'] ?? 'Balkan').toString(),
      deliveryDistricts: (data['deliveryDistricts'] as List?)?.map((e) => e.toString()).toList() ?? const [],
    );
  }

  factory TaxiDriver.fromDukkan(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final name = (data['restaurantName'] ?? data['name'] ?? 'Taksi Hyzmaty').toString();
    final phone = (data['phone'] ?? '').toString();
    final logoUrl = (data['logoUrl'] ?? data['imageAsset'] ?? '').toString();
    final city = (data['city'] ?? data['saher'] ?? data['region'] ?? 'Balkanabat').toString();
    final region = (data['region'] ?? 'Balkan').toString();
    final address = (data['address'] ?? city).toString();
    final isOpen = data['isOpen'] != false;
    
    final double rawCityFare = (data['cityFare'] as num?)?.toDouble() ??
        (data['standartPrice'] as num?)?.toDouble() ??
        (data['deliveryFee'] is num
            ? (data['deliveryFee'] as num).toDouble()
            : double.tryParse(data['deliveryFee']?.toString() ?? '')) ??
        10.0;
    final double cityFare = rawCityFare > 0 ? rawCityFare : 10.0;
    final double rawOutOfCity = (data['outOfCityFare'] as num?)?.toDouble() ?? 30.0;
    final double outOfCityFare = rawOutOfCity > 0 ? rawOutOfCity : 30.0;
    final String priceStr = '${cityFare.toInt() == cityFare ? cityFare.toInt() : cityFare} TMT';

    final double rawRating = (data['rating'] as num?)?.toDouble() ?? 4.9;
    final double rating = rawRating > 0 ? rawRating : 4.9;

    String carModel = (data['carModel'] ?? '').toString().trim();
    if (carModel.isEmpty || carModel == 'Gelsin Taksi Hyzmaty' || carModel == 'null') {
      carModel = 'Toyota Corolla';
    }

    String carPlate = (data['carPlate'] ?? '').toString().trim();
    if (carPlate.isEmpty || carPlate.startsWith('TAXI-') || carPlate == 'null') {
      carPlate = 'BN 71 34 Gh';
    }

    // Taxi arrival should be 3-5 minutes, not restaurant 30-40 min
    int arrivalMinutes = 5;
    if (data['arrivalMinutes'] is num) {
      arrivalMinutes = (data['arrivalMinutes'] as num).toInt();
    } else if (data['taxiArrivalMinutes'] is num) {
      arrivalMinutes = (data['taxiArrivalMinutes'] as num).toInt();
    }
    if (arrivalMinutes <= 0 || arrivalMinutes > 15) {
      arrivalMinutes = 5;
    }

    final dDistricts = (data['deliveryDistricts'] as List?)?.map((e) => e.toString()).toList() ?? <String>[];

    return TaxiDriver(
      id: doc.id,
      name: name,
      phone: phone,
      carModel: carModel,
      carColor: (data['carColor'] ?? 'Sary / Ak').toString(),
      carPlate: carPlate,
      carType: (data['carType'] ?? 'standart').toString(),
      rating: rating,
      completedTrips: (data['completedTrips'] as num?)?.toInt() ?? 250,
      locationName: address,
      isAvailable: isOpen,
      priceEstimate: priceStr,
      cityFare: cityFare,
      outOfCityFare: outOfCityFare,
      arrivalMinutes: arrivalMinutes,
      imageAsset: logoUrl.isNotEmpty ? logoUrl : 'assets/images/hd_clean_ill_taxi.png',
      city: city,
      region: region,
      deliveryDistricts: dDistricts,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'phone': phone,
      'carModel': carModel,
      'carColor': carColor,
      'carPlate': carPlate,
      'carType': carType,
      'rating': rating,
      'completedTrips': completedTrips,
      'locationName': locationName,
      'isAvailable': isAvailable,
      'priceEstimate': priceEstimate,
      'cityFare': cityFare,
      'outOfCityFare': outOfCityFare,
      'arrivalMinutes': arrivalMinutes,
      'imageAsset': imageAsset ?? 'assets/images/hd_clean_ill_taxi.png',
      'city': city,
      'region': region,
      'deliveryDistricts': deliveryDistricts,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}

/// Taksi Çagyryş Taryhy Modeli
class TaxiCallRecord {
  final String id;
  final String driverId;
  final String driverName;
  final String driverPhone;
  final String carModel;
  final String carPlate;
  final String? imageAsset;
  final String from;
  final String to;
  final String note;
  final String price;
  final DateTime timestamp;
  final String status;
  final double? userRating;
  final String? userReview;

  TaxiCallRecord({
    required this.id,
    required this.driverId,
    required this.driverName,
    required this.driverPhone,
    required this.carModel,
    required this.carPlate,
    this.imageAsset,
    required this.from,
    required this.to,
    required this.note,
    required this.price,
    required this.timestamp,
    this.status = 'Garaşylýar',
    this.userRating,
    this.userReview,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'driverId': driverId,
      'driverName': driverName,
      'driverPhone': driverPhone,
      'carModel': carModel,
      'carPlate': carPlate,
      'imageAsset': imageAsset,
      'from': from,
      'to': to,
      'note': note,
      'price': price,
      'timestamp': timestamp.toIso8601String(),
      'status': status,
      if (userRating != null) 'userRating': userRating,
      if (userReview != null) 'userReview': userReview,
    };
  }

  factory TaxiCallRecord.fromMap(Map<String, dynamic> map) {
    return TaxiCallRecord(
      id: (map['id'] ?? '').toString(),
      driverId: (map['driverId'] ?? '').toString(),
      driverName: (map['driverName'] ?? 'Taksi').toString(),
      driverPhone: (map['driverPhone'] ?? '').toString(),
      carModel: (map['carModel'] ?? '').toString(),
      carPlate: (map['carPlate'] ?? '').toString(),
      imageAsset: map['imageAsset']?.toString(),
      from: (map['from'] ?? '').toString(),
      to: (map['to'] ?? '').toString(),
      note: (map['note'] ?? '').toString(),
      price: (map['price'] ?? '15 TMT').toString(),
      timestamp: DateTime.tryParse(map['timestamp']?.toString() ?? '') ?? DateTime.now(),
      status: (map['status'] ?? 'Garaşylýar').toString(),
      userRating: (map['userRating'] as num?)?.toDouble(),
      userReview: map['userReview']?.toString(),
    );
  }

  TaxiCallRecord copyWith({
    double? userRating,
    String? userReview,
    String? status,
  }) {
    return TaxiCallRecord(
      id: id,
      driverId: driverId,
      driverName: driverName,
      driverPhone: driverPhone,
      carModel: carModel,
      carPlate: carPlate,
      imageAsset: imageAsset,
      from: from,
      to: to,
      note: note,
      price: price,
      timestamp: timestamp,
      status: status ?? this.status,
      userRating: userRating ?? this.userRating,
      userReview: userReview ?? this.userReview,
    );
  }
}

class GelsinTaxiPage extends StatefulWidget {
  const GelsinTaxiPage({super.key});

  @override
  State<GelsinTaxiPage> createState() => _GelsinTaxiPageState();
}

class _GelsinTaxiPageState extends State<GelsinTaxiPage> {
  // Gelsin İmza Renkleri
  static const Color primaryPurple = Color(0xFF531ABF);
  static const Color darkPurple = Color(0xFF3F1393);
  static const Color accentYellow = Color(0xFFFFD500);
  static const Color backgroundLight = Color(0xFFF8FAFC);
  static const Color greenAvailable = Color(0xFF10B981);
  static const Color redBusy = Color(0xFFEF4444);

  static const String _taxiHistoryPrefsKey = 'gelsin_taxi_call_history';

  String _selectedFilter = 'all'; // 'all', 'available', 'standart', 'komfort'
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  // Aktif Taksi Filosu (Sadece Firestore'dan canlı gerçek sürücüler/şirketler yüklenir)
  static final List<TaxiDriver> _defaultDrivers = [];

  Future<void> _saveTaxiCallToHistory(TaxiCallRecord record) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyList = await _getTaxiCallHistory();
      historyList.insert(0, record);
      final limited = historyList.take(50).toList();
      final jsonList = limited.map((r) => r.toMap()).toList();
      await prefs.setString(_taxiHistoryPrefsKey, jsonEncode(jsonList));
    } catch (e) {
      debugPrint("Gecmis kayit hatasi: $e");
    }
  }

  Future<List<TaxiCallRecord>> _getTaxiCallHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final str = prefs.getString(_taxiHistoryPrefsKey);
      if (str != null && str.isNotEmpty) {
        final decoded = jsonDecode(str) as List;
        return decoded.map((item) => TaxiCallRecord.fromMap(Map<String, dynamic>.from(item))).toList();
      }
    } catch (e) {
      debugPrint("Gecmis okuma hatasi: $e");
    }
    return [];
  }

  Future<void> _updateTaxiRatingInHistoryAndFirestore({
    required TaxiCallRecord record,
    required double rating,
    String? reviewText,
  }) async {
    try {
      // 1. Yerel geçmişi güncelle
      final prefs = await SharedPreferences.getInstance();
      final historyList = await _getTaxiCallHistory();
      final index = historyList.indexWhere((r) => r.id == record.id);
      if (index != -1) {
        historyList[index] = historyList[index].copyWith(
          userRating: rating,
          userReview: reviewText,
        );
        final jsonList = historyList.map((r) => r.toMap()).toList();
        await prefs.setString(_taxiHistoryPrefsKey, jsonEncode(jsonList));
      }

      // 2. Firestore'da Dukkanlar veya Taksiler dokümanını bul ve güncelle
      bool updated = false;

      // 2A. Doğrudan Dukkanlar.doc(driverId)
      try {
        final dukkanRef = FirebaseFirestore.instance.collection('Dukkanlar').doc(record.driverId);
        final dSnap = await dukkanRef.get();
        if (dSnap.exists) {
          final data = dSnap.data() ?? {};
          final oldRating = (data['rating'] as num?)?.toDouble() ?? 4.8;
          final oldCount = (data['reviewCount'] as num?)?.toInt() ?? 10;
          final newCount = oldCount + 1;
          final newRating = double.parse(((oldRating * oldCount + rating) / newCount).toStringAsFixed(1));
          await dukkanRef.update({
            'rating': newRating,
            'reviewCount': newCount,
          });
          updated = true;
        }
      } catch (e) {
        debugPrint("Dukkanlar doc update error: $e");
      }

      // 2B. Doğrudan Taksiler.doc(driverId)
      if (!updated) {
        try {
          final taxiRef = FirebaseFirestore.instance.collection('Taksiler').doc(record.driverId);
          final tSnap = await taxiRef.get();
          if (tSnap.exists) {
            final data = tSnap.data() ?? {};
            final oldRating = (data['rating'] as num?)?.toDouble() ?? 4.8;
            final oldCount = (data['reviewCount'] as num?)?.toInt() ?? 10;
            final newCount = oldCount + 1;
            final newRating = double.parse(((oldRating * oldCount + rating) / newCount).toStringAsFixed(1));
            await taxiRef.update({
              'rating': newRating,
              'reviewCount': newCount,
            });
            updated = true;
          }
        } catch (e) {
          debugPrint("Taksiler doc update error: $e");
        }
      }

      // 2C. Eğer ID ile bulunamadıysa telefon numarasıyla Dukkanlar'da ara
      if (!updated && record.driverPhone.isNotEmpty) {
        try {
          final q = await FirebaseFirestore.instance
              .collection('Dukkanlar')
              .where('phone', isEqualTo: record.driverPhone)
              .limit(1)
              .get();
          if (q.docs.isNotEmpty) {
            final doc = q.docs.first;
            final data = doc.data();
            final oldRating = (data['rating'] as num?)?.toDouble() ?? 4.8;
            final oldCount = (data['reviewCount'] as num?)?.toInt() ?? 10;
            final newCount = oldCount + 1;
            final newRating = double.parse(((oldRating * oldCount + rating) / newCount).toStringAsFixed(1));
            await doc.reference.update({
              'rating': newRating,
              'reviewCount': newCount,
            });
            updated = true;
          }
        } catch (e) {
          debugPrint("Dukkanlar query by phone update error: $e");
        }
      }

      // 3. TaksiBahalandyrmalar koleksiyonuna müşteri değerlendirmesini kaydet
      try {
        final currentUser = FirebaseAuth.instance.currentUser;
        await FirebaseFirestore.instance.collection('TaksiBahalandyrmalar').add({
          'driverId': record.driverId,
          'driverName': record.driverName,
          'driverPhone': record.driverPhone,
          'carModel': record.carModel,
          'carPlate': record.carPlate,
          'callRecordId': record.id,
          'rating': rating,
          'review': reviewText ?? '',
          'customerUid': currentUser?.uid,
          'customerName': currentUser?.displayName ?? 'Müşderi',
          'customerPhone': currentUser?.phoneNumber ?? '',
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        debugPrint("TaksiBahalandyrmalar save error: $e");
      }
    } catch (e) {
      debugPrint("Taxi rating general save error: $e");
    }
  }

  StreamSubscription? _taksilerSub;
  StreamSubscription? _dukkanlarSub;
  final Map<String, TaxiDriver> _taksilerDocs = {};
  final Map<String, TaxiDriver> _dukkanlarDocs = {};

  @override
  void initState() {
    super.initState();
    _listenToTaxis();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showMaintenanceNotice();
    });
  }

  void _showMaintenanceNotice() {
    if (!mounted) return;
    final lang = context.read<LanguageProvider>();
    final isRu = lang.selectedLang == 'RU';
    final isTr = lang.selectedLang == 'TR';

    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 390),
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFFDE68A), width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.2),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Image.asset(
                      'assets/images/clean_hd_taxi.png',
                      width: 58,
                      height: 58,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.local_taxi_rounded,
                        color: Color(0xFFD97706),
                        size: 42,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  isRu
                      ? "Уважаемый клиент!"
                      : (isTr ? "Değerli Müşterimiz!" : "Hormatly müşderimiz!"),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.nunito(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF0F172A),
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Text(
                    isRu
                        ? "Служба Gelsin Такси временно недоступна в связи с техническими работами и улучшением сервиса.\n\nСовсем скоро мы вернемся к вам с обновленной системой!\n\nБлагодарим за ваше понимание! 💛"
                        : (isTr
                            ? "Gelsin Taksi hizmetimiz, sizlere daha kaliteli, hızlı ve konforlu bir deneyim sunabilmek adına şu anda geçici olarak hizmet dışıdır.\n\nÇok yakında tekrar hizmetinizde olacağız.\n\nAnlayışınız için teşekkür ederiz! 💛"
                            : "Gelsin Taksi hyzmatymyz has amatly, ygtybarly we ýokary hilli hyzmat bermek üçin şu wagt wagtlaýynça hyzmat bermeýär.\n\nÝakyn wagtda täze mümkinçilikler bilen gaýtadan hyzmatyňyzda bolarys.\n\nDüşünşiňiz we bizi saýlanyňyz üçin köp sag boluň! 💛"),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.nunito(
                      fontSize: 14,
                      height: 1.48,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF334155),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          if (Navigator.canPop(context)) {
                            Navigator.pop(context);
                          }
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF64748B),
                          side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.2),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: Text(
                          isRu ? "Назад" : (isTr ? "Geri Dön" : "Yza gaýt"),
                          style: GoogleFonts.nunito(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 6,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFD500),
                          foregroundColor: const Color(0xFF1E1B4B),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: Text(
                          isRu ? "Понятно" : (isTr ? "Anlaşıldı" : "Düşnükli"),
                          style: GoogleFonts.nunito(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMaintenanceInfoCard(bool isRu, bool isTr) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFDE68A), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF59E0B).withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.info_outline_rounded,
              color: Color(0xFFD97706),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isRu
                      ? "Внимание: Служба временно недоступна"
                      : (isTr ? "Bilgi: Hizmet Geçici Olarak Kapalıdır" : "Wagtlaýynça hyzmat berilmeýär"),
                  style: GoogleFonts.nunito(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF92400E),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isRu
                      ? "Уважаемый клиент, служба такси временно недоступна для улучшения сервиса. Скоро вернемся!"
                      : (isTr
                          ? "Değerli müşterimiz, taksi hizmetimiz daha kaliteli hizmet sunmak adına geçici olarak hizmet dışıdır. Çok yakında hizmetinizdeyiz!"
                          : "Hormatly müşderimiz, taksi hyzmatymyz has amatly hyzmat bermek üçin şu wagt wagtlaýynça hyzmat bermeýär. Ýakyn wagtda hyzmatyňyzda bolarys! 💛"),
                  style: GoogleFonts.nunito(
                    fontSize: 12.5,
                    height: 1.38,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFB45309),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _listenToTaxis() {
    // 1. Taksiler koleksiyonu (Bireysel kayıtlı sürücüler)
    _taksilerSub = FirebaseFirestore.instance.collection('Taksiler').snapshots().listen((snapshot) {
      final map = <String, TaxiDriver>{};
      for (var doc in snapshot.docs) {
        try {
          map[doc.id] = TaxiDriver.fromFirestore(doc);
        } catch (e) {
          debugPrint("Taksi stream parse error: $e");
        }
      }
      if (mounted) {
        setState(() {
          _taksilerDocs.clear();
          _taksilerDocs.addAll(map);
        });
      }
    });

    // 2. Dukkanlar koleksiyonu (Admin/Partner panelinden kayıtlı taksi şirketleri ve durakları)
    _dukkanlarSub = FirebaseFirestore.instance.collection('Dukkanlar').snapshots().listen((snapshot) {
      final map = <String, TaxiDriver>{};
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final bType = (data['businessType'] ?? '').toString().toLowerCase().trim();
        final cType = (data['cuisineType'] ?? '').toString().toLowerCase();
        final name = (data['restaurantName'] ?? data['name'] ?? '').toString().toLowerCase();
        final isTaxi = data['isTaxi'] == true;

        final isTaxiBusiness = isTaxi ||
            bType == 'taxi' ||
            bType == 'taksi' ||
            cType.contains('taxi') ||
            cType.contains('taksi') ||
            name.contains('taxi') ||
            name.contains('taksi');

        if (isTaxiBusiness) {
          try {
            map[doc.id] = TaxiDriver.fromDukkan(doc);
          } catch (e) {
            debugPrint("Dukkan taksi parse error: $e");
          }
        }
      }
      if (mounted) {
        setState(() {
          _dukkanlarDocs.clear();
          _dukkanlarDocs.addAll(map);
        });
      }
    });
  }

  Widget _buildDriverImage(String? imageAsset, {double size = 50}) {
    final img = imageAsset ?? 'assets/images/hd_clean_ill_taxi.png';
    if (img.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: img,
        width: size,
        height: size,
        fit: BoxFit.cover,
        placeholder: (context, url) => Center(
          child: SizedBox(
            width: size * 0.4,
            height: size * 0.4,
            child: const CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
        errorWidget: (context, url, error) => Image.asset(
          'assets/images/hd_clean_ill_taxi.png',
          width: size,
          height: size,
          fit: BoxFit.contain,
        ),
      );
    }
    return Image.asset(
      img,
      width: size,
      height: size,
      fit: BoxFit.contain,
    );
  }

  @override
  void dispose() {
    _taksilerSub?.cancel();
    _dukkanlarSub?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    final cleanPhone = phoneNumber.replaceAll(' ', '').replaceAll('-', '');
    final Uri url = Uri.parse('tel:$cleanPhone');
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url);
      }
    } catch (e) {
      debugPrint("Telefon çagyryş hatasy: $e");
    }
  }

  // 📝 1. Taksici Olma / Katılma Dialogu
  // ignore: unused_element
  void _showDriverJoinDialog(BuildContext context, bool isRu, bool isTr) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final carModelCtrl = TextEditingController();
    final carPlateCtrl = TextEditingController();
    String carType = 'standart';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: accentYellow.withValues(alpha: 0.25),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.local_taxi_rounded, color: darkPurple, size: 26),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isRu
                                ? "Стать водителем gelsin taxi"
                                : (isTr ? "gelsin taxi Sürücüsü Ol" : "gelsin taxi sürüjisi bolmak"),
                            style: GoogleFonts.nunito(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          Text(
                            isRu
                                ? "Заполните данные для начала работы"
                                : (isTr ? "Kayıt olun, boşta olduğunuzda yolcu alın" : "Maglumatlaryňyzy giriziň we sargyt almaga başlaň"),
                            style: GoogleFonts.nunito(
                              fontSize: 12,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Adı Soyadı
                _buildInputField(
                  controller: nameCtrl,
                  label: isRu ? "Имя и Фамилия" : (isTr ? "Adınız Soyadınız" : "Adyňyz we Familiýaňyz"),
                  icon: Icons.person_outline_rounded,
                  hint: "Merdan Myradow",
                ),
                const SizedBox(height: 12),

                // Telefon Numarası
                _buildInputField(
                  controller: phoneCtrl,
                  label: isRu ? "Номер телефона" : (isTr ? "Telefon Numaranız" : "Telefon belgiňiz"),
                  icon: Icons.phone_outlined,
                  hint: "+993 65 123456",
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 12),

                // Araç Modeli
                _buildInputField(
                  controller: carModelCtrl,
                  label: isRu ? "Марка и модель авто" : (isTr ? "Araç Marka ve Modeli" : "Awtoulagyň markasy we modeli"),
                  icon: Icons.directions_car_outlined,
                  hint: "Toyota Camry (Ak)",
                ),
                const SizedBox(height: 12),

                // Plaka
                _buildInputField(
                  controller: carPlateCtrl,
                  label: isRu ? "Гос. номер (пластина)" : (isTr ? "Plaka Numarası" : "Ulag belgisi (Nomeri)"),
                  icon: Icons.badge_outlined,
                  hint: "11 AA 789 BN",
                ),
                const SizedBox(height: 14),

                // Araç Tipi Seçimi
                Text(
                  isRu ? "Тариф автомобиля" : (isTr ? "Araç Tarifesi" : "Ulag tarifi"),
                  style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w800, color: const Color(0xFF334155)),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildCarTypeChip("standart", isRu ? "Стандарт" : (isTr ? "Standart" : "Standart"), carType, (val) {
                      setModalState(() => carType = val);
                    }),
                    const SizedBox(width: 8),
                    _buildCarTypeChip("komfort", isRu ? "Комфорт" : (isTr ? "Konfor" : "Komfort"), carType, (val) {
                      setModalState(() => carType = val);
                    }),
                    const SizedBox(width: 8),
                    _buildCarTypeChip("yuk", isRu ? "Багаж" : (isTr ? "Geniş" : "Ýük / Geniş"), carType, (val) {
                      setModalState(() => carType = val);
                    }),
                  ],
                ),
                const SizedBox(height: 22),

                // Kaydet Butonu
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (nameCtrl.text.trim().isEmpty || phoneCtrl.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              isRu ? "Пожалуйста, заполните имя и телефон!" : (isTr ? "Lütfen adınızı ve telefonunuzu girin!" : "Adyňyzy we telefonyňyzy giriziň!"),
                              style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
                            ),
                            backgroundColor: redBusy,
                          ),
                        );
                        return;
                      }

                      HapticFeedback.mediumImpact();
                      try {
                        final addressProv = Provider.of<AddressProvider>(context, listen: false);
                        final regionProv = Provider.of<RegionProvider>(context, listen: false);
                        final currentCity = addressProv.defaultAddress?.city ?? regionProv.selectedGuestRegion ?? 'Balkanabat';
                        final currentRegion = regionProv.selectedGuestRegion ?? 'Balkan';

                        final newDriver = TaxiDriver(
                          id: 'driver_${DateTime.now().millisecondsSinceEpoch}',
                          name: nameCtrl.text.trim(),
                          phone: phoneCtrl.text.trim(),
                          carModel: carModelCtrl.text.trim().isNotEmpty ? carModelCtrl.text.trim() : 'Toyota Corolla',
                          carColor: 'Ak',
                          carPlate: carPlateCtrl.text.trim().isNotEmpty ? carPlateCtrl.text.trim() : '11 AA 000',
                          carType: carType,
                          rating: 5.0,
                          completedTrips: 1,
                          locationName: currentCity,
                          isAvailable: true,
                          cityFare: carType == 'komfort' ? 20.0 : 15.0,
                          outOfCityFare: carType == 'komfort' ? 35.0 : 30.0,
                          priceEstimate: carType == 'komfort' ? '20 TMT' : '15 TMT',
                          arrivalMinutes: 3,
                          city: currentCity,
                          region: currentRegion,
                        );

                        await FirebaseFirestore.instance.collection('Taksiler').doc(newDriver.id).set(newDriver.toFirestore());

                        if (context.mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isRu
                                    ? "🎉 Поздравляем! Вы успешно добавлены в список водителей!"
                                    : (isTr ? "🎉 Tebrikler! gelsin taxi sürücü listesine eklendiniz!" : "🎉 Gutlaýarys! Siz üstünlikli gelsin taxi ulgamyna goşuldyňyz!"),
                                style: GoogleFonts.nunito(fontWeight: FontWeight.w800, color: darkPurple),
                              ),
                              backgroundColor: accentYellow,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      } catch (e) {
                        debugPrint("Taksici kayit hatasi: $e");
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentYellow,
                      foregroundColor: darkPurple,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: Text(
                      isRu ? "Зарегистрироваться и выйти на линию" : (isTr ? "Kayıt Ol ve Boşta Başla" : "Goşulmak we Boşda başlamak"),
                      style: GoogleFonts.nunito(fontSize: 15, fontWeight: FontWeight.w900, color: darkPurple),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // 🔄 2. Sürücünün Kendi Durumunu Değiştirme Modalı (Boşda / Doly)
  // ignore: unused_element
  void _showDriverStatusSwitcher(BuildContext context, List<TaxiDriver> allDrivers, bool isRu, bool isTr) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isRu ? "Переключение статуса водителя" : (isTr ? "Sürücü Durumu Değiştir" : "Sürüji ýagdaýyny üýtgetmek"),
              style: GoogleFonts.nunito(fontSize: 18, fontWeight: FontWeight.w900, color: const Color(0xFF0F172A)),
            ),
            const SizedBox(height: 6),
            Text(
              isRu
                  ? "Выберите себя из списка и измените статус (Свободен / Занят)"
                  : (isTr ? "Kendinizi seçerek durumunuzu (Boşta / Dolu) anlık güncelleyin" : "Özüňizi saýlap, ýagdaýyňyzy (Boşda / Doly) derrew üýtgediň"),
              style: GoogleFonts.nunito(fontSize: 12.5, color: const Color(0xFF64748B)),
            ),
            const SizedBox(height: 16),

            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: allDrivers.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, idx) {
                  final driver = allDrivers[idx];
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(driver.name, style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A))),
                              Text('${driver.carModel} • ${driver.carPlate}', style: GoogleFonts.nunito(fontSize: 11.5, color: const Color(0xFF64748B))),
                            ],
                          ),
                        ),
                        // Canlı Durum Değiştirme Butonu
                        InkWell(
                          onTap: () async {
                            HapticFeedback.mediumImpact();
                            final newStatus = !driver.isAvailable;
                            try {
                              final isDukkan = _dukkanlarDocs.containsKey(driver.id);
                              if (isDukkan) {
                                await FirebaseFirestore.instance.collection('Dukkanlar').doc(driver.id).set({
                                  'isOpen': newStatus,
                                }, SetOptions(merge: true));
                              } else {
                                await FirebaseFirestore.instance.collection('Taksiler').doc(driver.id).set({
                                  ...driver.toFirestore(),
                                  'isAvailable': newStatus,
                                }, SetOptions(merge: true));
                              }
                            } catch (e) {
                              debugPrint("Durum guncelleme hatasi: $e");
                            }

                            if (context.mounted) {
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    newStatus
                                        ? (isRu ? "🟢 Ваш статус: СВОБОДЕН (Принимаете заказы)" : (isTr ? "🟢 Durumunuz: BOŞTA (Yolcu alabilirsiniz)" : "🟢 Ýagdaýyňyz: BOŞDA (Sargyt alýarsyňyz)"))
                                        : (isRu ? "🔴 Ваш статус: ЗАНЯТ (С пассажиром)" : (isTr ? "🔴 Durumunuz: DOLU (Müşteridesiniz)" : "🔴 Ýagdaýyňyz: DOLY (Müşderidesiňiz)")),
                                    style: GoogleFonts.nunito(fontWeight: FontWeight.w800, color: Colors.white),
                                  ),
                                  backgroundColor: newStatus ? greenAvailable : redBusy,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          },
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: driver.isAvailable ? greenAvailable : redBusy,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(driver.isAvailable ? Icons.check_circle_rounded : Icons.do_not_disturb_on_rounded, size: 14, color: Colors.white),
                                const SizedBox(width: 5),
                                Text(
                                  driver.isAvailable
                                      ? (isRu ? "Свободен" : (isTr ? "Boşta" : "Boşda"))
                                      : (isRu ? "Занят" : (isTr ? "Dolu" : "Doly")),
                                  style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 🚖 3. Müşterinin Taksi Çağırma Modalı (Root Navigator ile alt menünün üzerinde açılır)
  void _showBookTaxiModal(BuildContext context, TaxiDriver driver, String defaultAddress, bool isRu, bool isTr) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final userPhone = currentUser?.phoneNumber ?? '';
    final userName = (currentUser?.displayName?.isNotEmpty == true) ? currentUser!.displayName! : (isRu ? 'Клиент' : 'Müşderi');

    final fromCtrl = TextEditingController(text: defaultAddress.isNotEmpty ? defaultAddress : 'Balkanabat, 2-nji mikroraýon');
    final toCtrl = TextEditingController(text: 'Balkanabat Merkez Bazary');
    final phoneCtrl = TextEditingController(text: userPhone);
    final noteCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
        final bottomPadding = MediaQuery.of(ctx).padding.bottom;

        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            bottomInset > 0 ? bottomInset + 16 : bottomPadding + 36,
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Sürücü Özeti
                  Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: _buildDriverImage(driver.imageAsset, size: 54),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(driver.name, style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w900, color: const Color(0xFF0F172A))),
                            Text('${driver.carModel} • ${driver.carPlate}', style: GoogleFonts.nunito(fontSize: 12, color: const Color(0xFF64748B))),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: accentYellow.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          driver.priceEstimate,
                          style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w900, color: darkPurple),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1, color: Color(0xFFF1F5F9)),
                  const SizedBox(height: 14),

                  // Nereden
                  _buildInputField(
                    controller: fromCtrl,
                    label: isRu ? "Откуда забрать?" : (isTr ? "Nereden Alalım?" : "Nireden almaly?"),
                    icon: Icons.my_location_rounded,
                    iconColor: greenAvailable,
                    hint: "Balkanabat, 2-nji mikroraýon",
                  ),
                  const SizedBox(height: 12),

                  // Nereye
                  _buildInputField(
                    controller: toCtrl,
                    label: isRu ? "Куда едем?" : (isTr ? "Nereye Gideceksiniz?" : "Nirä gitjek?"),
                    icon: Icons.location_on_rounded,
                    iconColor: redBusy,
                    hint: "Balkanabat Merkez Bazary",
                  ),
                  const SizedBox(height: 10),

                  // Hızlı Popüler Noktalar
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _buildQuickDestChip('Bazar', () => toCtrl.text = 'Balkanabat Merkez Bazary'),
                      _buildQuickDestChip('Wokzal', () => toCtrl.text = 'Demirýol Wokzaly'),
                      _buildQuickDestChip('Aeroport', () => toCtrl.text = 'Balkanabat Aeroport'),
                      _buildQuickDestChip('Hassahana', () => toCtrl.text = 'Welaýat Hassahanasy'),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Müşteri Telefon Belgisi
                  _buildInputField(
                    controller: phoneCtrl,
                    label: isRu ? "Номер телефона" : (isTr ? "Telefon Numaranız" : "Telefon belgiňiz"),
                    icon: Icons.phone_android_rounded,
                    hint: "+993 6X XX XX XX",
                  ),
                  const SizedBox(height: 12),

                  // Sürücüye Not
                  _buildInputField(
                    controller: noteCtrl,
                    label: isRu ? "Примечание для водителя" : (isTr ? "Sürücüye Not" : "Sürüjä bellik (islege görä)"),
                    icon: Icons.edit_note_rounded,
                    hint: isRu ? "Например: у главного входа" : (isTr ? "Örn: Giriş kapısındayım" : "Meselem: Baş girelgäniň ýanynda garaşýaryn"),
                  ),
                  const SizedBox(height: 20),

                  // Çağır ve Doğrudan Ara Butonları
                  Row(
                    children: [
                      // Doğrudan Ara
                      InkWell(
                        onTap: () {
                          Navigator.of(ctx).pop();
                          _makePhoneCall(driver.phone);
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          height: 52,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFCBD5E1)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.phone_in_talk_rounded, size: 20, color: Color(0xFF0F172A)),
                              const SizedBox(width: 6),
                              Text(
                                isRu ? "Позвонить" : (isTr ? "Ara" : "Jaň et"),
                                style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A)),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),

                      // Taksi Çağır (Onayla & Geçmişe Kaydet)
                      Expanded(
                        child: SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: () async {
                              HapticFeedback.heavyImpact();
                              final fromText = fromCtrl.text.trim().isNotEmpty ? fromCtrl.text.trim() : defaultAddress;
                              final toText = toCtrl.text.trim().isNotEmpty ? toCtrl.text.trim() : (isRu ? "Центр" : (isTr ? "Merkez" : "Merkez"));
                              final noteText = noteCtrl.text.trim();
                              final customerPhone = phoneCtrl.text.trim().isNotEmpty ? phoneCtrl.text.trim() : userPhone;

                              // 1. Yerel Geçmişe Kaydet
                              final record = TaxiCallRecord(
                                id: 'call_${DateTime.now().millisecondsSinceEpoch}',
                                driverId: driver.id,
                                driverName: driver.name,
                                driverPhone: driver.phone,
                                carModel: driver.carModel,
                                carPlate: driver.carPlate,
                                imageAsset: driver.imageAsset,
                                from: fromText,
                                to: toText,
                                note: noteText,
                                price: driver.priceEstimate,
                                timestamp: DateTime.now(),
                                status: 'Garaşylýar',
                              );

                              await _saveTaxiCallToHistory(record);

                              // 2. Canlı Firestore TaksiSargytlar Koleksiyonuna Ekle
                              try {
                                await FirebaseFirestore.instance.collection('TaksiSargytlar').add({
                                  'recordId': record.id,
                                  'driverId': driver.id,
                                  'driverName': driver.name,
                                  'driverPhone': driver.phone,
                                  'customerName': userName,
                                  'customerPhone': customerPhone,
                                  'customerUid': currentUser?.uid,
                                  'carModel': driver.carModel,
                                  'carPlate': driver.carPlate,
                                  'from': fromText,
                                  'to': toText,
                                  'note': noteText,
                                  'price': driver.priceEstimate,
                                  'status': 'pending',
                                  'createdAt': FieldValue.serverTimestamp(),
                                });
                              } catch (e) {
                                debugPrint("Taksi sargyt kayit hatasi: $e");
                              }

                              if (ctx.mounted) {
                                Navigator.of(ctx).pop();
                              }
                              if (context.mounted) {
                                _showBookingSuccessDialog(context, driver, isRu, isTr, record: record);
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: accentYellow,
                              foregroundColor: darkPurple,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.local_taxi_rounded, size: 20, color: darkPurple),
                                const SizedBox(width: 6),
                                Text(
                                  isRu ? "Вызвать такси" : (isTr ? "Taksiyi Çağır" : "Taksini çagyr"),
                                  style: GoogleFonts.nunito(fontSize: 15, fontWeight: FontWeight.w900, color: darkPurple),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // 🎉 Başarı Bildirimi
  void _showBookingSuccessDialog(BuildContext context, TaxiDriver driver, bool isRu, bool isTr, {TaxiCallRecord? record}) {
    showDialog(
      context: context,
      useRootNavigator: true,
      barrierColor: Colors.transparent,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: accentYellow.withValues(alpha: 0.25), shape: BoxShape.circle),
              child: const Icon(Icons.check_circle_rounded, color: Color(0xFFD97706), size: 48),
            ),
            const SizedBox(height: 16),
            Text(
              isRu ? "Такси вызвано!" : (isTr ? "Taksi Çağrıldı!" : "Taksi çagyryldy!"),
              style: GoogleFonts.nunito(fontSize: 19, fontWeight: FontWeight.w900, color: const Color(0xFF0F172A)),
            ),
            const SizedBox(height: 8),
            Text(
              isRu
                  ? "${driver.name} уже выезжает к вам на ${driver.carModel} (${driver.carPlate}). Прибудет через ~${driver.arrivalMinutes} мин."
                  : (isTr
                      ? "${driver.name} ${driver.carModel} (${driver.carPlate}) aracıyla yola çıktı. Tahmini ~${driver.arrivalMinutes} dk içinde yanınızda."
                      : "${driver.name} ${driver.carModel} (${driver.carPlate}) awtoulagy bilen size tarap ugrady. ~${driver.arrivalMinutes} minutda geler."),
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(fontSize: 13, color: const Color(0xFF475569), height: 1.4),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _makePhoneCall(driver.phone);
                    },
                    icon: const Icon(Icons.phone_in_talk_rounded, size: 16, color: primaryPurple),
                    label: Text(isRu ? "Связаться" : (isTr ? "Sürücüyü Ara" : "Sürüjä jaň et"), style: GoogleFonts.nunito(fontWeight: FontWeight.w800, color: primaryPurple)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: primaryPurple),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryPurple,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(isRu ? "Понятно" : (isTr ? "Tamam" : "Bolýar"), style: GoogleFonts.nunito(fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // 📜 4. Taksi Çagyryş Geçmişi Modalı
  void _showBookingHistoryDialog(BuildContext context, bool isRu, bool isTr) {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.82,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).padding.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 16),

              // Başlık ve İkon
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: accentYellow.withValues(alpha: 0.25),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.history_rounded, color: darkPurple, size: 26),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isRu ? "История вызовов такси" : (isTr ? "Taksi Çağrı Geçmişi" : "Taksi çagyryş geçmişi"),
                          style: GoogleFonts.nunito(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          isRu ? "Ваши предыдущие поездки и вызовы" : (isTr ? "Önceki taksi çağrılarınız ve güzergahlar" : "Öň çagyran taksileriňiz we ugurlaryňyz"),
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              const SizedBox(height: 10),

              // Liste
              Expanded(
                child: FutureBuilder<List<TaxiCallRecord>>(
                  future: _getTaxiCallHistory(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: primaryPurple));
                    }

                    final records = snapshot.data ?? [];
                    if (records.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFF8FAFC),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.history_toggle_off_rounded, size: 48, color: Color(0xFF94A3B8)),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                isRu ? "История пуста" : (isTr ? "Henüz Çağrı Yok" : "Heniz hiç hili taksi çagyrmadyňyz"),
                                style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w800, color: const Color(0xFF334155)),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                isRu
                                    ? "Когда вы вызовете такси, оно появится в этом списке"
                                    : (isTr ? "Taksi çağırdığınızda detaylar burada saklanacaktır" : "Taksi çagyranyňyzda maglumatlar awtomatiki şu ýerde saklanar"),
                                textAlign: TextAlign.center,
                                style: GoogleFonts.nunito(fontSize: 12.5, color: const Color(0xFF64748B)),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      physics: const BouncingScrollPhysics(),
                      itemCount: records.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final rec = records[index];
                        final dateStr = "${rec.timestamp.day.toString().padLeft(2, '0')}.${rec.timestamp.month.toString().padLeft(2, '0')}.${rec.timestamp.year} ${rec.timestamp.hour.toString().padLeft(2, '0')}:${rec.timestamp.minute.toString().padLeft(2, '0')}";

                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: _buildDriverImage(rec.imageAsset, size: 42),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          rec.driverName,
                                          style: GoogleFonts.nunito(fontSize: 15, fontWeight: FontWeight.w900, color: const Color(0xFF0F172A)),
                                        ),
                                        Text(
                                          '${rec.carModel} • ${rec.carPlate}',
                                          style: GoogleFonts.nunito(fontSize: 11.5, color: const Color(0xFF64748B)),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: accentYellow.withValues(alpha: 0.25),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      rec.price,
                                      style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w900, color: darkPurple),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              const Divider(height: 1, color: Color(0xFFE2E8F0)),
                              const SizedBox(height: 8),

                              // Güzergah
                              Row(
                                children: [
                                  const Icon(Icons.circle, size: 8, color: greenAvailable),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      rec.from,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.nunito(fontSize: 12, color: const Color(0xFF334155), fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.location_on_rounded, size: 10, color: redBusy),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      rec.to,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.nunito(fontSize: 12, color: const Color(0xFF334155), fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                ],
                              ),
                              if (rec.note.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  '💬 ${rec.note}',
                                  style: GoogleFonts.nunito(fontSize: 11, fontStyle: FontStyle.italic, color: const Color(0xFF64748B)),
                                ),
                              ],
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    dateStr,
                                    style: GoogleFonts.nunito(fontSize: 11, color: const Color(0xFF94A3B8)),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      // ⭐ Baha / Puan Butonu & Rozeti
                                      if (rec.userRating != null)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFEF3C7),
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(color: const Color(0xFFFDE68A)),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(Icons.star_rounded, size: 13, color: Color(0xFFD97706)),
                                              const SizedBox(width: 3),
                                              Text(
                                                '${rec.userRating!.toStringAsFixed(0)}/5',
                                                style: GoogleFonts.nunito(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w900,
                                                  color: const Color(0xFF92400E),
                                                ),
                                              ),
                                            ],
                                          ),
                                        )
                                      else
                                        InkWell(
                                          onTap: () {
                                            _showTaxiRatingModal(context, rec, isRu, isTr, () {
                                              setModalState(() {});
                                              if (mounted) setState(() {});
                                            });
                                          },
                                          borderRadius: BorderRadius.circular(8),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFFEF3C7),
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.5)),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(Icons.star_rounded, size: 13, color: Color(0xFFD97706)),
                                                const SizedBox(width: 3),
                                                Text(
                                                  isRu ? "Оценить" : (isTr ? "Puan Ver" : "Baha ber"),
                                                  style: GoogleFonts.nunito(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w800,
                                                    color: const Color(0xFF92400E),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),

                                      if (rec.driverPhone.isNotEmpty) ...[
                                        const SizedBox(width: 6),
                                        InkWell(
                                          onTap: () {
                                            Navigator.pop(ctx);
                                            _makePhoneCall(rec.driverPhone);
                                          },
                                          borderRadius: BorderRadius.circular(8),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: primaryPurple.withValues(alpha: 0.1),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(Icons.phone_rounded, size: 12, color: primaryPurple),
                                                const SizedBox(width: 4),
                                                Text(
                                                  isRu ? "Позвонить" : (isTr ? "Ara" : "Jaň et"),
                                                  style: GoogleFonts.nunito(fontSize: 11.5, fontWeight: FontWeight.w800, color: primaryPurple),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ⭐ Taksi Bahalandyrma (Puan Verme) Modaly
  void _showTaxiRatingModal(
    BuildContext context,
    TaxiCallRecord record,
    bool isRu,
    bool isTr,
    VoidCallback onRated,
  ) {
    int selectedRating = 5;
    final reviewCtrl = TextEditingController();
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bCtx) => StatefulBuilder(
        builder: (ctx, setRatingState) {
          final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;

          String ratingDesc;
          switch (selectedRating) {
            case 5:
              ratingDesc = isRu ? "Отлично! 🤩" : (isTr ? "Mükemmel! 🤩" : "Gaty gowy / Ajaýyp! 🤩");
              break;
            case 4:
              ratingDesc = isRu ? "Хорошо 👍" : (isTr ? "İyi 👍" : "Gowy hyzmat 👍");
              break;
            case 3:
              ratingDesc = isRu ? "Нормально 🙂" : (isTr ? "Orta 🙂" : "Ortaça 🙂");
              break;
            case 2:
              ratingDesc = isRu ? "Плохо 😕" : (isTr ? "Kötü 😕" : "Kanagatlanarsyz 😕");
              break;
            default:
              ratingDesc = isRu ? "Ужасно 😞" : (isTr ? "Çok Kötü 😞" : "Gaty erbet 😞");
          }

          final quickTags = [
            isRu ? "Вовремя ⏱️" : (isTr ? "Zamanında geldi ⏱️" : "Wagtynda geldi ⏱️"),
            isRu ? "Чистая машина ✨" : (isTr ? "Temiz araç ✨" : "Arassa ulag ✨"),
            isRu ? "Вежливый водитель 🤝" : (isTr ? "Kibar sürücü 🤝" : "Sypaýy sürüji 🤝"),
            isRu ? "Безопасная езда 🚗" : (isTr ? "Güvenli sürüş 🚗" : "Ýumşak sürüş 🚗"),
            isRu ? "Доступная цена 💳" : (isTr ? "Uygun fiyat 💳" : "Amatly nyrh 💳"),
          ];

          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            padding: EdgeInsets.fromLTRB(20, 16, 20, bottomInset > 0 ? bottomInset + 16 : MediaQuery.of(ctx).padding.bottom + 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Sürücü Özeti
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: _buildDriverImage(record.imageAsset, size: 50),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              record.driverName,
                              style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w900, color: const Color(0xFF0F172A)),
                            ),
                            Text(
                              '${record.carModel} • ${record.carPlate}',
                              style: GoogleFonts.nunito(fontSize: 12, color: const Color(0xFF64748B)),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.star_rounded, size: 16, color: Color(0xFFD97706)),
                            const SizedBox(width: 2),
                            Text(
                              '$selectedRating.0',
                              style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w900, color: const Color(0xFF92400E)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),
                  const Divider(height: 1, color: Color(0xFFF1F5F9)),
                  const SizedBox(height: 16),

                  Text(
                    isRu ? "Как прошла ваша поездка?" : (isTr ? "Yolculuğunuz nasıl geçti?" : "Ýolagçylygyňyz nähili geçdi?"),
                    style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w900, color: const Color(0xFF0F172A)),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isRu ? "Поставьте оценку водителю" : (isTr ? "Sürücüye puan vererek değerlendirin" : "Sürüjä baha berip, hyzmaty kämilleşdiriň"),
                    style: GoogleFonts.nunito(fontSize: 12.5, color: const Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 16),

                  // 5 Yıldız (Büyük, tıklanabilir)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (starIndex) {
                      final starVal = starIndex + 1;
                      final isFilled = starVal <= selectedRating;
                      return IconButton(
                        iconSize: 42,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          setRatingState(() => selectedRating = starVal);
                        },
                        icon: Icon(
                          isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
                          color: isFilled ? const Color(0xFFF59E0B) : const Color(0xFFCBD5E1),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 4),

                  Text(
                    ratingDesc,
                    style: GoogleFonts.nunito(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFFD97706),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Hızlı Yorum Çipleri
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: quickTags.map((tag) {
                      final isSelected = reviewCtrl.text.contains(tag);
                      return ActionChip(
                        label: Text(tag, style: GoogleFonts.nunito(fontSize: 11.5, fontWeight: FontWeight.w700)),
                        backgroundColor: isSelected ? const Color(0xFFEDE9FE) : const Color(0xFFF1F5F9),
                        labelStyle: TextStyle(
                          color: isSelected ? primaryPurple : const Color(0xFF475569),
                        ),
                        side: BorderSide(
                          color: isSelected ? primaryPurple.withValues(alpha: 0.5) : const Color(0xFFE2E8F0),
                        ),
                        onPressed: () {
                          setRatingState(() {
                            if (isSelected) {
                              reviewCtrl.text = reviewCtrl.text.replaceAll('$tag ', '').replaceAll(tag, '').trim();
                            } else {
                              if (reviewCtrl.text.isNotEmpty) {
                                reviewCtrl.text += ' $tag';
                              } else {
                                reviewCtrl.text = tag;
                              }
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),

                  // İsteğe bağlı not alanı
                  TextField(
                    controller: reviewCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: isRu ? "Дополнительный отзыв (по желанию)..." : (isTr ? "Eklemek istediğiniz not (isteğe bağlı)..." : "Goşmaça teswiriňiz (islege görä)..."),
                      hintStyle: GoogleFonts.nunito(fontSize: 12, color: const Color(0xFF94A3B8)),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: primaryPurple, width: 1.5),
                      ),
                    ),
                    style: GoogleFonts.nunito(fontSize: 13, color: const Color(0xFF0F172A)),
                  ),
                  const SizedBox(height: 20),

                  // Puanı Gönder Butonu
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: isSubmitting
                          ? null
                          : () async {
                              HapticFeedback.heavyImpact();
                              setRatingState(() => isSubmitting = true);
                              await _updateTaxiRatingInHistoryAndFirestore(
                                record: record,
                                rating: selectedRating.toDouble(),
                                reviewText: reviewCtrl.text.trim(),
                              );
                              if (ctx.mounted) {
                                Navigator.pop(ctx);
                              }
                              onRated();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Row(
                                      children: [
                                        const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            isRu
                                                ? "Оценка $selectedRating.0 успешно сохранена! Рейтинг такси обновлен ⭐"
                                                : (isTr
                                                    ? "$selectedRating.0 puanınız kaydedildi! Taksinin puanı güncellendi ⭐"
                                                    : "$selectedRating.0 bahaňyz kabul edildi! Taksi reýtingi täzelendi ⭐"),
                                            style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
                                          ),
                                        ),
                                      ],
                                    ),
                                    backgroundColor: const Color(0xFF10B981),
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryPurple,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: isSubmitting
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Text(
                              isRu ? "Подтвердить оценку" : (isTr ? "Puanı Onayla" : "Baha bermegi tassykla"),
                              style: GoogleFonts.nunito(fontSize: 15, fontWeight: FontWeight.w900),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildQuickDestChip(String label, VoidCallback onTap) {
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Text(label, style: GoogleFonts.nunito(fontSize: 11.5, fontWeight: FontWeight.w700, color: const Color(0xFF475569))),
      ),
    );
  }

  Widget _buildCarTypeChip(String id, String label, String selectedId, ValueChanged<String> onSelect) {
    final isSelected = id == selectedId;
    return Expanded(
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onSelect(id);
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? primaryPurple : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isSelected ? primaryPurple : const Color(0xFFE2E8F0)),
          ),
          child: Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
              color: isSelected ? Colors.white : const Color(0xFF475569),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    Color? iconColor,
    String? hint,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.nunito(fontSize: 12.5, fontWeight: FontWeight.w800, color: const Color(0xFF334155)),
        ),
        const SizedBox(height: 5),
        Container(
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            style: GoogleFonts.nunito(fontSize: 13.5, fontWeight: FontWeight.w700, color: const Color(0xFF0F172A)),
            decoration: InputDecoration(
              prefixIcon: Icon(icon, size: 20, color: iconColor ?? primaryPurple),
              hintText: hint,
              hintStyle: GoogleFonts.nunito(fontSize: 13, color: const Color(0xFF94A3B8)),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    final isRu = lang.selectedLang == 'RU';
    final isTr = lang.selectedLang == 'TR';
    final regionProv = Provider.of<RegionProvider>(context);
    final addressProv = Provider.of<AddressProvider>(context);

    final currentCity = addressProv.defaultAddress?.city ?? regionProv.selectedGuestRegion ?? 'Balkanabat';
    final currentDistrict = addressProv.defaultAddress?.district ?? '';
    final locationDisplay = currentDistrict.isNotEmpty ? '$currentCity, $currentDistrict' : currentCity;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: backgroundLight,
        body: Builder(
          builder: (context) {
            // Firestore taksileri, Dukkanlar taksi şirketleri ve varsayılan filoyu birleştiriyoruz
            final Map<String, TaxiDriver> driversMap = {};
            for (var d in _defaultDrivers) {
              driversMap[d.id] = d;
            }
            for (var d in _taksilerDocs.values) {
              driversMap[d.id] = d;
            }
            for (var d in _dukkanlarDocs.values) {
              driversMap[d.id] = d;
            }

            final allDrivers = driversMap.values.toList();

            // Konuma ve Bölgeye Göre Filtreleme (Restoranlar & Su gibi)
            final normCurrentCity = RegionFilterHelper.normalize(currentCity);
            final normCurrentDistrict = currentDistrict.isNotEmpty ? RegionFilterHelper.normalize(currentDistrict) : '';

            final regionMatchedDrivers = allDrivers.where((d) {
              if (normCurrentCity.isEmpty && normCurrentDistrict.isEmpty) return true;

              final normCity = RegionFilterHelper.normalize(d.city);
              final normLocation = RegionFilterHelper.normalize(d.locationName);
              final normDistricts = d.deliveryDistricts.map((item) => RegionFilterHelper.normalize(item)).toList();

              // 1. Etrap / İlçe eşleşmesi
              if (normCurrentDistrict.isNotEmpty) {
                if (normDistricts.any((dist) => dist == normCurrentDistrict || dist.contains(normCurrentDistrict) || normCurrentDistrict.contains(dist))) {
                  return true;
                }
                if (normCity == normCurrentDistrict || normLocation.contains(normCurrentDistrict)) {
                  return true;
                }
              }

              // 2. Şehir / Welaýat eşleşmesi
              if (normCity == normCurrentCity ||
                  normCity.contains(normCurrentCity) ||
                  normCurrentCity.contains(normCity) ||
                  normLocation.contains(normCurrentCity) ||
                  normDistricts.any((dist) => dist == normCurrentCity || dist.contains(normCurrentCity))) {
                return true;
              }

              return false;
            }).toList();

            // Boşta ve Dolu Sayıları
            final availableCount = regionMatchedDrivers.where((d) => d.isAvailable).length;
            final busyCount = regionMatchedDrivers.where((d) => !d.isAvailable).length;

            // Filtreleme (Arama ve Tarife)
            final filteredDrivers = regionMatchedDrivers.where((d) {
              final matchesSearch = _searchQuery.isEmpty ||
                  d.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                  d.carModel.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                  d.locationName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                  d.carPlate.toLowerCase().contains(_searchQuery.toLowerCase());

              if (!matchesSearch) return false;

              if (_selectedFilter == 'available') {
                return d.isAvailable;
              } else if (_selectedFilter == 'standart') {
                return d.carType == 'standart';
              } else if (_selectedFilter == 'komfort') {
                return d.carType == 'komfort' || d.carType == 'yuk';
              }

              return true;
            }).toList();

            // Boşta olanlar en üstte görünsün
            filteredDrivers.sort((a, b) {
              if (a.isAvailable && !b.isAvailable) return -1;
              if (!a.isAvailable && b.isAvailable) return 1;
              return a.arrivalMinutes.compareTo(b.arrivalMinutes);
            });

            return Column(
              children: [
                // 🟣 1. MOR - SARI APPBAR
                _buildAppBar(context, locationDisplay, isRu, isTr, regionMatchedDrivers),

                // 🔍 2. İÇERİK
                Expanded(
                  child: CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      // Arama Çubuğu
                      SliverToBoxAdapter(
                        child: _buildSearchBar(locationDisplay, isRu, isTr),
                      ),

                      // ⚠️ Nazik Bakım / Wagtlaýynça Elýeterli Däl Bilgilendirme Kartı
                      SliverToBoxAdapter(
                        child: _buildMaintenanceInfoCard(isRu, isTr),
                      ),

                      // 🏷️ Canlı Durum Özeti
                      SliverToBoxAdapter(
                        child: _buildHeroLiveStatusBanner(context, locationDisplay, availableCount, busyCount, isRu, isTr),
                      ),

                      // 🔘 Filtre Sekmeleri
                      SliverToBoxAdapter(
                        child: _buildFilterChipsRow(availableCount, isRu, isTr),
                      ),

                      // 🏢 Liste Başlığı
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: primaryPurple.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.local_taxi_rounded, size: 18, color: primaryPurple),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                isRu ? "Такси на линии" : (isTr ? "Hattaki Taksiler" : "Ýoldaky taksiler"),
                                style: GoogleFonts.nunito(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: const Color(0xFFE2E8F0)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: const BoxDecoration(color: greenAvailable, shape: BoxShape.circle),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      "$availableCount ${isRu ? "свободны" : (isTr ? "boşta" : "boşda")}",
                                      style: GoogleFonts.nunito(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: greenAvailable,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // 🚗 Taksi Kartları Listesi
                      if (filteredDrivers.isEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 24),
                            child: Column(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: const BoxDecoration(color: Color(0xFFEDE9FE), shape: BoxShape.circle),
                                  child: const Icon(Icons.car_rental_rounded, size: 48, color: primaryPurple),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  isRu ? "Такси не найдено" : (isTr ? "Taksi Bulunamadı" : "Taksi tapylmady"),
                                  style: GoogleFonts.nunito(fontSize: 17, fontWeight: FontWeight.w800, color: const Color(0xFF1E1B4B)),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  isRu ? "Попробуйте изменить регион или фильтры" : (isTr ? "Bölgenizi veya filtrenizi değiştirmeyi deneyin" : "Sebitiňizi ýa-da süzgüçleri üýtgedip görüň"),
                                  style: GoogleFonts.nunito(fontSize: 13, color: const Color(0xFF64748B)),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final driver = filteredDrivers[index];
                                return _buildDriverCard(context, driver, locationDisplay, isRu, isTr);
                              },
                              childCount: filteredDrivers.length,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // 🟣 APPBAR
  Widget _buildAppBar(
    BuildContext context,
    String userAddress,
    bool isRu,
    bool isTr,
    List<TaxiDriver> allDrivers,
  ) {
    final topPadding = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      color: primaryPurple,
      padding: EdgeInsets.fromLTRB(16, topPadding + 8, 16, 14),
      child: Row(
        children: [
          // Geri Butonu
          InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: Colors.white),
            ),
          ),
          const SizedBox(width: 12),

          // gelsin taxi Başlığı
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'gelsin',
                      style: GoogleFonts.nunito(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: accentYellow,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'taxi',
                        style: GoogleFonts.nunito(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: darkPurple,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                InkWell(
                  onTap: () => RegionSelectionDialog.show(context),
                  borderRadius: BorderRadius.circular(6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.location_on_rounded, size: 14, color: Colors.white),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          userAddress,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.nunito(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withValues(alpha: 0.95),
                          ),
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: Colors.white70),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Çagyrylan Taksiler Geçmişi Butonu
          InkWell(
            onTap: () => _showBookingHistoryDialog(context, isRu, isTr),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.history_rounded, size: 16, color: accentYellow),
                  const SizedBox(width: 4),
                  Text(
                    isRu ? "История" : (isTr ? "Geçmiş" : "Geçmiş"),
                    style: GoogleFonts.nunito(fontSize: 11.5, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 🔍 ARAMA ÇUBUĞU
  Widget _buildSearchBar(String userAddress, bool isRu, bool isTr) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: primaryPurple.withValues(alpha: 0.06),
              blurRadius: 14,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (val) {
            setState(() {
              _searchQuery = val;
            });
          },
          style: GoogleFonts.nunito(fontSize: 13.5, fontWeight: FontWeight.w600, color: const Color(0xFF0F172A)),
          decoration: InputDecoration(
            hintText: isRu
                ? "Поиск по водителю, марке авто или району..."
                : (isTr ? "Sürücü, araç veya bölge ara..." : "$userAddress boýunça taksi gözle..."),
            hintStyle: GoogleFonts.nunito(fontSize: 13, color: const Color(0xFF64748B)),
            prefixIcon: const Icon(Icons.search_rounded, size: 21, color: primaryPurple),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded, size: 17, color: Color(0xFF64748B)),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
      ),
    );
  }

  // 🏷️ CANLI DURUM BANNERI
  Widget _buildHeroLiveStatusBanner(
    BuildContext context,
    String currentCity,
    int availableCount,
    int busyCount,
    bool isRu,
    bool isTr,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF531ABF), Color(0xFF6B21A8), Color(0xFF3F1393)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: primaryPurple.withValues(alpha: 0.28),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Canlı Gösterge
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: greenAvailable,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.circle, size: 7, color: Colors.white),
                                const SizedBox(width: 4),
                                Text(
                                  isRu ? "В ЭФИРЕ" : (isTr ? "CANLI" : "GÖNI ÝAÝLYMDA"),
                                  style: GoogleFonts.nunito(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 0.5),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$availableCount ${isRu ? "свободных" : (isTr ? "boş" : "boş")} • $busyCount ${isRu ? "занятых" : (isTr ? "dolu" : "doly")}',
                            style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white.withValues(alpha: 0.9)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isRu
                            ? "Быстрое такси в $currentCity"
                            : (isTr ? "$currentCity'da En Hızlı Taksi" : "$currentCity şäherinde iň tiz taksi"),
                        style: GoogleFonts.nunito(fontSize: 16.5, fontWeight: FontWeight.w900, color: Colors.white),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isRu
                            ? "Смотрите кто свободен и вызывайте в 1 клик!"
                            : (isTr ? "Boşta olan sürücüyü görün, tek tıkla çağırın!" : "Kim boşda göriň we bir basyşda çagyryň!"),
                        style: GoogleFonts.nunito(fontSize: 12, color: Colors.white.withValues(alpha: 0.9)),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 82,
                  height: 82,
                  child: Image.asset('assets/images/hd_clean_ill_taxi.png', fit: BoxFit.contain),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // 🔘 FİLTRE ÇİPLERİ
  Widget _buildFilterChipsRow(int availableCount, bool isRu, bool isTr) {
    final filters = [
      {'id': 'all', 'label': isRu ? '🌟 Все такси' : (isTr ? '🌟 Tüm Taksiler' : '🌟 Ähli taksiler')},
      {'id': 'available', 'label': isRu ? '🟢 Свободные ($availableCount)' : (isTr ? '🟢 Sadece Boştakiler ($availableCount)' : '🟢 Diňe Boşdakylar ($availableCount)')},
      {'id': 'standart', 'label': isRu ? '🚕 Стандарт' : (isTr ? '🚕 Standart' : '🚕 Standart')},
      {'id': 'komfort', 'label': isRu ? '🚘 Комфорт & Багаж' : (isTr ? '🚘 Konfor & Geniş' : '🚘 Komfort & Ýük')},
    ];

    return Container(
      height: 42,
      margin: const EdgeInsets.only(top: 4, bottom: 2),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, idx) {
          final f = filters[idx];
          final isSelected = _selectedFilter == f['id'];

          return InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _selectedFilter = f['id']!);
            },
            borderRadius: BorderRadius.circular(20),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: isSelected ? primaryPurple : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: isSelected ? primaryPurple : const Color(0xFFE2E8F0)),
              ),
              child: Center(
                child: Text(
                  f['label']!,
                  style: GoogleFonts.nunito(
                    fontSize: 12.5,
                    fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                    color: isSelected ? accentYellow : const Color(0xFF334155),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // 🚗 SÜRÜCÜ KARTI
  Widget _buildDriverCard(
    BuildContext context,
    TaxiDriver driver,
    String defaultAddress,
    bool isRu,
    bool isTr,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: driver.isAvailable ? greenAvailable.withValues(alpha: 0.3) : const Color(0xFFE2E8F0),
          width: driver.isAvailable ? 1.4 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: driver.isAvailable ? greenAvailable.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.02),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Araba Görseli
                Container(
                  width: 72,
                  height: 72,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _buildDriverImage(driver.imageAsset, size: 72),
                  ),
                ),
                const SizedBox(width: 12),

                // Bilgiler
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Sürücü Adı & Durum Rozeti
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              driver.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.nunito(fontSize: 15.5, fontWeight: FontWeight.w900, color: const Color(0xFF0F172A)),
                            ),
                          ),
                          // Canlı Boş / Dolu Rozeti
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: driver.isAvailable ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: driver.isAvailable ? const Color(0xFF86EFAC) : const Color(0xFFFCA5A5)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: driver.isAvailable ? greenAvailable : redBusy,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  driver.isAvailable
                                      ? (isRu ? "Свободен" : (isTr ? "Boşta" : "Boşda"))
                                      : (isRu ? "Занят" : (isTr ? "Dolu" : "Doly")),
                                  style: GoogleFonts.nunito(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color: driver.isAvailable ? const Color(0xFF166534) : const Color(0xFF991B1B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),

                      // Araç Modeli & Plaka
                      Text(
                        '${driver.carModel} • ${driver.carPlate}',
                        style: GoogleFonts.nunito(fontSize: 12.5, fontWeight: FontWeight.w700, color: const Color(0xFF475569)),
                      ),
                      const SizedBox(height: 6),

                      // Konum ve Puan
                      Row(
                        children: [
                          // Rating
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(6)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.star_rounded, size: 12, color: Color(0xFFD97706)),
                                const SizedBox(width: 2),
                                Text('${driver.rating}', style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w800, color: const Color(0xFF92400E))),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),

                          // Varış Süresi
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(6)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.access_time_rounded, size: 11, color: Color(0xFF475569)),
                                const SizedBox(width: 3),
                                Text(
                                  driver.isAvailable ? '~${driver.arrivalMinutes} min' : (isRu ? 'В пути' : (isTr ? 'Yolda' : 'Ýolda')),
                                  style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w700, color: const Color(0xFF334155)),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),

                          // Tahmini Fiyat
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: primaryPurple.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(6)),
                            child: Text(
                              driver.priceEstimate,
                              style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w800, color: primaryPurple),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Bulunduğu Yer Satırı
            Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 14, color: Color(0xFF64748B)),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    driver.locationName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.nunito(fontSize: 11.5, color: const Color(0xFF64748B)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1, color: Color(0xFFF1F5F9)),
            const SizedBox(height: 10),

            // Aksiyon Butonları (Ara ve Çağır)
            Row(
              children: [
                // Doğrudan Ara Butonu
                InkWell(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    _showMaintenanceNotice();
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.phone_in_talk_rounded, size: 16, color: Color(0xFF0F172A)),
                        const SizedBox(width: 5),
                        Text(
                          isRu ? "Позвонить" : (isTr ? "Ara" : "Jaň et"),
                          style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A)),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                // Taksi Çağır Butonu
                Expanded(
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      _showMaintenanceNotice();
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: driver.isAvailable ? accentYellow : const Color(0xFFEDE9FE),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: driver.isAvailable
                            ? [
                                BoxShadow(
                                  color: accentYellow.withValues(alpha: 0.5),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.local_taxi_rounded, size: 16, color: driver.isAvailable ? darkPurple : primaryPurple),
                          const SizedBox(width: 6),
                          Text(
                            isRu ? "Вызвать такси" : (isTr ? "Taksiyi Çağır" : "Taksini çagyr"),
                            style: GoogleFonts.nunito(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                              color: driver.isAvailable ? darkPurple : primaryPurple,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
