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
  final bool isFeatured; // ⭐ Öne çıkarılan ürün mü
  final bool isGelsinExclusive; // 👑 Diňe Gelsin'de özel menü mü
  final bool exclusiveApproved; // ✅ Admin onaylı mı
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
    this.isFeatured = false,
    this.isGelsinExclusive = false,
    this.exclusiveApproved = false,
    this.category = '',
    this.isAvailable = true,
    this.inStock = true,
    this.stock = 1,
  });

  int get discountPercent {
    if (oldPrice == null || oldPrice! <= price || oldPrice! <= 0) return 0;
    return (((oldPrice! - price) / oldPrice!) * 100).round();
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'price': price,
    'imageUrl': imageUrl,
    'isCampaign': isCampaign,
    'oldPrice': oldPrice,
    'isDailyOffer': isDailyOffer,
    'isFeatured': isFeatured,
    'isGelsinExclusive': isGelsinExclusive,
    'exclusiveApproved': exclusiveApproved,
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
      isFeatured: json['isFeatured'] == true || json['is_featured'] == true,
      isGelsinExclusive: json['isGelsinExclusive'] == true || json['is_gelsin_exclusive'] == true || json['dineGelsinde'] == true,
      exclusiveApproved: json['exclusiveApproved'] == true || json['exclusive_approved'] == true || json['exclusiveStatus'] == 'approved',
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
  final double? deliveryFee;
  final bool restaurantIsOpen;
  final String? deliveryTime;
  final String? restaurantRating;
  final int? restaurantReviewCount;

  FoodWithRestaurant({
    required this.food,
    required this.restaurantId,
    required this.restaurantName,
    this.minOrderAmount,
    this.deliveryFee,
    this.restaurantIsOpen = true,
    this.deliveryTime,
    this.restaurantRating,
    this.restaurantReviewCount,
  });

  Map<String, dynamic> toJson() => {
    'food': food.toJson(),
    'restaurantId': restaurantId,
    'restaurantName': restaurantName,
    'minOrderAmount': minOrderAmount,
    'deliveryFee': deliveryFee,
    'restaurantIsOpen': restaurantIsOpen,
    'deliveryTime': deliveryTime,
    'restaurantRating': restaurantRating,
    'restaurantReviewCount': restaurantReviewCount,
  };

  factory FoodWithRestaurant.fromJson(Map<String, dynamic> json) => FoodWithRestaurant(
    food: Food.fromJson(json['food']),
    restaurantId: json['restaurantId'] ?? '',
    restaurantName: json['restaurantName'] ?? '',
    minOrderAmount: (json['minOrderAmount'] as num?)?.toDouble(),
    deliveryFee: (json['deliveryFee'] as num?)?.toDouble(),
    restaurantIsOpen: json['restaurantIsOpen'] ?? true,
    deliveryTime: json['deliveryTime'],
    restaurantRating: json['restaurantRating']?.toString(),
    restaurantReviewCount: (json['restaurantReviewCount'] as num?)?.toInt(),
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

  static bool _isPenaltyClosedDynamic(dynamic rawUntil) {
    if (rawUntil == null) return false;
    DateTime? until;
    if (rawUntil is DateTime) {
      until = rawUntil;
    } else if (rawUntil is String && rawUntil.trim().isNotEmpty) {
      until = DateTime.tryParse(rawUntil.trim());
    } else {
      try {
        final dt = (rawUntil as dynamic).toDate();
        if (dt is DateTime) until = dt;
      } catch (_) {}
    }
    return until != null && DateTime.now().isBefore(until);
  }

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
          !_isPenaltyClosedDynamic(json['penaltyClosedUntil']) &&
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
  static String _normGeo(String? s) {
    if (s == null) return '';
    return s
        .toLowerCase()
        .trim()
        .replaceAll('ı', 'i')
        .replaceAll('ö', 'o')
        .replaceAll('ü', 'u')
        .replaceAll('ş', 's')
        .replaceAll('ğ', 'g')
        .replaceAll('ç', 'c')
        .replaceAll('ä', 'a')
        .replaceAll('ý', 'y')
        .replaceAll('ž', 'z')
        .replaceAll('ň', 'n')
        .replaceAll('askabat', 'asgabat')
        .replaceAll('ashgabat', 'asgabat')
        .replaceAll('turkmenbashy', 'turkmenbasi')
        .replaceAll('turkmenbasy', 'turkmenbasi');
  }

  static bool _isAshgabatOrAhalText(String normText) {
    return normText.contains('asgabat') ||
        normText.contains('ahal') ||
        normText.contains('anew') ||
        normText.contains('gokdepe') ||
        normText.contains('tejen') ||
        normText.contains('baherden') ||
        normText.contains('bagtyyarlyk') ||
        normText.contains('berkararlyk') ||
        normText.contains('buzmeyin') ||
        normText.contains('kopetdag');
  }

  static (String? city, String? province) _detectFromTokenText(
    String text, {
    bool allowHazarKenarAsTurkmenbasi = true,
    bool isNearBalkanabat = false,
    bool isNearTurkmenbasi = false,
  }) {
    if (text.isEmpty) return (null, null);

    if (text.contains('balkanabat') ||
        text.contains('nebitdag') ||
        text.contains('nefitdag') ||
        text.contains('nebltdag')) {
      return ('balkanabat', 'balkan');
    }
    if (text.contains('turkmenbasi') ||
        text.contains('awaza') ||
        text.contains('sagadam') ||
        ((text.contains('hazar') || text.contains('kenar')) &&
            allowHazarKenarAsTurkmenbasi &&
            !isNearBalkanabat &&
            (isNearTurkmenbasi ||
                (!text.contains('kv') &&
                    !text.contains('kw') &&
                    !text.contains('sovda') &&
                    !text.contains('sowda') &&
                    !text.contains('merkez'))))) {
      return ('turkmenbasi', 'balkan');
    }
    if (text.contains('serdar') || text.contains('gyzylarbat')) {
      return ('serdar', 'balkan');
    }
    if (text.contains('bereket') || text.contains('gazanjyk')) {
      return ('bereket', 'balkan');
    }
    if (text.contains('etrek') || text.contains('magtymguly')) {
      return ('balkan_other', 'balkan');
    }
    if (text.contains('balkan')) {
      return (isNearTurkmenbasi ? 'turkmenbasi' : 'balkanabat', 'balkan');
    }
    if (text.contains('asgabat')) {
      return ('asgabat', 'asgabat');
    }
    if (text.contains('anew') ||
        text.contains('ak bugday') ||
        text.contains('ahal') ||
        text.contains('gokdepe') ||
        text.contains('tejen') ||
        text.contains('baherden') ||
        text.contains('kaka') ||
        text.contains('sarahs')) {
      return ('ahal', 'ahal');
    }
    if (text.contains('mary') ||
        text.contains('bayramaly') ||
        text.contains('murgap') ||
        text.contains('yoloten') ||
        text.contains('sakarcage')) {
      return ('mary', 'mary');
    }
    if (text.contains('dasoguz') ||
        text.contains('koneurgenc') ||
        text.contains('boldumsaz') ||
        text.contains('gubadag') ||
        text.contains('akdepe')) {
      return ('dasoguz', 'dasoguz');
    }
    if (text.contains('turkmenabat') ||
        text.contains('lebap') ||
        text.contains('carjew') ||
        text.contains('kerki') ||
        text.contains('sayat') ||
        text.contains('halac') ||
        text.contains('danew')) {
      return ('turkmenabat', 'lebap');
    }
    return (null, null);
  }

  /// Resolves city & province tokens cleanly across city names and welayat names.
  /// Prioritizes structured city/district fields before free-text street addresses so
  /// street names (e.g. "Aşgabat köçesi" or "211 kv hazar" in Balkanabat) never override the real city.
  static (String? city, String? province) _detectCityAndProvince(
    String structuredFieldsNorm, {
    String freeTextAddressNorm = '',
    double? lat,
    double? lng,
  }) {
    final bool hasCoords = lat != null && lng != null && lat != 0.0 && lng != 0.0;
    final bool isNearBalkanabat = hasCoords && DistanceHelper.calculateDistance(lat, lng, 39.51, 54.36) <= 30.0;
    final bool isNearTurkmenbasi = hasCoords && DistanceHelper.calculateDistance(lat, lng, 40.02, 52.96) <= 35.0;

    final structured = _detectFromTokenText(
      structuredFieldsNorm.trim(),
      allowHazarKenarAsTurkmenbasi: true,
      isNearBalkanabat: isNearBalkanabat,
      isNearTurkmenbasi: isNearTurkmenbasi,
    );
    if (structured.$1 != null || structured.$2 != null) {
      return structured;
    }

    return _detectFromTokenText(
      freeTextAddressNorm.trim(),
      allowHazarKenarAsTurkmenbasi: true,
      isNearBalkanabat: isNearBalkanabat,
      isNearTurkmenbasi: isNearTurkmenbasi,
    );
  }

  /// Avoids treating the default Ashgabat registration fallback (37.96, 58.326) as real GPS for non-Ashgabat shops.
  (double, double) _effectiveShopCoords(String normResCity, String normResAddress) {
    final bool isAshgabatShop = _isAshgabatOrAhalText('$normResCity $normResAddress');
    final bool hasStaleAshgabatPlaceholder = latitude != null &&
        longitude != null &&
        (latitude! - 37.96).abs() < 0.025 &&
        (longitude! - 58.326).abs() < 0.025 &&
        !isAshgabatShop;

    if (latitude != null && longitude != null && latitude != 0.0 && longitude != 0.0 && !hasStaleAshgabatPlaceholder) {
      return (latitude!, longitude!);
    }
    return DistanceHelper.getCityCoordinates(normResCity.isNotEmpty ? normResCity : normResAddress);
  }

  static bool _isInvalidOrForeignCoords(double? lat, double? lng, String? uCity, String? uProv) {
    if (lat == null || lng == null || lat == 0.0 || lng == 0.0) return true;
    // Out-of-Turkmenistan GPS (e.g. simulator/VPN/foreign coords while address city is Turkmen)
    if ((uCity != null || uProv != null) && (lat < 35.0 || lat > 43.0 || lng < 51.0 || lng > 67.0)) {
      return true;
    }
    final bool isUserAshgabat = uCity == 'asgabat' || uCity == 'ahal' || uProv == 'asgabat' || uProv == 'ahal';
    if (!isUserAshgabat && (uCity != null || uProv != null) && (lat - 37.96).abs() < 0.025 && (lng - 58.32).abs() < 0.025) {
      return true;
    }
    return false;
  }

  DeliveryZone? getActiveZone(double? userLat, double? userLng, {String? userRegion, String? userDistrict}) {
    final activeZones = deliveryZones.where((z) => z.isActive).toList();
    if (activeZones.isEmpty) return null;

    final targetDistrict = _normGeo(userDistrict);
    final targetRegion = _normGeo(userRegion);

    double? effectiveLat = (userLat != null && userLat != 0.0) ? userLat : null;
    double? effectiveLng = (userLng != null && userLng != 0.0) ? userLng : null;
    final (uCity, uProv) = _detectCityAndProvince('$targetDistrict $targetRegion');
    if (_isInvalidOrForeignCoords(effectiveLat, effectiveLng, uCity, uProv)) {
      if (targetDistrict.isNotEmpty || targetRegion.isNotEmpty) {
        final fallback = DistanceHelper.getCityCoordinates(targetDistrict.isNotEmpty ? targetDistrict : targetRegion);
        effectiveLat = fallback.$1;
        effectiveLng = fallback.$2;
      } else {
        effectiveLat = null;
        effectiveLng = null;
      }
    }

    // 1. GPS koordinatları ile Poligon kontrolü (En yüksek hassasiyet)
    if (effectiveLat != null && effectiveLng != null) {
      for (var zone in activeZones) {
        if (zone.polygonPoints.isNotEmpty) {
          if (DistanceHelper.isPointInPolygon(effectiveLat, effectiveLng, zone.polygonPoints)) {
            return zone;
          }
        }
      }

      // 2. GPS koordinatları ile Yarıçap (Radius) kontrolü
      final shopCoords = _effectiveShopCoords(_normGeo(city), _normGeo(address));
      final double distance = DistanceHelper.calculateDistance(effectiveLat, effectiveLng, shopCoords.$1, shopCoords.$2);

      for (var zone in activeZones) {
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
      for (var zone in activeZones) {
        if (zone.polygonPoints.isNotEmpty || zone.radius > 0) continue;

        final normZone = _normGeo(zone.name);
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
    bool isApproximateLocation = false,
  }) {
    final normResCity = _normGeo(city);
    final normResAddress = _normGeo(address);
    final normUserReg = _normGeo(userRegion);
    final normUserDist = _normGeo(userDistrict);
    final normUserAddr = _normGeo(userAddress);

    final (detectedResCity, detectedResProvince) = _detectCityAndProvince(
      '$normResCity ${deliveryDistricts.map(_normGeo).join(' ')}',
      freeTextAddressNorm: normResAddress,
      lat: latitude,
      lng: longitude,
    );
    final (detectedUserCity, detectedUserProvince) = _detectCityAndProvince(
      '$normUserDist $normUserReg',
      freeTextAddressNorm: normUserAddr,
      lat: userLat,
      lng: userLng,
    );

    // Şehir/bölge kesin olarak farklıysa (örn: Balkanabat vs Mary/Aşgabat), teslimat imkansızdır
    if (detectedResProvince != null && detectedUserProvince != null && detectedResProvince != detectedUserProvince) {
      return false;
    }
    if (detectedResCity != null && detectedUserCity != null && detectedResCity != detectedUserCity) {
      // Aynı il içinde farklı uzak şehirler (örn: Balkanabat vs Türkmenbaşy ~130km)
      return false;
    }

    // 1. ÖNCELİK A: Restoran / Market aktif özel teslimat bölgeleri (poligon / yarıçap) belirlemiş mi?
    final activeZones = deliveryZones.where((z) => z.isActive).toList();
    if (activeZones.isNotEmpty) {
      final activeZone = getActiveZone(userLat, userLng, userRegion: userRegion, userDistrict: userDistrict);
      if (activeZone != null) {
        return true;
      }
      // Misafir kullanıcı yalnızca şehir seçtiyse veya kayıtlı adreste GPS koordinatı eksik/geçersizse,
      // restoran aynı şehirde aktif teslimat bölgesi tanımlamışsa izin ver
      final bool hasMissingGps = _isInvalidOrForeignCoords(userLat, userLng, detectedUserCity, detectedUserProvince);
      if ((isApproximateLocation || hasMissingGps) &&
          detectedResCity != null &&
          detectedUserCity != null &&
          detectedResCity == detectedUserCity) {
        final cityCoords = DistanceHelper.getCityCoordinates(detectedUserCity);
        final hasZoneInCity = activeZones.any((z) {
          if (z.polygonPoints.isEmpty) return true;
          double sumLat = 0, sumLng = 0;
          for (final p in z.polygonPoints) {
            sumLat += p['lat'] ?? 0.0;
            sumLng += p['lng'] ?? 0.0;
          }
          final cLat = sumLat / z.polygonPoints.length;
          final cLng = sumLng / z.polygonPoints.length;
          return DistanceHelper.calculateDistance(cLat, cLng, cityCoords.$1, cityCoords.$2) <= 45.0;
        });
        if (hasZoneInCity) return true;
      }
      // EĞER ÖZEL HARİTA BÖLGESİ ÇİZİLMİŞSE, BU BÖLGELER KESİN SINIRDIR!
      return false;
    }

    // 2. ÖNCELİK B: Restoran teslimat ilçeleri (deliveryDistricts) belirlemiş mi?
    if (deliveryDistricts.isNotEmpty) {
      final normDistricts = deliveryDistricts.map((d) => _normGeo(d)).toList();
      final bool matchesDistrict = normDistricts.any((d) =>
          d.isNotEmpty &&
          (d == normUserDist ||
           d == normUserReg ||
           (normUserDist.isNotEmpty && (d.contains(normUserDist) || normUserDist.contains(d))) ||
           (normUserAddr.isNotEmpty && normUserAddr.contains(d)) ||
           (detectedUserCity != null && _detectCityAndProvince(d).$1 == detectedUserCity)));
      if (matchesDistrict) {
        return true;
      }
      // Kullanıcı adresinin ilçe adı haritadan "209 kwartal" gibi mahalle olarak geldiyse GPS koordinatıyla da doğrula
      if (userLat != null && userLng != null && userLat != 0.0 && userLng != 0.0) {
        final bool withinListedDistrictCoords = normDistricts.any((d) {
          if (d.isEmpty) return false;
          final dc = DistanceHelper.getCityCoordinates(d);
          return DistanceHelper.calculateDistance(userLat, userLng, dc.$1, dc.$2) <= 20.0;
        });
        if (withinListedDistrictCoords) return true;
      }
      return false;
    }

    // 3. ÖNCELİK C: Özel bölge tanımlamamış dükkanlar için aynı şehir / yerel kurye menzili:
    final double resolvedUserLat;
    final double resolvedUserLng;
    if (_isInvalidOrForeignCoords(userLat, userLng, detectedUserCity, detectedUserProvince)) {
      final coords = DistanceHelper.getCityCoordinates(normUserDist.isNotEmpty ? normUserDist : normUserReg);
      resolvedUserLat = coords.$1;
      resolvedUserLng = coords.$2;
    } else {
      resolvedUserLat = userLat!;
      resolvedUserLng = userLng!;
    }

    final shopCoords = _effectiveShopCoords(normResCity, normResAddress);
    final double distKm = DistanceHelper.calculateDistance(resolvedUserLat, resolvedUserLng, shopCoords.$1, shopCoords.$2);

    if (detectedResCity != null && detectedUserCity != null && detectedResCity == detectedUserCity) {
      return distKm <= 22.0;
    }

    if (detectedResProvince != null && detectedUserProvince != null && detectedResProvince == detectedUserProvince) {
      return distKm <= 22.0;
    }

    // Şehir adı veya etrap adı doğrudan eşleşiyorsa yerel şehir menzili (max 20.0 km)
    if (normResCity.isNotEmpty && normUserReg.isNotEmpty &&
        (normResCity.contains(normUserReg) || normUserReg.contains(normResCity))) {
      return distKm <= 20.0;
    }
    if (normResCity.isNotEmpty && normUserDist.isNotEmpty &&
        (normResCity.contains(normUserDist) || normUserDist.contains(normResCity))) {
      return distKm <= 20.0;
    }
    if (normUserDist.isNotEmpty && normResAddress.contains(normUserDist)) {
      return distKm <= 20.0;
    }

    return distKm <= 6.0;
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
