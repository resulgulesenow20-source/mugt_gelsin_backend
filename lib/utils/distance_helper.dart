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

  /// Ray-Casting algoritması: Verilen noktanın çokgenin içinde olup olmadığını kontrol eder.
  static bool isPointInPolygon(double lat, double lng, List<Map<String, double>> polygon) {
    if (polygon.isEmpty) return false;

    bool isInside = false;
    for (int i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
      double xi = polygon[i]['lat'] ?? 0;
      double yi = polygon[i]['lng'] ?? 0;
      double xj = polygon[j]['lat'] ?? 0;
      double yj = polygon[j]['lng'] ?? 0;

      bool intersect = ((yi > lng) != (yj > lng)) &&
          (lat < (xj - xi) * (lng - yi) / (yj - yi) + xi);
      if (intersect) isInside = !isInside;
    }

    return isInside;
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
    if (norm.contains('balkanabat') || norm.contains('nebitdag')) return (39.51, 54.36);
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
