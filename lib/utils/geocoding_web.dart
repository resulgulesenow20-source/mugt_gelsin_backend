import 'dart:convert';
import 'package:http/http.dart' as http;

class GeocodingHelper {
  static Future<Map<String, dynamic>?> getAddressFromCoordinates(double lat, double lon) async {
    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lon&zoom=18&addressdetails=1'
      );
      
      final response = await http.get(url, headers: {
        'User-Agent': 'mugut_gelsin_app_v1'
      }).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final address = data['address'];
        if (address != null) {
          String city = address['city'] ?? address['town'] ?? address['village'] ?? address['county'] ?? '';
          String district = address['suburb'] ?? address['quarter'] ?? address['residential'] ?? address['neighbourhood'] ?? address['district'] ?? '';
          String street = address['road'] ?? address['street'] ?? address['pedestrian'] ?? '';
          String buildingNo = address['house_number'] ?? address['housenumber'] ?? address['building'] ?? '';

          // If house_number wasn't in address object, check if display_name starts with digits (e.g. "51, 209 kw...")
          if (buildingNo.isEmpty && data['display_name'] != null) {
            final match = RegExp(r'^(\d+[a-zA-Z]?)\s*,').firstMatch(data['display_name'].toString());
            if (match != null) {
              buildingNo = match.group(1) ?? '';
            }
          }

          // Build clean, professional address
          List<String> addressParts = [];
          if (street.isNotEmpty) {
            addressParts.add(street);
          }
          if (district.isNotEmpty && !addressParts.contains(district)) {
            addressParts.add(district);
          }
          if (buildingNo.isNotEmpty) {
            addressParts.add("$buildingNo-nji jaý");
          }
          if (city.isNotEmpty && !addressParts.contains(city)) {
            addressParts.add(city);
          }

          String fullAddress = addressParts.join(', ');
          if (fullAddress.isEmpty) {
            fullAddress = data['display_name'] ?? "Seçilen Konum";
          }

          return {
            'city': city,
            'district': district,
            'street': street,
            'buildingNo': buildingNo,
            'fullAddress': fullAddress,
          };
        }
      }
    } catch (e) {
      return {
        'fullAddress': "Adres alınamadı (Web)",
      };
    }
    return null;
  }

  static Future<List<Map<String, dynamic>>> searchAddress(String query) async {
    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/search?q=$query&format=json&limit=5'
      );
      
      final response = await http.get(url, headers: {
        'User-Agent': 'mugut_gelsin_app_v1'
      }).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((item) => {
          'lat': double.tryParse(item['lat'].toString()) ?? 0.0,
          'lon': double.tryParse(item['lon'].toString()) ?? 0.0,
          'displayName': item['display_name'] ?? query,
        }).toList();
      }
    } catch (e) {
      return [];
    }
    return [];
  }
}
