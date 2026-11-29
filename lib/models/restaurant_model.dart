import 'delivery_zone_model.dart';
import '../utils/distance_helper.dart';

// ✅ FOOD MODELİ
class Food {
  final String id; // ✅ Ürünleri tekil saptamak için ID eklendi
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  final bool isCampaign; // ✅ Kampanyalı mı
  final double? oldPrice; // ✅ Eski fiyatı
  final bool isDailyOffer; // ✅ Günün teklifi mi
  final String category; // ✅ Kategori bilgisi (Pizza, Döner, Çorba, İçecek vb.)
  final bool isAvailable; // ✅ Ürün satışta/stokta mı (Kapalı/Açık)
  final bool inStock; // ✅ Stok durumu
  final int stock; // ✅ Stok adedi

  Food({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    this.isCampaign = false,
    this.oldPrice,
    this.isDailyOffer = false,
    this.category = '',
    this.isAvailable = true,
    this.inStock = true,
    this.stock = 1,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'price': price,
    'imageUrl': imageUrl,
    'isCampaign': isCampaign,
    'oldPrice': oldPrice,
    'isDailyOffer': isDailyOffer,
    'category': category,
    'isAvailable': isAvailable,
    'inStock': inStock,
    'stock': stock,
  };

  factory Food.fromJson(Map<String, dynamic> json) {
    final bool rawAvail = json['isAvailable'] != false &&
        json['inStock'] != false &&
        (json['stock'] == null || (num.tryParse(json['stock'].toString()) ?? 1) > 0);
    final String statusStr = (json['status'] ?? '').toString().toLowerCase().trim();
    final bool statusClosed = statusStr == 'closed' || statusStr == 'kapali' || statusStr == 'kapalı' || statusStr == 'yapyk' || statusStr == 'ýapyk';
    final bool calculatedAvail = rawAvail && !statusClosed;

    return Food(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? json['İsim']?.toString() ?? '',
      description: json['description']?.toString() ?? json['Açıklama']?.toString() ?? '',
      price: (json['price'] as num?)?.toDouble() ?? (double.tryParse(json['Fiyat']?.toString() ?? '') ?? 0.0),
      imageUrl: json['imageUrl']?.toString() ?? json['image_url']?.toString() ?? json['Resim']?.toString() ?? '',
      isCampaign: json['isCampaign'] == true || json['is_campaign'] == true || json['kampanya'] == true,
      oldPrice: (json['oldPrice'] as num?)?.toDouble(),
      isDailyOffer: json['isDailyOffer'] == true,
      category: json['category']?.toString() ?? json['kategori']?.toString() ?? json['Kategori']?.toString() ?? '',
      isAvailable: calculatedAvail,
      inStock: calculatedAvail,
      stock: (json['stock'] as num?)?.toInt() ?? (int.tryParse(json['stock']?.toString() ?? '') ?? (calculatedAvail ? 1 : 0)),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Food && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

// ✅ ÜRÜN VE RESTORAN İLİŞKİSİ MODELİ
class FoodWithRestaurant {
  final Food food;
  final String restaurantId;
  final String restaurantName;
  final double? minOrderAmount;
  final bool restaurantIsOpen;
  final String? deliveryTime;

  FoodWithRestaurant({
    required this.food,
    required this.restaurantId,
    required this.restaurantName,
    this.minOrderAmount,
    this.restaurantIsOpen = true,
    this.deliveryTime,
  });

  Map<String, dynamic> toJson() => {
    'food': food.toJson(),
    'restaurantId': restaurantId,
    'restaurantName': restaurantName,
    'minOrderAmount': minOrderAmount,
    'restaurantIsOpen': restaurantIsOpen,
    'deliveryTime': deliveryTime,
  };

  factory FoodWithRestaurant.fromJson(Map<String, dynamic> json) => FoodWithRestaurant(
    food: Food.fromJson(json['food']),
    restaurantId: json['restaurantId'] ?? '',
    restaurantName: json['restaurantName'] ?? '',
    minOrderAmount: (json['minOrderAmount'] as num?)?.toDouble(),
    restaurantIsOpen: json['restaurantIsOpen'] ?? true,
    deliveryTime: json['deliveryTime'],
  );
}

// ✅ RESTAURANT MODELİ
class Restaurant {
  final String id;
  final String? docId;
  final String? phone;
  final String? mugutId;
  final String name;
  final String imageUrl;
  final String rating;
  final String deliveryTime;
  final String category;
  final double minOrderAmount;
  bool isFavorite;
  final List<Food> menu;
  final bool isOpen;
  final String? openingTime;
  final String? closingTime;
  final double? latitude;
  final double? longitude;
  final String city;
  final String address;
  final List<String> deliveryDistricts;
  final List<DeliveryZone> deliveryZones;
  final double deliveryFee;
  final int reviewCount;
  final bool isTrending;
  final bool specialOfferActive;
  final String? specialOfferText;
  final double? specialOfferMinAmount;
  final double? specialOfferDiscount;
  final String? specialOfferType;
  final String businessType;

  bool get isMarket =>
      businessType.toLowerCase() == 'market' ||
      id.toLowerCase() == 'gelsin_market' ||
      id == '+99364550001' ||
      (docId != null && (docId == '+99364550001' || docId == 'gelsin_market')) ||
      category.toLowerCase().contains('market') ||
      name.toLowerCase().contains('market');

  bool get isWater =>
      businessType.toLowerCase() == 'su' ||
      businessType.toLowerCase() == 'water' ||
      businessType.toLowerCase() == 'gelsin_su' ||
      id.toLowerCase() == 'gelsin_su' ||
      id.toLowerCase() == 'store_gelsin_su_official' ||
      id == '+99364550003' ||
      (docId != null && (docId == '+99364550003' || docId == 'gelsin_su' || docId == 'store_gelsin_su_official')) ||
      name.toLowerCase().contains('gelsin su') ||
      name.toLowerCase().contains('su paýlaýyş') ||
      name.toLowerCase().contains('suw paýlaýjy');

  bool get isTaxi =>
      businessType.toLowerCase() == 'taxi' ||
      businessType.toLowerCase() == 'taksi' ||
      id.toLowerCase() == 'gelsin_taxi' ||
      id == '+99364550002' ||
      (docId != null && (docId == '+99364550002' || docId == 'gelsin_taxi')) ||
      category.toLowerCase().contains('taxi') ||
      name.toLowerCase().contains('taxi') ||
      name.toLowerCase().contains('taksi');

  Restaurant({
    required this.id,
    this.docId,
    this.phone,
    this.mugutId,
    required this.name,
    required this.imageUrl,
    required this.rating,
    required this.deliveryTime,
    required this.category,
    required this.minOrderAmount,
    required this.menu,
    this.isFavorite = false,
    this.isOpen = true,
    this.openingTime,
    this.closingTime,
    this.latitude,
    this.longitude,
    this.city = 'Aşgabat',
    this.address = '',
    this.deliveryDistricts = const [],
    this.deliveryZones = const [],
    this.deliveryFee = 0.0,
    this.reviewCount = 0,
    this.isTrending = false,
    this.specialOfferActive = false,
    this.specialOfferText,
    this.specialOfferMinAmount,
    this.specialOfferDiscount,
    this.specialOfferType,
    this.businessType = 'restaurant',
  });

  Restaurant copyWith({
    String? id,
    String? docId,
    String? phone,
    String? mugutId,
    String? name,
    String? imageUrl,
    String? rating,
    String? deliveryTime,
    String? category,
    double? minOrderAmount,
    List<Food>? menu,
    bool? isFavorite,
    bool? isOpen,
    String? openingTime,
    String? closingTime,
    double? latitude,
    double? longitude,
    String? city,
    String? address,
    List<String>? deliveryDistricts,
    List<DeliveryZone>? deliveryZones,
    double? deliveryFee,
    int? reviewCount,
    bool? isTrending,
    bool? specialOfferActive,
    String? specialOfferText,
    double? specialOfferMinAmount,
    double? specialOfferDiscount,
    String? specialOfferType,
    String? businessType,
  }) {
    return Restaurant(
      id: id ?? this.id,
      docId: docId ?? this.docId,
      phone: phone ?? this.phone,
      mugutId: mugutId ?? this.mugutId,
      name: name ?? this.name,
      imageUrl: imageUrl ?? this.imageUrl,
      rating: rating ?? this.rating,
      deliveryTime: deliveryTime ?? this.deliveryTime,
      category: category ?? this.category,
      minOrderAmount: minOrderAmount ?? this.minOrderAmount,
      menu: menu ?? this.menu,
      isFavorite: isFavorite ?? this.isFavorite,
      isOpen: isOpen ?? this.isOpen,
      openingTime: openingTime ?? this.openingTime,
      closingTime: closingTime ?? this.closingTime,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      city: city ?? this.city,
      address: address ?? this.address,
      deliveryDistricts: deliveryDistricts ?? this.deliveryDistricts,
      deliveryZones: deliveryZones ?? this.deliveryZones,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      reviewCount: reviewCount ?? this.reviewCount,
      isTrending: isTrending ?? this.isTrending,
      specialOfferActive: specialOfferActive ?? this.specialOfferActive,
      specialOfferText: specialOfferText ?? this.specialOfferText,
      specialOfferMinAmount: specialOfferMinAmount ?? this.specialOfferMinAmount,
      specialOfferDiscount: specialOfferDiscount ?? this.specialOfferDiscount,
      specialOfferType: specialOfferType ?? this.specialOfferType,
      businessType: businessType ?? this.businessType,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'docId': docId,
    'phone': phone,
    'mugutId': mugutId,
    'name': name,
    'imageUrl': imageUrl,
    'rating': rating,
    'deliveryTime': deliveryTime,
    'category': category,
    'minOrderAmount': minOrderAmount,
    'isFavorite': isFavorite,
    'isTrending': isTrending,
    'menu': menu.map((f) => f.toJson()).toList(),
    'isOpen': isOpen,
    'openingTime': openingTime,
    'closingTime': closingTime,
    'latitude': latitude,
    'longitude': longitude,
    'city': city,
    'address': address,
    'deliveryDistricts': deliveryDistricts,
    'deliveryZones': deliveryZones.map((z) => z.toMap()).toList(),
    'deliveryFee': deliveryFee,
    'reviewCount': reviewCount,
    'specialOfferActive': specialOfferActive,
    'specialOfferText': specialOfferText,
    'specialOfferMinAmount': specialOfferMinAmount,
    'specialOfferDiscount': specialOfferDiscount,
    'specialOfferType': specialOfferType,
  };

  factory Restaurant.fromJson(Map<String, dynamic> json) {
    String rawCity = json['city']?.toString() ?? json['region']?.toString() ?? json['saher']?.toString() ?? json['sehir']?.toString() ?? json['welayat']?.toString() ?? json['welaýat']?.toString() ?? json['Bölge']?.toString() ?? '';
    String rawAddress = json['address']?.toString() ?? json['adres']?.toString() ?? '';
    final double? lat = (json['latitude'] as num?)?.toDouble() ?? (json['lat'] as num?)?.toDouble();
    final double? lng = (json['longitude'] as num?)?.toDouble() ?? (json['lng'] as num?)?.toDouble();

    String rawCityLower = rawCity.toLowerCase().replaceAll('ş', 's').replaceAll('ý', 'y').replaceAll('ı', 'i');
    String rawAddressLower = rawAddress.toLowerCase().replaceAll('ş', 's').replaceAll('ý', 'y').replaceAll('ı', 'i');
    
    if (rawCityLower.contains('balkanabat') || rawAddressLower.contains('balkanabat')) {
      rawCity = 'Balkanabat';
    } else if (rawCityLower.contains('turkmenbasi') || rawCityLower.contains('turkmenbasy') || rawCityLower.contains('turkmenbashy') ||
        rawAddressLower.contains('turkmenbasi') || rawAddressLower.contains('turkmenbasy') || rawAddressLower.contains('turkmenbashy')) {
      rawCity = 'Türkmenbaşı';
    } else if (rawCityLower.contains('balkan') || rawAddressLower.contains('balkan')) {
      rawCity = 'Balkan';
    } else if (rawCityLower.contains('serdar') || rawAddressLower.contains('serdar')) {
      rawCity = 'Serdar';
    } else if (rawCityLower.contains('bereket') || rawAddressLower.contains('bereket')) {
      rawCity = 'Bereket';
    } else if (rawCity.isEmpty) {
      if (lng != null && lng < 57.0 && lat != null && lat > 38.0) {
        rawCity = 'Balkan';
      } else {
        rawCity = 'Aşgabat';
      }
    }

    if (rawAddress.isEmpty) {
      rawAddress = rawCity;
    }

    final double parsedDeliveryFee = (json['deliveryFee'] as num?)?.toDouble() ??
        (json['teslimatUcreti'] as num?)?.toDouble() ??
        (json['delivery_fee'] as num?)?.toDouble() ??
        0.0;

    final int parsedReviewCount = (json['reviewCount'] as num?)?.toInt() ??
        (json['review_count'] as num?)?.toInt() ??
        (json['totalReviews'] as num?)?.toInt() ??
        0;

    final List<DeliveryZone> parsedDeliveryZones = [];
    if (json['deliveryZones'] != null && json['deliveryZones'] is List) {
      for (var z in json['deliveryZones']) {
        if (z is Map) {
          final map = Map<String, dynamic>.from(z);
          parsedDeliveryZones.add(DeliveryZone.fromMap(map, map['id']?.toString() ?? ''));
        }
      }
    }

    return Restaurant(
      id: json['id'] ?? '',
      docId: json['docId'],
      phone: json['phone']?.toString(),
      mugutId: json['mugut_id']?.toString() ?? json['mugutId']?.toString(),
      name: json['name'] ?? json['isim'] ?? 'İsimsiz Restoran',
      imageUrl: json['imageUrl'] ?? '',
      rating: json['rating'] ?? '0.0',
      deliveryTime: json['deliveryTime'] ?? '',
      category: json['category'] ?? '',
      minOrderAmount: (json['minOrderAmount'] as num?)?.toDouble() ?? 0.0,
      isFavorite: json['isFavorite'] ?? false,
      menu: (json['menu'] as List<dynamic>?)?.map((f) => Food.fromJson(f)).toList() ?? [],
      isOpen: (json['isOpen'] != false &&
          json['isOpen'] != 'false' &&
          json['isOpen'] != 0 &&
          json['isOpen'] != '0' &&
          json['is_open'] != false &&
          json['is_open'] != 'false' &&
          (json['status'] ?? '').toString().toLowerCase().trim() != 'closed' &&
          (json['status'] ?? '').toString().toLowerCase().trim() != 'kapali' &&
          (json['status'] ?? '').toString().toLowerCase().trim() != 'kapalı' &&
          (json['status'] ?? '').toString().toLowerCase().trim() != 'yapyk' &&
          (json['status'] ?? '').toString().toLowerCase().trim() != 'ýapyk'),
      openingTime: json['openingTime'],
      closingTime: json['closingTime'],
      latitude: lat,
      longitude: lng,
      city: rawCity,
      address: rawAddress,
      deliveryDistricts: (json['deliveryDistricts'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      deliveryZones: parsedDeliveryZones,
      deliveryFee: parsedDeliveryFee,
      reviewCount: parsedReviewCount,
      isTrending: json['isTrending'] == true || json['trend'] == true || json['meshur'] == true,
      specialOfferActive: json['specialOfferActive'] == true || json['hasSpecialOffer'] == true,
      specialOfferText: json['specialOfferText']?.toString() ?? json['special_offer_text']?.toString(),
      specialOfferMinAmount: (json['specialOfferMinAmount'] as num?)?.toDouble() ?? (json['specialOfferMin'] as num?)?.toDouble() ?? (json['special_offer_min'] as num?)?.toDouble() ?? 300.0,
      specialOfferDiscount: (json['specialOfferDiscount'] as num?)?.toDouble() ?? (json['special_offer_discount'] as num?)?.toDouble() ?? 0.0,
      specialOfferType: json['specialOfferType']?.toString() ?? json['special_offer_type']?.toString(),
      businessType: json['businessType']?.toString() ?? 'restaurant',
    );
  }
  DeliveryZone? getActiveZone(double? userLat, double? userLng, {String? userRegion, String? userDistrict}) {
    if (deliveryZones.isEmpty) return null;

    String norm(String s) => s.toLowerCase().trim()
        .replaceAll('ı', 'i')
        .replaceAll('ö', 'o')
        .replaceAll('ü', 'u')
        .replaceAll('ş', 's')
        .replaceAll('ğ', 'g')
        .replaceAll('ç', 'c')
        .replaceAll('ä', 'a')
        .replaceAll('ý', 'y');

    final targetDistrict = norm(userDistrict ?? '');
    final targetRegion = norm(userRegion ?? '');

    // 1. GPS koordinatları ile Poligon kontrolü (En yüksek hassasiyet)
    if (userLat != null && userLng != null) {
      for (var zone in deliveryZones) {
        if (zone.polygonPoints.isNotEmpty) {
          if (DistanceHelper.isPointInPolygon(userLat, userLng, zone.polygonPoints)) {
            return zone;
          }
        }
      }

      // 2. GPS koordinatları ile Yarıçap (Radius) kontrolü
      double rLat = latitude ?? DistanceHelper.getCityCoordinates(city).$1;
      double rLng = longitude ?? DistanceHelper.getCityCoordinates(city).$2;
      double distance = DistanceHelper.calculateDistance(userLat, userLng, rLat, rLng);

      for (var zone in deliveryZones) {
        if (zone.polygonPoints.isEmpty && zone.radius > 0) {
          if (distance <= zone.radius) {
            return zone;
          }
        }
      }
    }

    // 3. Bölge / Etrap İsmi ile Eşleştirme (SADECE harita poligonu veya yarıçapı OLMAYAN sözel bölgeler için)
    // DİKKAT: Haritada poligon çizilmiş bölgeler ASLA isim benzerliğiyle eşleştirilemez!
    if (targetDistrict.isNotEmpty || targetRegion.isNotEmpty) {
      for (var zone in deliveryZones) {
        // Eğer bölgenin zaten haritada poligonu varsa, koordinat kontrolünden geçememişse isimle eşleşemez!
        if (zone.polygonPoints.isNotEmpty || zone.radius > 0) continue;

        final normZone = norm(zone.name);
        if (normZone.isEmpty) continue;
        if (targetDistrict.isNotEmpty && normZone == targetDistrict) {
          return zone;
        }
        if (targetRegion.isNotEmpty && normZone == targetRegion) {
          return zone;
        }
      }
    }

    return null;
  }

  /// Bu restoranın verilen kullanıcı konumuna / adresine teslimat yapıp yapmadığını
  /// tavizsiz kurallarla belirler.
  bool canDeliverTo({
    double? userLat,
    double? userLng,
    String? userRegion,
    String? userDistrict,
    String? userAddress,
  }) {
    String norm(String? s) {
      if (s == null) return '';
      return s.toLowerCase().trim()
          .replaceAll('ı', 'i')
          .replaceAll('ö', 'o')
          .replaceAll('ü', 'u')
          .replaceAll('ş', 's')
          .replaceAll('ğ', 'g')
          .replaceAll('ç', 'c')
          .replaceAll('ä', 'a')
          .replaceAll('ý', 'y')
          .replaceAll('askabat', 'asgabat');
    }

    final normResCity = norm(city);
    final normResAddress = norm(address);
    final normUserReg = norm(userRegion);
    final normUserDist = norm(userDistrict);
    final normUserAddr = norm(userAddress);

    // RESTORAN VE KULLANICI ŞEHİR/İLÇE UYUMSUZLUĞU KONTROLÜ:
    // Örneğin restoran Balkanabat'ta ise, Mary veya Aşgabat'taki bir kullanıcıya ASLA teslimat yapamaz!
    const majorCities = ['asgabat', 'balkanabat', 'turkmenbasi', 'serdar', 'bereket', 'mary', 'dasoguz', 'turkmenabat'];
    
    String? detectedResCity;
    for (final c in majorCities) {
      if (normResCity.contains(c) || normResAddress.contains(c)) {
        detectedResCity = c;
        break;
      }
    }
    
    String? detectedUserCity;
    for (final c in majorCities) {
      if (normUserDist.contains(c) || normUserReg.contains(c) || normUserAddr.contains(c)) {
        detectedUserCity = c;
        break;
      }
    }

    // Şehirler farklı ise (örn: Balkanabat vs Mary/Aşgabat), teslimat İMKANSIZDIR
    if (detectedResCity != null && detectedUserCity != null && detectedResCity != detectedUserCity) {
      return false;
    }

    // 1. ÖNCELİK A: Restoran / Market özel teslimat bölgeleri (poligon / yarıçap) belirlemiş mi?
    if (deliveryZones.isNotEmpty) {
      final activeZone = getActiveZone(userLat, userLng, userRegion: userRegion, userDistrict: userDistrict);
      // EĞER ÖZEL HARİTA BÖLGESİ ÇİZİLMİŞSE, BU BÖLGELER KESİN SINIRDIR!
      // Poligon dışındaki kullanıcılara asla teslimat yapılamaz, genel ilçe listesine düşülemez!
      return activeZone != null;
    }

    // 2. ÖNCELİK B: Restoran teslimat ilçeleri (deliveryDistricts) belirlemiş mi?
    if (deliveryDistricts.isNotEmpty) {
      final normDistricts = deliveryDistricts.map((d) => norm(d)).toList();
      bool matchesDistrict = normDistricts.any((d) =>
          d.isNotEmpty &&
          (d == normUserDist ||
           d == normUserReg ||
           (normUserDist.isNotEmpty && (d.contains(normUserDist) || normUserDist.contains(d))) ||
           (normUserAddr.isNotEmpty && normUserAddr.contains(d))));
      if (matchesDistrict) {
        return true;
      }
    }

    // EĞER RESTORAN ÖZEL BÖLGELER VEYA İLÇELER TANIMLAMIŞSA
    // VE KULLANICI BUNLARIN HİÇBİRİNE GİRMİYORSA -> KESİNLİKLE TESLİMAT YAPMAZ!
    if (deliveryZones.isNotEmpty || deliveryDistricts.isNotEmpty) {
      return false;
    }

    // 3. ÖNCELİK C: Restoran hiçbir özel bölge tanımlamamışsa (Varsayılan Yerel Kural):
    // Aynı şehir içinde olmalı ve yerel kurye menzili içinde (max 6.0 km) bulunmalıdır.
    double? uLat = userLat;
    double? uLng = userLng;
    if (uLat == null || uLng == null) {
      final coords = DistanceHelper.getCityCoordinates(normUserDist.isNotEmpty ? normUserDist : normUserReg);
      uLat = coords.$1;
      uLng = coords.$2;
    }

    double rLat = latitude ?? DistanceHelper.getCityCoordinates(normResCity).$1;
    double rLng = longitude ?? DistanceHelper.getCityCoordinates(normResCity).$2;

    double distKm = DistanceHelper.calculateDistance(uLat, uLng, rLat, rLng);

    // Özel bölge belirtmeyen restoran için maksimum teslimat menzili 6.0 km
    if (distKm <= 6.0) {
      if (detectedResCity != null && detectedUserCity != null && detectedResCity == detectedUserCity) {
        return true;
      }
      if (normResCity.isNotEmpty && normUserReg.isNotEmpty && 
          (normResCity.contains(normUserReg) || normUserReg.contains(normResCity))) {
        return true;
      }
      if (normResCity.isNotEmpty && normUserDist.isNotEmpty && 
          (normResCity.contains(normUserDist) || normUserDist.contains(normResCity))) {
        return true;
      }
    }

    // Aynı ilçe adı geçiyorsa ve mesafe kurye limitleri içindeyse (max 8.0 km)
    if (normUserDist.isNotEmpty && (normResAddress.contains(normUserDist) || normResCity.contains(normUserDist))) {
      return distKm <= 8.0;
    }

    return false;
  }

  double getEffectiveDeliveryFee(double? userLat, double? userLng, {String? userRegion, String? userDistrict}) {
    final zone = getActiveZone(userLat, userLng, userRegion: userRegion, userDistrict: userDistrict);
    if (zone != null) {
      return zone.fee;
    }
    if (deliveryZones.isNotEmpty) {
      final fees = deliveryZones.map((z) => z.fee).toList();
      double minFee = fees.reduce((a, b) => a < b ? a : b);
      if (minFee > 0 && deliveryFee <= 0) {
        return minFee;
      }
    }
    return deliveryFee;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Restaurant && runtimeType == other.runtimeType && id == other.id;

  static String formatDeliveryTime(String? raw, String langCode) {
    String text = (raw ?? '').trim();
    String numbers = '30-40';
    if (text.isNotEmpty) {
      final match = RegExp(r'\d+(?:\s*[\-–~]\s*\d+)?').firstMatch(text);
      if (match != null) {
        numbers = match.group(0)!
            .replaceAll('–', '-')
            .replaceAll('~', '-')
            .replaceAll(RegExp(r'\s*-\s*'), '-');
      } else {
        numbers = text.replaceAll(RegExp(r'\s*(dk|min|минут|мин)\b', caseSensitive: false), '').trim();
        if (numbers.isEmpty) numbers = '30-40';
      }
    }

    if (langCode == 'RU') {
      return '$numbers мин';
    } else if (langCode == 'TR') {
      return '$numbers dk';
    } else {
      return '$numbers min';
    }
  }

  @override
  int get hashCode => id.hashCode;
}

extension RestaurantOfferExt on Restaurant {
  double get parsedSpecialOfferMinAmount {
    if (specialOfferText != null && specialOfferText!.isNotEmpty) {
      final text = specialOfferText!;

      // 1. "100 tmt sargyta / sargytda / sargydyna / sebede / sebetde / we ýokary / zakaza / siparişte vb."
      final match = RegExp(
        r'(\d+(?:\.\d+)?)\s*TMT\s*(?:sebetde|sebedinde|sebede|sargytda|sargyta|sargydynda|sargydyna|zakazda|zakaza|siparişte|siparise|siparişe|we\s*ýokary|we\s*yokary|üstünde|ustunde)',
        caseSensitive: false,
      ).firstMatch(text);
      if (match != null) {
        final val = double.tryParse(match.group(1) ?? '');
        if (val != null && val > 0) return val;
      }

      // 2. İki tutar geçiyorsa: Örn: "100 tmt sargyta 20 tmt arzanladyş"
      // İlk tutar sepet minimum tutarı (100), ikinci tutar ise indirimdir (20)
      final allMatches = RegExp(r'(\d+(?:\.\d+)?)\s*TMT', caseSensitive: false).allMatches(text).toList();
      if (allMatches.length >= 2) {
        final val1 = double.tryParse(allMatches[0].group(1) ?? '');
        final val2 = double.tryParse(allMatches[1].group(1) ?? '');
        if (val1 != null && val2 != null && val1 > val2) {
          return val1;
        }
      } else if (allMatches.length == 1) {
        final val = double.tryParse(allMatches[0].group(1) ?? '');
        if (val != null && (specialOfferDiscount == null || val > specialOfferDiscount!)) {
          return val;
        }
      }
    }
    return (specialOfferMinAmount != null && specialOfferMinAmount! > 0)
        ? specialOfferMinAmount!
        : 50.0;
  }

  double calculateOfferDiscount(double subtotal) {
    if (!specialOfferActive) return 0.0;
    final minAmount = parsedSpecialOfferMinAmount;
    if (subtotal < minAmount) return 0.0;

    if (specialOfferText != null && specialOfferText!.isNotEmpty) {
      final match = RegExp(
        r'(\d+(?:\.\d+)?)\s*TMT\s*(?:derrew\s*)?(?:arzanlad[y\u0131][\u015f\u015FsS]|skidka|indirim)',
        caseSensitive: false,
      ).firstMatch(specialOfferText!);
      if (match != null) {
        final parsed = double.tryParse(match.group(1) ?? '');
        if (parsed != null && parsed > 0) return parsed;
      }
    }

    if ((specialOfferDiscount ?? 0.0) > 0) {
      if (specialOfferType == 'percent') {
        return subtotal * (specialOfferDiscount! / 100.0);
      }
      return specialOfferDiscount!;
    }

    return 0.0;
  }
}
