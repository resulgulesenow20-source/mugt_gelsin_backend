import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/providers/address_provider.dart';
import 'package:mugut_gelsin/providers/region_provider.dart';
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
    bool includeMarket = false,
  }) {
    final targetList = includeMarket ? restaurants : restaurants.where((r) => !r.isMarket).toList();
    final addressProvider = listen ? context.watch<AddressProvider>() : context.read<AddressProvider>();
    final regionProvider = listen ? context.watch<RegionProvider>() : context.read<RegionProvider>();

    String? currentRegion;
    String? currentDistrict;
    double? userLat;
    double? userLng;

    final defaultAddress = addressProvider.defaultAddress;
    final hasValidAddressCity = defaultAddress != null && 
        (defaultAddress.city.trim().isNotEmpty || defaultAddress.district.trim().isNotEmpty);

    if (hasValidAddressCity) {
      currentRegion = defaultAddress.city.trim();
      currentDistrict = defaultAddress.district.trim();
      userLat = defaultAddress.latitude;
      userLng = defaultAddress.longitude;
    } else {
      currentRegion = regionProvider.selectedGuestRegion?.trim();
      currentDistrict = regionProvider.selectedGuestDistrict?.trim();
    }

    return filterByLocation(
      restaurants: targetList,
      currentRegion: currentRegion,
      currentDistrict: currentDistrict,
      userLat: userLat,
      userLng: userLng,
      includeMarket: includeMarket,
    );
  }

  /// Doğrudan bölge/ilçe ve koordinat parametrelerine göre restoran listesini filtreler
  static List<Restaurant> filterByLocation({
    required List<Restaurant> restaurants,
    String? currentRegion,
    String? currentDistrict,
    double? userLat,
    double? userLng,
    bool includeMarket = false,
  }) {
    final targetList = includeMarket ? restaurants : restaurants.where((r) => !r.isMarket).toList();
    if ((currentRegion == null || currentRegion.isEmpty) && 
        (currentDistrict == null || currentDistrict.isEmpty)) {
      final list = List<Restaurant>.from(targetList);
      list.sort((a, b) {
        if (a.isOpen && !b.isOpen) return -1;
        if (!a.isOpen && b.isOpen) return 1;
        return 0;
      });
      return list;
    }

    final normRegion = currentRegion != null ? normalize(currentRegion) : '';
    final normDistrict = currentDistrict != null ? normalize(currentDistrict) : '';

    // GPS koordinatları yoksa şehir/etrap merkezini alarak hatalı mesafe hesaplarını önle
    final bool isApproximateLocation = userLat == null || userLng == null;
    if (isApproximateLocation) {
      final fallbackCoords = DistanceHelper.getCityCoordinates(normDistrict.isNotEmpty ? normDistrict : normRegion);
      userLat = fallbackCoords.$1;
      userLng = fallbackCoords.$2;
    }

    final filtered = targetList.where((r) {
      final nameLower = r.name.toLowerCase().trim();
      if (nameLower.isEmpty || 
          nameLower == 'bilinmeyen restoran' || 
          nameLower.contains('bilinmeyen') || 
          nameLower.contains('unknown') ||
          nameLower == 'restoran' ||
          r.id.toLowerCase().contains('unknown') ||
          (r.docId != null && r.docId!.toLowerCase().contains('unknown'))) {
        return false;
      }

      // Restoranın bu konuma/adrese teslimat yapıp yapmadığını tavizsiz denetle
      return r.canDeliverTo(
        userLat: userLat,
        userLng: userLng,
        userRegion: currentRegion,
        userDistrict: currentDistrict,
        isApproximateLocation: isApproximateLocation,
      );
    }).toList();

    // Açık olan dükkanlar en üstte, kapalı olanlar en altta sıralanır
    filtered.sort((a, b) {
      if (a.isOpen && !b.isOpen) return -1;
      if (!a.isOpen && b.isOpen) return 1;
      return 0;
    });

    return filtered;
  }
}
