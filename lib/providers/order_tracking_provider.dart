import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mugut_gelsin/models/order_model.dart';

class OrderTrackingProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<OrderModel?> trackOrder(String orderId) {
    return _firestore
        .collection('Emirler')
        .doc(orderId)
        .snapshots()
        .map((snapshot) {
      if (snapshot.exists && snapshot.data() != null) {
        return OrderModel.fromFirestore(snapshot.data()!, snapshot.id);
      }
      return null;
    });
  }

  // Active orders for a user
  Stream<List<OrderModel>> getActiveOrders(String uid) {
    return _firestore
        .collection('Emirler')
        .where('customerUid', isEqualTo: uid)
        // Removed whereIn to avoid composite index requirement
        .snapshots()
        .map((snapshot) {
      final activeStatuses = ['pending', 'hazırlanıyor', 'yolda', 'onaylanıyor', 'on_the_way'];
      return snapshot.docs
          .where((doc) {
            final data = doc.data();
            final status = (data['status'] ?? '').toString().toLowerCase();
            return activeStatuses.contains(status);
          })
          .map((doc) => OrderModel.fromFirestore(doc.data(), doc.id))
          .toList();
    });
  }

  // All orders for a user
  Stream<List<OrderModel>> getAllUserOrders(String uid) {
    return _firestore
        .collection('Emirler')
        .where('customerUid', isEqualTo: uid)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => OrderModel.fromFirestore(doc.data(), doc.id))
            .toList());
  }

  Future<bool> submitReview({
    required OrderModel order,
    required String userId,
    required String userName,
    required double rating,
    required double tasteRating,
    required double speedRating,
    required double serviceRating,
    required String comment,
    required List<String> tags,
  }) async {
    try {
      final itemsMap = order.items.map((item) => {
        'name': item.name,
        'quantity': item.quantity,
        'price': item.price,
        'imageUrl': item.imageUrl,
      }).toList();

      final reviewData = {
        'orderId': order.id,
        'shopId': order.shopId,
        'shop_id': order.shopId,
        'shopName': order.shopName,
        'restaurantId': order.shopId,
        'userId': userId,
        'userName': userName,
        'customerName': userName,
        'rating': rating,
        'tasteRating': tasteRating,
        'speedRating': speedRating,
        'serviceRating': serviceRating,
        'comment': comment,
        'tags': tags,
        'orderedItems': itemsMap,
        'createdAt': FieldValue.serverTimestamp(),
        'timestamp': FieldValue.serverTimestamp(),
      };

      await _firestore.collection('Yorumlar').add(reviewData);
      await _firestore.collection('Reviews').add(reviewData);

      await _firestore.collection('Emirler').doc(order.id).update({
        'isRated': true,
      });

      // Dükkanın puan ve yorum sayısını güncelle
      try {
        final querySnapshot = await _firestore
            .collection('Yorumlar')
            .where(
              Filter.or(
                Filter('shopId', isEqualTo: order.shopId),
                Filter('shop_id', isEqualTo: order.shopId),
                Filter('restaurantId', isEqualTo: order.shopId),
              ),
            )
            .get();

        double totalRating = 0;
        int count = 0;
        for (var doc in querySnapshot.docs) {
          final r = (doc.data()['rating'] as num?)?.toDouble() ?? 0.0;
          if (r > 0) {
            totalRating += r;
            count++;
          }
        }

        if (count > 0) {
          final avg = double.parse((totalRating / count).toStringAsFixed(1));
          final shopDoc = _firestore.collection('Dukkanlar').doc(order.shopId);
          final snap = await shopDoc.get();
          if (snap.exists) {
            await shopDoc.update({
              'rating': avg,
              'reviewCount': count,
            });
          } else {
            final query = await _firestore
                .collection('Dukkanlar')
                .where('mugut_id', isEqualTo: order.shopId)
                .get();
            for (var d in query.docs) {
              await d.reference.update({
                'rating': avg,
                'reviewCount': count,
              });
            }
          }
        }
      } catch (shopErr) {
        debugPrint("Dükkan puan güncelleme hatası: $shopErr");
      }

      return true;
    } catch (e) {
      debugPrint("Yorum kaydetme hatası: $e");
      return false;
    }
  }
}

