import 'package:cloud_firestore/cloud_firestore.dart';

enum OrderStatus {
  pending,
  preparing,
  onWay,
  delivered,
  cancelled
}

class OrderItem {
  final String name;
  final int quantity;
  final double price;
  final String? imageUrl;
  final String? note;

  OrderItem({
    required this.name,
    required this.quantity,
    required this.price,
    this.imageUrl,
    this.note,
  });

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      name: map['name'] ?? '',
      quantity: map['quantity'] ?? 0,
      price: (map['price'] ?? 0).toDouble(),
      imageUrl: map['imageUrl'] ?? map['image_url'] ?? map['Resim'],
      note: map['note'],
    );
  }
}

class OrderModel {
  final String id;
  final String shopId;
  final String shopName;
  final double totalPrice;
  final OrderStatus status;
  final List<OrderItem> items;
  final String deliveryAddress;
  final String? courierName;
  final DateTime timestamp;
  final bool isRated;
  final String? payment;
  final String? paymentMethod;
  final double? originalPrice;
  final double? discountAmount;
  final String? couponCode;
  final String? note;
  final String? district;
  final String? city;
  final String? street;
  final String? buildingNo;
  final String? floor;
  final String? doorNo;
  final String? deliveryTime;
  final double? earnedReward;
  final String? cancelReason;
  final String? cancelledBy;
  final double? latitude;
  final double? longitude;
  final String? restaurantReply;
  final String? restaurantReplyDate;
  final String? restaurantRepliedBy;
  final String? customerReviewComment;

  OrderModel({
    required this.id,
    required this.shopId,
    required this.shopName,
    required this.totalPrice,
    required this.status,
    required this.items,
    required this.deliveryAddress,
    this.courierName,
    required this.timestamp,
    this.isRated = false,
    this.payment,
    this.paymentMethod,
    this.originalPrice,
    this.discountAmount,
    this.couponCode,
    this.note,
    this.district,
    this.city,
    this.street,
    this.buildingNo,
    this.floor,
    this.doorNo,
    this.deliveryTime,
    this.earnedReward,
    this.cancelReason,
    this.cancelledBy,
    this.latitude,
    this.longitude,
    this.restaurantReply,
    this.restaurantReplyDate,
    this.restaurantRepliedBy,
    this.customerReviewComment,
  });

  static double? _parseDouble(dynamic val) {
    if (val == null) return null;
    if (val is num) return val.toDouble();
    return double.tryParse(val.toString());
  }

  factory OrderModel.fromFirestore(Map<String, dynamic> data, String id) {
    return OrderModel(
      id: id,
      shopId: data['shop_id'] ?? '',
      shopName: data['shop_name'] ?? '',
      totalPrice: (data['totalPrice'] ?? 0).toDouble(),
      status: _statusFromString(data['status'] ?? 'pending'),
      items: (data['items'] as List? ?? [])
          .map((item) => OrderItem.fromMap(Map<String, dynamic>.from(item)))
          .toList(),
      deliveryAddress: data['deliveryAddress'] ?? '',
      courierName: data['courier_name'],
      timestamp: data['timestamp'] is Timestamp ? (data['timestamp'] as Timestamp).toDate() : DateTime.now(),
      isRated: data['isRated'] ?? false,
      payment: data['payment'],
      paymentMethod: data['paymentMethod'],
      originalPrice: (data['originalPrice'] ?? data['totalPrice'] ?? 0).toDouble(),
      discountAmount: (data['discountAmount'] ?? 0).toDouble(),
      couponCode: data['couponCode'],
      note: data['note'],
      district: data['district']?.toString(),
      city: data['city']?.toString(),
      street: data['street']?.toString() ?? data['koche']?.toString(),
      buildingNo: data['buildingNo']?.toString(),
      floor: data['floor']?.toString(),
      doorNo: data['doorNo']?.toString(),
      deliveryTime: data['deliveryTime']?.toString() ??
          data['delivery_time']?.toString() ??
          data['estimatedDeliveryTime']?.toString() ??
          data['gowsurysWagty']?.toString(),
      earnedReward: (data['earnedReward'] ?? data['walletCashback'] ?? data['mugtGapjykEarned'] ?? 0).toDouble(),
      cancelReason: data['cancelReason']?.toString() ??
          data['cancellationReason']?.toString() ??
          data['rejectReason']?.toString() ??
          data['iptalSebabi']?.toString() ??
          data['sebap']?.toString(),
      cancelledBy: data['cancelledBy']?.toString(),
      latitude: _parseDouble(data['latitude'] ?? data['lat'] ?? (data['location'] is GeoPoint ? (data['location'] as GeoPoint).latitude : null)),
      longitude: _parseDouble(data['longitude'] ?? data['lng'] ?? data['lon'] ?? (data['location'] is GeoPoint ? (data['location'] as GeoPoint).longitude : null)),
      restaurantReply: data['restaurantReply']?.toString(),
      restaurantReplyDate: data['restaurantReplyDate']?.toString(),
      restaurantRepliedBy: data['restaurantRepliedBy']?.toString(),
      customerReviewComment: data['customerReviewComment']?.toString(),
    );
  }

  static OrderStatus _statusFromString(String? rawStatus) {
    if (rawStatus == null) return OrderStatus.pending;
    final status = rawStatus.toLowerCase().replaceAll('_', ' ').trim();
    if (status.contains('iptal') || status.contains('cancel') || status.contains('reject') || status.contains('red') || status.contains('yatyr')) {
      return OrderStatus.cancelled;
    }
    if (status.contains('teslim') || status.contains('deliver') || status.contains('tamam') || status.contains('gowsur')) {
      return OrderStatus.delivered;
    }
    if (status.contains('yol') || status.contains('way') || status.contains('courier') || status.contains('kurye')) {
      return OrderStatus.onWay;
    }
    if (status.contains('hazır') || status.contains('hazir') || status.contains('prepar') || status.contains('tayyn')) {
      return OrderStatus.preparing;
    }
    return OrderStatus.pending;
  }

  String get statusText {
    switch (status) {
      case OrderStatus.preparing: return "Taýynlanylýar";
      case OrderStatus.onWay: return "Ýolda";
      case OrderStatus.delivered: return "Gowşuryldy";
      case OrderStatus.cancelled: return "Ýatyryldy";
      default: return "Garaşylýar";
    }
  }
}
