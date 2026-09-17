import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class SlimBannerItem {
  final String id;
  final String? imageUrl;
  final String subtitle;
  final String discountTitle;
  final String badgeText;
  final String tagTitle;
  final String couponCode;
  final String foodAsset;
  final Color bgStartColor;
  final Color bgEndColor;
  final String target;
  final bool isActive;
  final int order;

  SlimBannerItem({
    required this.id,
    this.imageUrl,
    this.subtitle = "Ilkinji sargydyňyzda jemi",
    this.discountTitle = "25 TMT SOWGAT",
    this.badgeText = "Bu aýda geçerli",
    this.tagTitle = "GELSIN FIRSAT",
    this.couponCode = "GELSIN25",
    this.foodAsset = "assets/images/hamburger.png",
    this.bgStartColor = const Color(0xFF2E1065),
    this.bgEndColor = const Color(0xFF6D28D9),
    this.target = "wallet",
    this.isActive = true,
    this.order = 1,
  });

  factory SlimBannerItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return SlimBannerItem(
      id: doc.id,
      imageUrl: data['imageUrl'] ?? data['image'],
      subtitle: data['subtitle'] ?? data['sub_title'] ?? "Ilkinji sargydyňyzda jemi",
      discountTitle: data['discountTitle'] ?? data['title'] ?? "25 TMT SOWGAT",
      badgeText: data['badgeText'] ?? data['badge'] ?? "Bu aý geçerli",
      tagTitle: data['tagTitle'] ?? data['tag'] ?? "GELSIN FIRSAT",
      couponCode: data['couponCode'] ?? data['code'] ?? "GELSIN25",
      foodAsset: data['foodAsset'] ?? "assets/images/hamburger.png",
      target: data['target'] ?? "wallet",
      isActive: data['isActive'] ?? data['is_active'] ?? true,
      order: (data['order'] is int)
          ? data['order']
          : int.tryParse(data['order']?.toString() ?? '1') ?? 1,
    );
  }
}
