import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/providers/address_provider.dart';
import 'package:mugut_gelsin/providers/region_provider.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart';
import 'package:mugut_gelsin/utils/distance_helper.dart';

class RegionFilterHelper {
  /// Harf ve karakter standardizasyonu (Türkçe/Türkmence/Rusça vb.)
  static String normalize(String text) {
    String normalized = text.toLowerCase()
        .replaceAll('ı', 'i')
        .replaceAll('ö', 'o')
        .replaceAll('ü', 'u')
        .replaceAll('ş', 's')
        .replaceAll('ğ', 'g')
        .replaceAll('ç', 'c')
        .replaceAll('ä', 'a')
        .replaceAll('ý', 'y');
        
    if (normalized.contains('askabat')) {
      normalized = normalized.replaceAll('askabat', 'asgabat');
    }
    return normalized;
  }

  /// Aktif kullanıcı adresinden veya seçili misafir bölgesinden restoranları filtreler
  static List<Restaurant> filterRestaurants({
    required List<Restaurant> restaurants,
    required BuildContext context,
    bool listen = false,
  }) {
    final addressProvider = listen ? context.watch<AddressProvider>() : context.read<AddressProvider>();
    final regionProvider = listen ? context.watch<RegionProvider>() : context.read<RegionProvider>();
    final authProvider = listen ? context.watch<AuthProvider>() : context.read<AuthProvider>();

    String? currentRegion;
    String? currentDistrict;
    double? userLat;
    double? userLng;

    final defaultAddress = addressProvider.defaultAddress;
    final hasValidAddressCity = defaultAddress != null && 
        (defaultAddress.city.trim().isNotEmpty || defaultAddress.district.trim().isNotEmpty);

    if (authProvider.isLoggedIn && hasValidAddressCity) {
      currentRegion = defaultAddress.city.trim();
      currentDistrict = defaultAddress.district.trim();
      userLat = defaultAddress.latitude;
      userLng = defaultAddress.longitude;
    } else {
      currentRegion = regionProvider.selectedGuestRegion?.trim();
      currentDistrict = regionProvider.selectedGuestDistrict?.trim();
    }

    return filterByLocation(
      restaurants: restaurants,
      currentRegion: currentRegion,
      currentDistrict: currentDistrict,
      userLat: userLat,
      userLng: userLng,
    );
  }

  /// Doğrudan bölge/ilçe ve koordinat parametrelerine göre restoran listesini filtreler
  static List<Restaurant> filterByLocation({
    required List<Restaurant> restaurants,
    String? currentRegion,
    String? currentDistrict,
    double? userLat,
    double? userLng,
  }) {
    if ((currentRegion == null || currentRegion.isEmpty) && 
        (currentDistrict == null || currentDistrict.isEmpty)) {
      return restaurants;
    }

    final normRegion = currentRegion != null ? normalize(currentRegion) : '';
    final normDistrict = currentDistrict != null ? normalize(currentDistrict) : '';

    // GPS koordinatları yoksa şehir/etrap merkezini alarak hatalı mesafe hesaplarını önle
    if (userLat == null || userLng == null) {
      final fallbackCoords = DistanceHelper.getCityCoordinates(normDistrict.isNotEmpty ? normDistrict : normRegion);
      userLat = fallbackCoords.$1;
      userLng = fallbackCoords.$2;
    }

    return restaurants.where((r) {
      final normCity = normalize(r.city);
      final normAddress = normalize(r.address);
      final List<String> normDeliveryDistricts = r.deliveryDistricts.map((d) => normalize(d)).toList();
      final List<String> normZoneNames = r.deliveryZones.map((z) => normalize(z.name)).toList();

      // 1. ÖZEL ETRAP / İLÇE FİLTRESİ (Kullanıcı "Serdar", "Balkanabat", "Bereket" vb. bir etrap seçtiyse)
      if (normDistrict.isNotEmpty) {
        // A. Restoran panelinden "Bolgeler" veya "deliveryDistricts" olarak bu bölge/etrap seçilmiş mi?
        bool deliversToDistrict = normDeliveryDistricts.any((d) => 
            d == normDistrict || d.contains(normDistrict) || normDistrict.contains(d)) ||
            normZoneNames.any((z) => 
            z == normDistrict || z.contains(normDistrict) || normDistrict.contains(z));

        // B. Restoran panelinden haritada çizilen poligon teslimat bölgesinin içinde mi?
        bool inPolygonZone = r.deliveryZones.any((z) => 
            z.polygonPoints.isNotEmpty && 
            DistanceHelper.isPointInPolygon(userLat!, userLng!, z.polygonPoints));

        if (deliversToDistrict || inPolygonZone) {
          return true; // Restoran panelinden bu bölgeye teslimat açılmışsa kesinlikle göster
        }

        // C. Restoran panelinde belirli teslimat bölgeleri/etrap seçilmişse ve bu bölge onların içinde yoksa REDDET
        if (normDeliveryDistricts.isNotEmpty || normZoneNames.isNotEmpty) {
          return false;
        }

        // D. Restoran panelinde hiçbir özel bölge seçilmemişse, restoranın kendi bulunduğu konum bu etrap ile aynı mı?
        bool locatedInDistrict = normCity == normDistrict || 
                                 normCity.contains(normDistrict) || 
                                 normDistrict.contains(normCity) || 
                                 normAddress.contains(normDistrict);

        if (locatedInDistrict) {
          return true;
        }

        // E. Mesafe Kontrolü: Restoran başka bir şehirde ise (örn: 170 km uzaktaki Balkanabat), REDDET!
        double resLat = r.latitude ?? DistanceHelper.getCityCoordinates(normCity).$1;
        double resLng = r.longitude ?? DistanceHelper.getCityCoordinates(normCity).$2;
        double distKm = DistanceHelper.calculateDistance(userLat!, userLng!, resLat, resLng);

        // Şehirler arası teslimat olmayacağı için max yerel menzil 25 km
        if (distKm > 25.0) {
          return false;
        }

        if (normRegion.isNotEmpty && (normCity.contains(normRegion) || normRegion.contains(normCity))) {
          return true;
        }

        return false;
      }

      // 2. GENEL WELAÝAT / BÖLGE FİLTRESİ (Kullanıcı sadece welaýat seçtiyse)
      if (normRegion.isNotEmpty) {
        bool matchesRegion = normCity.contains(normRegion) || 
                             normRegion.contains(normCity) || 
                             normAddress.contains(normRegion) ||
                             normDeliveryDistricts.any((d) => d.contains(normRegion) || normRegion.contains(d)) ||
                             normZoneNames.any((d) => d.contains(normRegion) || normRegion.contains(d));
        if (!matchesRegion) return false;
      }

      return true;
    }).toList();
  }
}
