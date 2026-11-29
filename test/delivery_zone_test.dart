import 'package:flutter_test/flutter_test.dart';
import 'package:mugut_gelsin/models/delivery_zone_model.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';

void main() {
  group('Restaurant canDeliverTo & DeliveryZone Tests', () {
    test('Cross-city delivery must be strictly blocked', () {
      final resBalkanabat = Restaurant(
        id: 'res_balkan_1',
        name: 'Balkanabat Döner',
        imageUrl: '',
        rating: '4.8',
        deliveryTime: '30 dk',
        category: 'Fast Food',
        minOrderAmount: 50.0,
        menu: [],
        city: 'Balkanabat',
      );

      // User in Mary
      expect(
        resBalkanabat.canDeliverTo(
          userRegion: 'Mary',
          userDistrict: 'Mary',
        ),
        isFalse,
      );

      // User in Ashgabat
      expect(
        resBalkanabat.canDeliverTo(
          userRegion: 'Aşgabat',
          userDistrict: 'Berkararlyk',
        ),
        isFalse,
      );
    });

    test('Radius-based delivery zone test', () {
      final resRadius = Restaurant(
        id: 'res_radius_1',
        name: 'Radius Pizza',
        imageUrl: '',
        rating: '4.5',
        deliveryTime: '25 dk',
        category: 'Pizza',
        minOrderAmount: 60.0,
        menu: [],
        latitude: 39.5100,
        longitude: 54.3600,
        city: 'Balkanabat',
        deliveryZones: [
          DeliveryZone(
            id: 'zone_3km',
            name: 'Merkez 3km',
            radius: 3.0,
            deliveryTime: '20-30 dk',
            minOrder: 50.0,
            shopId: 'res_radius_1',
            fee: 10.0,
          ),
        ],
      );

      // Customer ~1.2 km away
      expect(
        resRadius.canDeliverTo(
          userLat: 39.5200,
          userLng: 54.3650,
          userDistrict: 'Balkanabat',
        ),
        isTrue,
      );

      // Customer ~15 km away
      expect(
        resRadius.canDeliverTo(
          userLat: 39.6200,
          userLng: 54.4500,
          userDistrict: 'Balkanabat',
        ),
        isFalse,
      );
    });

    test('Polygon-based delivery zone test', () {
      final resPolygon = Restaurant(
        id: 'res_poly_1',
        name: 'Polygon Kebap',
        imageUrl: '',
        rating: '4.9',
        deliveryTime: '35 dk',
        category: 'Kebap',
        minOrderAmount: 80.0,
        menu: [],
        city: 'Aşgabat',
        deliveryZones: [
          DeliveryZone(
            id: 'poly_zone_1',
            name: '13-nji Tapgyr',
            radius: 0.0,
            deliveryTime: '30 dk',
            minOrder: 80.0,
            shopId: 'res_poly_1',
            fee: 15.0,
            polygonPoints: [
              {'lat': 37.90, 'lng': 58.35},
              {'lat': 37.95, 'lng': 58.35},
              {'lat': 37.95, 'lng': 58.40},
              {'lat': 37.90, 'lng': 58.40},
            ],
          ),
        ],
      );

      // Inside polygon: (37.92, 58.37)
      expect(
        resPolygon.canDeliverTo(
          userLat: 37.92,
          userLng: 58.37,
          userRegion: 'Aşgabat',
        ),
        isTrue,
      );

      // Outside polygon: (37.85, 58.30)
      expect(
        resPolygon.canDeliverTo(
          userLat: 37.85,
          userLng: 58.30,
          userRegion: 'Aşgabat',
        ),
        isFalse,
      );
    });

    test('Delivery districts restriction test', () {
      final resDistrict = Restaurant(
        id: 'res_dist_1',
        name: 'Mahalle Burger',
        imageUrl: '',
        rating: '4.7',
        deliveryTime: '30 dk',
        category: 'Burger',
        minOrderAmount: 40.0,
        menu: [],
        city: 'Balkanabat',
        deliveryDistricts: ['1. Mikrorayon', '2. Mikrorayon', '13. Kvartal'],
      );

      // In listed district
      expect(
        resDistrict.canDeliverTo(
          userDistrict: '1. Mikrorayon',
          userRegion: 'Balkanabat',
        ),
        isTrue,
      );

      // Outside listed district
      expect(
        resDistrict.canDeliverTo(
          userDistrict: '200. Kvartal',
          userRegion: 'Balkanabat',
        ),
        isFalse,
      );
    });

    test('Default fallback without zones: Max 6km within same city', () {
      final resDefault = Restaurant(
        id: 'res_def_1',
        name: 'Standart Kafe',
        imageUrl: '',
        rating: '4.2',
        deliveryTime: '30 dk',
        category: 'Kafe',
        minOrderAmount: 30.0,
        menu: [],
        latitude: 39.5100,
        longitude: 54.3600,
        city: 'Balkanabat',
      );

      // ~1.4 km away
      expect(
        resDefault.canDeliverTo(
          userLat: 39.5200,
          userLng: 54.3650,
          userDistrict: 'Balkanabat',
          userRegion: 'Balkanabat',
        ),
        isTrue,
      );

      // ~20 km away
      expect(
        resDefault.canDeliverTo(
          userLat: 39.6800,
          userLng: 54.5000,
          userDistrict: 'Balkanabat',
          userRegion: 'Balkanabat',
        ),
        isFalse,
      );
    });
  });
}
