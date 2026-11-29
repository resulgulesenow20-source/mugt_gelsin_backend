import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/api_service.dart';

class Campaign {
  final String id;
  final String shopId;
  final String title;
  final String description;
  final String type; // 'percentage', 'fixed', 'coupon'
  final double value;
  final String? code;
  final double minAmount;
  final bool isActive;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? imageUrl; // ✅ Görsel URL desteği
  final String? region; // ✅ Hedef bölge desteği
  final String placement; // ✅ Afişin hedef bölümü: 'market', 'restaurants', 'dashboard', 'water', 'taxi', 'all'

  Campaign({
    required this.id,
    required this.shopId,
    required this.title,
    required this.description,
    required this.type,
    required this.value,
    this.code,
    required this.minAmount,
    required this.isActive,
    this.startDate,
    this.endDate,
    this.imageUrl,
    this.region,
    this.placement = 'all',
  });

  factory Campaign.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    String? rawImageUrl = data['imageUrl'] ?? data['image_url'] ?? data['image'] ?? data['Resim'];
    if (rawImageUrl != null && rawImageUrl.startsWith('static/')) {
      rawImageUrl = '${ApiService.baseUrl}/$rawImageUrl';
    }
    bool active = true;
    if (data.containsKey('isActive')) {
      active = data['isActive'] == true || data['isActive'] == 'true' || data['isActive'] == 'aktif';
    } else if (data.containsKey('is_active')) {
      active = data['is_active'] == true || data['is_active'] == 'true' || data['is_active'] == 'aktif';
    }
    return Campaign(
      id: doc.id,
      shopId: data['shop_id'] ?? data['shopId'] ?? '',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      type: data['type'] ?? 'percentage',
      value: double.tryParse(data['value']?.toString() ?? '') ?? 0.0,
      code: data['code'],
      minAmount: double.tryParse(data['minAmount']?.toString() ?? '') ?? 0.0,
      isActive: active,
      startDate: data['startDate'] is Timestamp ? (data['startDate'] as Timestamp).toDate() : null,
      endDate: data['endDate'] is Timestamp ? (data['endDate'] as Timestamp).toDate() : null,
      imageUrl: rawImageUrl,
      region: data['region'],
      placement: (data['placement'] ?? data['target_section'] ?? 'all').toString().toLowerCase().trim(),
    );
  }
}
