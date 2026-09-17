import 'package:cloud_firestore/cloud_firestore.dart';

class FlashDiscountTier {
  final double min;
  final double discount;

  FlashDiscountTier({required this.min, required this.discount});

  factory FlashDiscountTier.fromMap(Map<String, dynamic> map) {
    return FlashDiscountTier(
      min: (map['min'] as num?)?.toDouble() ?? 0.0,
      discount: (map['discount'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class FlashDiscountCampaign {
  final bool isActive;
  final String title;
  final String titleTm;
  final String titleRu;
  final String titleTr;
  final String subtitle;
  final String subtitleTm;
  final String subtitleRu;
  final String subtitleTr;
  final int durationMinutes;
  final bool allRestaurants;
  final List<String> restaurantIds;
  final List<FlashDiscountTier> tiers;
  final DateTime? startTime;

  FlashDiscountCampaign({
    required this.isActive,
    required this.title,
    required this.titleTm,
    required this.titleRu,
    required this.titleTr,
    required this.subtitle,
    required this.subtitleTm,
    required this.subtitleRu,
    required this.subtitleTr,
    required this.durationMinutes,
    required this.allRestaurants,
    required this.restaurantIds,
    required this.tiers,
    this.startTime,
  });

  String getLocalizedTitle(String lang) {
    if (lang == 'RU') return titleRu.isNotEmpty ? titleRu : (title.isNotEmpty ? title : 'ФЛЭШ СКИДКИ');
    if (lang == 'TR') return titleTr.isNotEmpty ? titleTr : (title.isNotEmpty ? title : 'YEMEKTE FLAŞ');
    return titleTm.isNotEmpty ? titleTm : (title.isNotEmpty ? title : 'TAGAMDA FLAŞ');
  }

  String getLocalizedSubtitle(String lang) {
    if (lang == 'RU') return subtitleRu.isNotEmpty ? subtitleRu : (subtitle.isNotEmpty ? subtitle : 'минут закажите из этих ресторанов и получите скидку!');
    if (lang == 'TR') return subtitleTr.isNotEmpty ? subtitleTr : (subtitle.isNotEmpty ? subtitle : 'içinde bu restoranlardan sipariş ver, indirimlerden birini kap!');
    return subtitleTm.isNotEmpty ? subtitleTm : (subtitle.isNotEmpty ? subtitle : 'minut içinde bu restoranlardan sargyt et, arzanladyşlary kap!');
  }

  factory FlashDiscountCampaign.fromFirestore(DocumentSnapshot doc) {
    if (!doc.exists || doc.data() == null) {
      return FlashDiscountCampaign.empty();
    }
    final data = doc.data() as Map<String, dynamic>;

    DateTime? st;
    if (data['start_time'] is Timestamp) {
      st = (data['start_time'] as Timestamp).toDate();
    } else if (data['reset_at'] != null) {
      st = DateTime.tryParse(data['reset_at'].toString());
    }

    final rawTiers = data['tiers'] as List<dynamic>? ?? [];
    final parsedTiers = rawTiers
        .map((t) => FlashDiscountTier.fromMap(Map<String, dynamic>.from(t as Map)))
        .toList();

    final rawResIds = data['restaurant_ids'] as List<dynamic>? ?? [];
    final resList = rawResIds.map((e) => e.toString()).toList();

    return FlashDiscountCampaign(
      isActive: data['is_active'] ?? true,
      title: data['title'] ?? 'TAGAMDA FLAŞ',
      titleTm: data['title_tm'] ?? data['title'] ?? 'TAGAMDA FLAŞ',
      titleRu: data['title_ru'] ?? 'ФЛЭШ СКИДКИ',
      titleTr: data['title_tr'] ?? 'YEMEKTE FLAŞ',
      subtitle: data['subtitle'] ?? 'minut içinde bu restoranlardan sargyt et, arzanladyşlary kap!',
      subtitleTm: data['subtitle_tm'] ?? data['subtitle'] ?? 'minut içinde bu restoranlardan sargyt et, arzanladyşlary kap!',
      subtitleRu: data['subtitle_ru'] ?? 'минут закажите из этих ресторанов и получите скидку!',
      subtitleTr: data['subtitle_tr'] ?? 'içinde bu restoranlardan sipariş ver, indirimlerden birini kap!',
      durationMinutes: (data['duration_minutes'] as num?)?.toInt() ?? 15,
      allRestaurants: data['all_restaurants'] ?? true,
      restaurantIds: resList,
      tiers: parsedTiers.isNotEmpty
          ? parsedTiers
          : [
              FlashDiscountTier(min: 50, discount: 15),
              FlashDiscountTier(min: 100, discount: 30),
              FlashDiscountTier(min: 150, discount: 50),
              FlashDiscountTier(min: 200, discount: 70),
            ],
      startTime: st,
    );
  }

  factory FlashDiscountCampaign.empty() {
    return FlashDiscountCampaign(
      isActive: false,
      title: 'TAGAMDA FLAŞ',
      titleTm: 'TAGAMDA FLAŞ',
      titleRu: 'ФЛЭШ СКИДКИ',
      titleTr: 'YEMEKTE FLAŞ',
      subtitle: 'minut içinde bu restoranlardan sargyt et, arzanladyşlary kap!',
      subtitleTm: 'minut içinde bu restoranlardan sargyt et, arzanladyşlary kap!',
      subtitleRu: 'минут закажите из этих ресторанов и получите скидку!',
      subtitleTr: 'içinde bu restoranlardan sipariş ver, indirimlerden birini kap!',
      durationMinutes: 15,
      allRestaurants: true,
      restaurantIds: const [],
      tiers: const [],
    );
  }

  /// Kalan saniyeyi hesaplar.
  int getRemainingSeconds() {
    if (startTime == null) {
      return durationMinutes * 60;
    }
    final now = DateTime.now();
    final totalDurationSec = durationMinutes * 60;
    final diffSec = now.difference(startTime!).inSeconds;

    if (diffSec < 0) return totalDurationSec;

    final remaining = totalDurationSec - (diffSec % totalDurationSec);
    return remaining > 0 ? remaining : 0;
  }
}
