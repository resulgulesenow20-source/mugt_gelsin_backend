import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Prompts the native Google Play / App Store rating sheet at positive moments
/// and opens the store listing directly from Profile.
class StoreReviewService {
  static const String _kLastPromptMsKey = 'store_review_last_prompt_ms_v1';
  static const String _kPromptCountKey = 'store_review_prompt_count_v1';
  static const String _kRatedManuallyKey = 'store_review_opened_manually_v1';
  static const String _appStoreId = '6844140342';

  static Future<void> maybeRequestInAppReview({int? orderRating}) async {
    if (kIsWeb) return;
    if (orderRating != null && orderRating < 4) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_kRatedManuallyKey) ?? false) return;

      final int count = prefs.getInt(_kPromptCountKey) ?? 0;
      if (count >= 3) return;

      final int lastMs = prefs.getInt(_kLastPromptMsKey) ?? 0;
      final int nowMs = DateTime.now().millisecondsSinceEpoch;
      const int cooldownMs = 21 * 24 * 60 * 60 * 1000; // 21 days
      if (lastMs > 0 && (nowMs - lastMs) < cooldownMs) return;

      await Future.delayed(const Duration(milliseconds: 1200));
      final InAppReview review = InAppReview.instance;
      if (await review.isAvailable()) {
        await review.requestReview();
        await prefs.setInt(_kLastPromptMsKey, nowMs);
        await prefs.setInt(_kPromptCountKey, count + 1);
      }
    } catch (e) {
      debugPrint('StoreReviewService.maybeRequestInAppReview note: $e');
    }
  }

  static Future<void> openStoreListing() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kRatedManuallyKey, true);
    } catch (_) {}

    try {
      await InAppReview.instance.openStoreListing(appStoreId: _appStoreId);
    } catch (e) {
      debugPrint('StoreReviewService.openStoreListing error: $e');
    }
  }
}
