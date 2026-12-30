import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mugut_gelsin/models/order_model.dart';
import 'package:mugut_gelsin/services/store_review_service.dart';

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
      // Her sipariş için yalnızca 1 kez yorum gönderilebilir
      if (order.isRated) return false;
      if (order.id.isNotEmpty) {
        final existing = await _firestore
            .collection('Yorumlar')
            .where('orderId', isEqualTo: order.id)
            .limit(1)
            .get()
            .timeout(const Duration(seconds: 4));
        if (existing.docs.isNotEmpty) {
          await _firestore
              .collection('Emirler')
              .doc(order.id)
              .set({'isRated': true}, SetOptions(merge: true))
              .catchError((_) {});
          return false;
        }
      }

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

      await persistReviewWrites(
        reviewData: reviewData,
        orderId: order.id,
        shopId: order.shopId,
        shopName: order.shopName,
        userId: userId,
        userName: userName,
        comment: comment,
        latestRating: rating,
      );

      unawaited(StoreReviewService.maybeRequestInAppReview(orderRating: rating.round()));
      return true;
    } catch (e) {
      debugPrint("Yorum kaydetme hatası: $e");
      return false;
    }
  }

  /// Yorum kayıtlarını paralel yazar, zaman aşımıyla korur, dükkan ve müşteri bildirimlerini gönderir
  /// ve dükkan puanını arka planda günceller.
  static Future<void> persistReviewWrites({
    required Map<String, dynamic> reviewData,
    required String orderId,
    required String shopId,
    String shopName = '',
    String userId = '',
    String userName = '',
    String comment = '',
    double? latestRating,
  }) async {
    final firestore = FirebaseFirestore.instance;
    final reviewDocRef = firestore.collection('Yorumlar').doc();
    final effectiveComment = comment.trim().isNotEmpty
        ? comment.trim()
        : (reviewData['comment'] ?? '').toString().trim();

    final Future<void> writeTasks = Future.wait<void>([
      reviewDocRef.set(reviewData),
      firestore
          .collection('Reviews')
          .add(reviewData)
          .then((_) {})
          .catchError((e) => debugPrint("Reviews yazma uyarısı: $e")),
      if (orderId.isNotEmpty)
        firestore
            .collection('Emirler')
            .doc(orderId)
            .set({
              'isRated': true,
              if (effectiveComment.isNotEmpty) 'customerReviewComment': effectiveComment,
            }, SetOptions(merge: true))
            .catchError((e) => debugPrint("Emirler isRated uyarısı: $e")),
    ]);

    try {
      await writeTasks.timeout(const Duration(seconds: 6));
    } on TimeoutException {
      // Yavaş ağlarda Firestore yazma işlemi yerel kuyruğa alınır ve arka planda sunucuya iletilir;
      // kullanıcıyı bekletmeden işlemi tamamla.
      debugPrint("Yorum gönderimi zaman aşımı (arka planda senkronize edilecek).");
    }

    if (shopId.isNotEmpty) {
      unawaited(
        recalculateShopRatingInBackground(
          shopId,
          latestRating: latestRating,
          orderId: orderId,
        ),
      );
    }
  }

  /// Dükkanın ortalama puanını ve toplam yorum sayısını kullanıcıyı bekletmeden arka planda günceller.
  static Future<void> recalculateShopRatingInBackground(
    String shopId, {
    double? latestRating,
    String? orderId,
  }) async {
    if (shopId.isEmpty) return;
    final firestore = FirebaseFirestore.instance;
    try {
      final dukkanCol = firestore.collection('Dukkanlar');
      final Set<String> relatedIds = {shopId};
      final Map<String, DocumentReference<Map<String, dynamic>>> targetDocs = {};

      // Tüm eşleşen aktif Dukkanlar belgelerini topla (boş iskelet / silinmiş belgeleri atla)
      final directSnap = await dukkanCol.doc(shopId).get().timeout(const Duration(seconds: 6));
      final queries = await Future.wait([
        dukkanCol.where('mugut_id', isEqualTo: shopId).get(),
        dukkanCol.where('id', isEqualTo: shopId).get(),
        dukkanCol.where('phone', isEqualTo: shopId).get(),
      ]).timeout(const Duration(seconds: 6));

      void collectDoc(DocumentSnapshot<Map<String, dynamic>> snap) {
        if (!snap.exists) return;
        final data = snap.data();
        if (data == null || data['deleted'] == true) return;
        final name = (data['restaurantName'] ?? data['name'] ?? '').toString().trim();
        if (name.isEmpty) return;
        targetDocs[snap.id] = snap.reference;
        relatedIds.add(snap.id);
        for (final key in ['mugut_id', 'id', 'phone']) {
          final v = data[key]?.toString().trim() ?? '';
          if (v.isNotEmpty) relatedIds.add(v);
        }
      }

      collectDoc(directSnap);
      for (final q in queries) {
        for (final d in q.docs) {
          collectDoc(d);
        }
      }

      final idList = relatedIds.where((e) => e.isNotEmpty).take(9).toList();
      final querySnapshot = await firestore
          .collection('Yorumlar')
          .where(
            Filter.or(
              Filter('shopId', whereIn: idList),
              Filter('shop_id', whereIn: idList),
              Filter('restaurantId', whereIn: idList),
            ),
          )
          .get()
          .timeout(const Duration(seconds: 10));

      double totalRating = 0;
      int count = 0;
      bool containsNewReview = false;
      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        final r = double.tryParse(data['rating']?.toString() ?? '0') ?? 0.0;
        if (r > 0) {
          totalRating += r;
          count++;
        }
        if (orderId != null && orderId.isNotEmpty && data['orderId'] == orderId) {
          containsNewReview = true;
        }
      }

      if (!containsNewReview && latestRating != null && latestRating > 0) {
        totalRating += latestRating;
        count++;
      }

      if (count > 0) {
        final avg = double.parse((totalRating / count).toStringAsFixed(1));
        for (final ref in targetDocs.values) {
          await ref.update({'rating': avg, 'reviewCount': count});
        }
      }
    } catch (shopErr) {
      debugPrint("Dükkan puan güncelleme hatası: $shopErr");
    }
  }
}

