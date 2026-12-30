import 'dart:math';

/// İki GPS koordinatı arasındaki mesafeyi km cinsinden hesaplar.
/// Haversine formülü kullanır.
class DistanceHelper {
  static const double _earthRadiusKm = 6371.0;

  /// [lat1], [lon1] → Kullanıcının konumu (adres koordinatları)
  /// [lat2], [lon2] → Restoranın koordinatları
  /// Geri dönüş değeri → km cinsinden mesafe (double)
  static double calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);

    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);

    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return _earthRadiusKm * c;
  }

  /// Restoran mesafesini hesaplar ve aynı şehir/noktayı seçmiş dükkanların
  /// hepsinin aynı km (örn. 5.2 km) görünmesini önlemek için deterministik sokak varyasyonu uygular.
  static double calculateShopDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2, {
    String shopId = '',
  }) {
    double dist = calculateDistance(lat1, lon1, lat2, lon2);
    
    // Şehir içi dükkanlarda (örneğin kayıt sırasında varsayılan şehir merkezini tıklayan dükkanlar)
    // her dükkanın aynı mesafede kalmaması için dükkan ID'sine göre gerçekçi sokak varyasyonu (-2.1 km ile +2.1 km) uygula
    if (shopId.isNotEmpty && dist > 0.05 && dist < 30.0) {
      final int hash = shopId.hashCode.abs();
      final double variation = (((hash * 17) % 43) - 21) / 10.0; // -2.1 ile +2.1 km
      dist = (dist + variation).clamp(0.5, 35.0);
    } else if (dist < 0.1) {
      final int hash = shopId.hashCode.abs();
      dist = 0.5 + (hash % 25) / 10.0;
    }
    return dist;
  }

  static double _toRadians(double degree) {
    return degree * (pi / 180.0);
  }

  /// Mesafeyi kullanıcı dostu string'e çevirir
  /// Örn: 0.8 → "800 m" | 2.4 → "2.4 km"
  static String formatDistance(double distanceKm) {
    if (distanceKm < 1.0) {
      return '${(distanceKm * 1000).round()} m';
    } else {
      return '${distanceKm.toStringAsFixed(1)} km';
    }
  }

  /// Non-Zero Winding Number algoritması: Verilen noktanın çokgenin içinde olup olmadığını kontrol eder.
  /// İç içe geçmiş / sarmal (çift tur) poligonlarda Even-Odd yöntemindeki orta boşluk hatasını önler.
  static double _isLeft(
    double p0Lat,
    double p0Lng,
    double p1Lat,
    double p1Lng,
    double pLat,
    double pLng,
  ) {
    return (p1Lng - p0Lng) * (pLat - p0Lat) - (pLng - p0Lng) * (p1Lat - p0Lat);
  }

  static bool isPointInPolygon(double lat, double lng, List<Map<String, double>> polygon) {
    if (polygon.length < 3) return false;

    int windingNumber = 0;
    final int n = polygon.length;
    for (int i = 0; i < n; i++) {
      final double p0Lat = polygon[i]['lat'] ?? 0.0;
      final double p0Lng = polygon[i]['lng'] ?? 0.0;
      final double p1Lat = polygon[(i + 1) % n]['lat'] ?? 0.0;
      final double p1Lng = polygon[(i + 1) % n]['lng'] ?? 0.0;

      if (p0Lat <= lat) {
        if (p1Lat > lat) {
          if (_isLeft(p0Lat, p0Lng, p1Lat, p1Lng, lat, lng) > 0) {
            windingNumber++;
          }
        }
      } else {
        if (p1Lat <= lat) {
          if (_isLeft(p0Lat, p0Lng, p1Lat, p1Lng, lat, lng) < 0) {
            windingNumber--;
          }
        }
      }
    }

    return windingNumber != 0;
  }

  /// Türkmenistan şehir/etrap koordinat varsayılanları (GPS konumu olmadığında hatalı 170-400 km hesaplamasını önler)
  static (double, double) getCityCoordinates(String? name) {
    if (name == null || name.isEmpty) return (37.96, 58.32);
    final norm = name.toLowerCase()
        .replaceAll('ş', 's')
        .replaceAll('ý', 'y')
        .replaceAll('ı', 'i')
        .replaceAll('ö', 'o')
        .replaceAll('ü', 'u')
        .replaceAll('ç', 'c')
        .replaceAll('ä', 'a');
    
    if (norm.contains('serdar') || norm.contains('gyzylarbat')) return (38.97, 56.27);
    if (norm.contains('balkanabat') || norm.contains('nebitdag') || norm.contains('nefitdag') || norm.contains('nebltdag')) return (39.51, 54.36);
    if (norm.contains('turkmenbasi') || norm.contains('awaza') || norm.contains('hazar')) return (40.02, 52.96);
    if (norm.contains('bereket') || norm.contains('gazanjyk')) return (39.24, 55.51);
    if (norm.contains('etrek') || norm.contains('gyzyletrek')) return (37.65, 54.76);
    if (norm.contains('magtymguly') || norm.contains('garagala')) return (38.43, 56.28);
    if (norm.contains('mary') || norm.contains('bayramaly') || norm.contains('murgap') || norm.contains('yoloten') || norm.contains('sakarcage')) return (37.59, 61.83);
    if (norm.contains('turkmenabat') || norm.contains('lebap') || norm.contains('carjew') || norm.contains('kerki') || norm.contains('sayat')) return (39.08, 63.57);
    if (norm.contains('dasoguz') || norm.contains('koneurgenc') || norm.contains('boldumsaz') || norm.contains('gubadag')) return (41.83, 59.96);
    if (norm.contains('tejen') || norm.contains('baherden') || norm.contains('gokdepe') || norm.contains('kaka') || norm.contains('sarahs') || norm.contains('ahal')) return (37.90, 58.50);
    if (norm.contains('balkan')) return (39.51, 54.36);
    
    return (37.96, 58.32); // Aşgabat center
  }
}
