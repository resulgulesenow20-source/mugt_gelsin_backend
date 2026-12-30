import 'package:flutter_test/flutter_test.dart';
import 'package:mugut_gelsin/models/delivery_zone_model.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/services/api_service.dart';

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

      // ~22.3 km away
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

    test('Balkanabat market edge cases: missing GPS, nebitdag aliases, 211 kv hazar, street names', () {
      final azykHarytlar = Restaurant(
        id: 'mugut_1658',
        name: 'azyk harytlar',
        imageUrl: '',
        rating: '5.0',
        deliveryTime: '30-45 min',
        category: 'Market',
        minOrderAmount: 0.0,
        menu: [],
        latitude: 39.5233,
        longitude: 54.3541,
        city: 'Balkan',
        address: '211 kv hazar',
        deliveryDistricts: ['Balkanabat'],
        businessType: 'market',
      );

      final nurMarket = Restaurant(
        id: 'mugut_1895',
        name: 'nur market',
        imageUrl: '',
        rating: '5.0',
        deliveryTime: '30-45 min',
        category: 'Market',
        minOrderAmount: 50.0,
        menu: [],
        latitude: 39.5219,
        longitude: 54.3590,
        city: 'Balkan',
        address: '232',
        businessType: 'market',
        deliveryZones: [
          DeliveryZone(
            id: 'z_nur',
            name: 'Balkan merkezi',
            radius: 10.0,
            deliveryTime: '30-45 min',
            minOrder: 50.0,
            shopId: 'mugut_1895',
            fee: 15.0,
            polygonPoints: [
              {'lat': 39.5359, 'lng': 54.3320},
              {'lat': 39.5444, 'lng': 54.3472},
              {'lat': 39.5338, 'lng': 54.3854},
              {'lat': 39.5037, 'lng': 54.4081},
              {'lat': 39.4766, 'lng': 54.3898},
              {'lat': 39.4891, 'lng': 54.3514},
              {'lat': 39.5038, 'lng': 54.3228},
              {'lat': 39.5173, 'lng': 54.3202},
            ],
          ),
        ],
      );

      // 211 kv hazar shop + Balkanabat customer with street name containing Ashgabat
      expect(
        azykHarytlar.canDeliverTo(
          userLat: 39.5238,
          userLng: 54.3585,
          userRegion: 'Balkan',
          userDistrict: 'Balkanabat',
          userAddress: 'Aşgabat köçesi, 233 kv',
        ),
        isTrue,
      );

      // Polygon market + customer address saved without GPS coordinates (lat/lng null) and nefitdag/nebltdag typo
      expect(
        nurMarket.canDeliverTo(
          userRegion: 'Balkan',
          userDistrict: 'nefitdag',
          userAddress: '233 kwartal',
        ),
        isTrue,
      );
      expect(
        nurMarket.canDeliverTo(
          userLat: 39.5237,
          userLng: 54.3562,
          userRegion: 'Balkan',
          userDistrict: 'nebltdag',
          userAddress: '211 kwartal, Balkanabat',
        ),
        isTrue,
      );
      expect(nurMarket.isMarket, isTrue);
      expect(
        nurMarket.canDeliverTo(
          userLat: 39.51010748140817,
          userLng: 54.359715986408695,
          userRegion: 'Balkan',
          userDistrict: 'Balkanabat',
          userAddress: '205a kwartal, 6-nji jaý',
        ),
        isTrue,
      );
    });

    test('Deleted or empty Dukkanlar stub docs must be rejected as active shops', () {
      expect(
        ApiService.isValidActiveShopData({'deleted': true, 'updatedAt': '2026-12-26'}),
        isFalse,
      );
      expect(
        ApiService.isValidActiveShopData({'deleted': false, 'updatedAt': '2026-12-26'}),
        isFalse,
      );
      expect(
        ApiService.isValidActiveShopData({
          'deleted': false,
          'restaurantName': 'nur market',
          'businessType': 'market',
        }),
        isTrue,
      );
    });
  });
}
