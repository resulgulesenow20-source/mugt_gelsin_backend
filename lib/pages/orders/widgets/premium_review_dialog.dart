import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mugut_gelsin/models/order_model.dart';
import 'package:mugut_gelsin/providers/order_tracking_provider.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart' as app_auth;
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/services/api_service.dart';
import 'package:mugut_gelsin/pages/orders/widgets/review_thanks_snackbar.dart';

class PremiumReviewDialog extends StatefulWidget {
  final OrderModel order;

  const PremiumReviewDialog({super.key, required this.order});

  @override
  State<PremiumReviewDialog> createState() => _PremiumReviewDialogState();
}

class _PremiumReviewDialogState extends State<PremiumReviewDialog> {
  double _serviceRating = 0.0;
  double _tasteRating = 0.0;
  double _speedRating = 0.0;

  final TextEditingController _commentController = TextEditingController();
  final Map<String, bool?> _itemRatings = {}; // true: like, false: dislike, null: none
  bool _isFavorite = false;
  bool _isLoading = false;

  double _shopRating = 0.0;
  double _serviceAvgRating = 0.0;
  double _tasteAvgRating = 0.0;
  double _speedAvgRating = 0.0;
  int _shopReviewCount = 0;
  int _shopCommentCount = 0;

  @override
  void initState() {
    super.initState();
    _seedFromCache();
    _fetchShopData();
  }

  void _seedFromCache() {
    final cached = ApiService.cachedRestaurants;
    if (cached == null || cached.isEmpty) return;
    final targetId = widget.order.shopId.trim().toLowerCase();
    for (final r in cached) {
      final matches = r.id.trim().toLowerCase() == targetId ||
          (r.docId ?? '').trim().toLowerCase() == targetId ||
          (r.mugutId ?? '').trim().toLowerCase() == targetId ||
          (r.phone ?? '').trim().toLowerCase() == targetId;
      if (matches) {
        final parsed = double.tryParse(r.rating.trim()) ?? 0.0;
        if (r.reviewCount > 0 && parsed > 0) {
          _shopRating = parsed;
          _serviceAvgRating = parsed;
          _tasteAvgRating = parsed;
          _speedAvgRating = parsed;
          _shopReviewCount = r.reviewCount;
        }
        break;
      }
    }
  }

  Future<void> _fetchShopData() async {
    final shopId = widget.order.shopId.trim();
    if (shopId.isEmpty) return;

    final firestore = FirebaseFirestore.instance;
    final Set<String> relatedIds = {shopId};

    // Add cached IDs (docId, mugutId, phone) for reliable review lookup
    final cached = ApiService.cachedRestaurants;
    if (cached != null) {
      final targetLower = shopId.toLowerCase();
      for (final r in cached) {
        if (r.id.trim().toLowerCase() == targetLower ||
            (r.docId ?? '').trim().toLowerCase() == targetLower ||
            (r.mugutId ?? '').trim().toLowerCase() == targetLower ||
            (r.phone ?? '').trim().toLowerCase() == targetLower) {
          for (final v in [r.id, r.docId ?? '', r.mugutId ?? '', r.phone ?? '']) {
            if (v.trim().isNotEmpty) relatedIds.add(v.trim());
          }
          break;
        }
      }
    }

    double fallbackRating = 0.0;
    int fallbackCount = 0;

    try {
      final dukkanCol = firestore.collection('Dukkanlar');
      final results = await Future.wait([
        dukkanCol.doc(shopId).get(),
        dukkanCol.where('mugut_id', isEqualTo: shopId).get(),
        dukkanCol.where('id', isEqualTo: shopId).get(),
        dukkanCol.where('phone', isEqualTo: shopId).get(),
      ]);

      void readShopDoc(DocumentSnapshot<Map<String, dynamic>> snap) {
        if (!snap.exists) return;
        final data = snap.data();
        if (data == null || data['deleted'] == true) return;
        relatedIds.add(snap.id);
        for (final k in ['mugut_id', 'id', 'phone']) {
          final v = data[k]?.toString().trim() ?? '';
          if (v.isNotEmpty) relatedIds.add(v);
        }
        final r = double.tryParse(data['rating']?.toString() ?? '') ?? 0.0;
        final c = (data['reviewCount'] as num?)?.toInt() ?? 0;
        if (c > fallbackCount || (c == fallbackCount && r > fallbackRating)) {
          fallbackCount = c;
          fallbackRating = r;
        }
      }

      readShopDoc(results[0] as DocumentSnapshot<Map<String, dynamic>>);
      for (int i = 1; i < results.length; i++) {
        final qs = results[i] as QuerySnapshot<Map<String, dynamic>>;
        for (final d in qs.docs) {
          readShopDoc(d);
        }
      }
    } catch (_) {}

    try {
      final idList = relatedIds.where((e) => e.isNotEmpty).take(9).toList();
      if (idList.isEmpty) return;

      final revSnap = await firestore
          .collection('Yorumlar')
          .where(
            Filter.or(
              Filter('shopId', whereIn: idList),
              Filter('shop_id', whereIn: idList),
              Filter('restaurantId', whereIn: idList),
            ),
          )
          .get();

      double ratingSum = 0.0;
      int ratingCnt = 0;
      double serviceSum = 0.0;
      int serviceCnt = 0;
      double tasteSum = 0.0;
      int tasteCnt = 0;
      double speedSum = 0.0;
      int speedCnt = 0;
      int commentCnt = 0;

      for (final doc in revSnap.docs) {
        final d = doc.data();
        final r = double.tryParse(d['rating']?.toString() ?? '') ?? 0.0;
        final sr = double.tryParse(d['serviceRating']?.toString() ?? '') ?? 0.0;
        final tr = double.tryParse(d['tasteRating']?.toString() ?? '') ?? 0.0;
        final sp = double.tryParse(d['speedRating']?.toString() ?? '') ?? 0.0;
        final comment = d['comment']?.toString().trim() ?? '';

        if (r > 0) {
          ratingSum += r;
          ratingCnt++;
        }
        if (sr > 0) {
          serviceSum += sr;
          serviceCnt++;
        }
        if (tr > 0) {
          tasteSum += tr;
          tasteCnt++;
        }
        if (sp > 0) {
          speedSum += sp;
          speedCnt++;
        }
        if (comment.isNotEmpty) {
          commentCnt++;
        }
      }

      if (!mounted) return;

      if (revSnap.docs.isNotEmpty) {
        final overall = ratingCnt > 0 ? (ratingSum / ratingCnt) : 0.0;
        setState(() {
          _shopReviewCount = ratingCnt > 0 ? ratingCnt : revSnap.docs.length;
          _shopCommentCount = commentCnt;
          _shopRating = overall;
          _serviceAvgRating = serviceCnt > 0 ? (serviceSum / serviceCnt) : overall;
          _tasteAvgRating = tasteCnt > 0 ? (tasteSum / tasteCnt) : overall;
          _speedAvgRating = speedCnt > 0 ? (speedSum / speedCnt) : overall;
        });
      } else {
        setState(() {
          _shopReviewCount = fallbackCount;
          _shopCommentCount = 0;
          _shopRating = fallbackCount > 0 ? fallbackRating : 0.0;
          _serviceAvgRating = fallbackCount > 0 ? fallbackRating : 0.0;
          _tasteAvgRating = fallbackCount > 0 ? fallbackRating : 0.0;
          _speedAvgRating = fallbackCount > 0 ? fallbackRating : 0.0;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _submit() async {
    final langProvider = context.read<LanguageProvider>();
    final isRu = langProvider.selectedLang == 'RU';
    final isTr = langProvider.selectedLang == 'TR';

    // En az bir puanlama seçilmiş olmalı
    if (_serviceRating == 0.0 && _tasteRating == 0.0 && _speedRating == 0.0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isRu
                ? "Пожалуйста, поставьте хотя бы одну оценку."
                : (isTr ? "Lütfen en az bir alanı puanlayın." : "Hemişelik azyndan bir bahalandyrma goýuň."),
            style: GoogleFonts.nunito(fontWeight: FontWeight.w600),
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    final authProvider = context.read<app_auth.AuthProvider>();
    final userId = (authProvider.userId?.trim().isNotEmpty == true)
        ? authProvider.userId!.trim()
        : (authProvider.user?.uid ?? "unknown");
    final userName = authProvider.userData?['name'] ?? (isRu ? "Пользователь" : "Ulanyjy");

    // Seçilen puanların ortalamasını genel rating olarak hesapla
    final activeRatings = [_serviceRating, _tasteRating, _speedRating].where((r) => r > 0).toList();
    final overallRating = activeRatings.isNotEmpty
        ? activeRatings.reduce((a, b) => a + b) / activeRatings.length
        : 5.0;

    // Ürün beğenilerini etiket olarak topla
    final List<String> tags = [];
    _itemRatings.forEach((itemName, isLiked) {
      if (isLiked == true) {
        tags.add("like:$itemName");
      } else if (isLiked == false) {
        tags.add("dislike:$itemName");
      }
    });

    final provider = context.read<OrderTrackingProvider>();
    bool success = false;
    try {
      success = await provider.submitReview(
        order: widget.order,
        userId: userId,
        userName: userName,
        rating: double.parse(overallRating.toStringAsFixed(1)),
        tasteRating: _tasteRating > 0 ? _tasteRating : overallRating,
        speedRating: _speedRating > 0 ? _speedRating : overallRating,
        serviceRating: _serviceRating > 0 ? _serviceRating : overallRating,
        comment: _commentController.text.trim(),
        tags: tags,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }

    if (!mounted) return;

    if (success && mounted) {
      showReviewThanksSnackBar(
        context,
        isRu
            ? "Спасибо за ваш отзыв!"
            : (isTr ? "Değerlendirmeniz için teşekkürler!" : "Bahalandyrmaňyz üçin sag boluň!"),
      );
      Navigator.pop(context);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isRu ? "Произошла ошибка, попробуйте снова." : "Säwlik ýüze çykdy, gaýtadan synanyşyň.",
            style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = context.watch<LanguageProvider>();
    final isRu = langProvider.selectedLang == 'RU';
    final isTr = langProvider.selectedLang == 'TR';
    final isTm = !isRu && !isTr;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      elevation: 0,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420, maxHeight: 720),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF8F9FA),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFDDD6FE), width: 1.2),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 1. Mor Başlık Alanı (X Kapatma + "Siparişini Değerlendir")
                  Container(
                    height: 52,
                    color: const Color(0xFF5D3EBC),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned(
                          left: 4,
                          child: IconButton(
                            icon: const Icon(Icons.close_rounded, color: Colors.white, size: 22),
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ),
                        Center(
                          child: Text(
                            isRu
                                ? "Оцените заказ"
                                : (isTr ? "Siparişini Değerlendir" : "Sargydy bahalandyryň"),
                            style: GoogleFonts.nunito(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 2. Kaydırılabilir İçerik Alanı
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // KART 1: Restoran Bilgisi ve Genel Puanlar
                          _buildRestaurantInfoCard(isTr, isRu),

                          const SizedBox(height: 12),

                          // KART 2: "Restoranı Değerlendir" (Servis, Lezzet, Teslimat 5'er Yıldız)
                          _buildRatingCriteriaCard(isTr, isRu, isTm),

                          const SizedBox(height: 12),

                          // KART 3: "Yorumun" (Metin Giriş Kutusu)
                          _buildCommentCard(isTr, isRu, isTm),

                          // KART 4: "Ürünleri Değerlendir" (Like / Dislike)
                          if (widget.order.items.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            _buildProductsReviewCard(isTr, isRu, isTm),
                          ],

                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),

                  // 3. Sabit Gönder Butonu (Mor Pill)
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: Color(0xFFF1F5F9), width: 1),
                      ),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF5D3EBC),
                          disabledBackgroundColor: const Color(0xFF9E8CD8),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                              )
                            : Text(
                                isRu ? "Отправить" : (isTr ? "Gönder" : "Iberiň"),
                                style: GoogleFonts.nunito(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // KART 1: Restoran Başlığı, Rozet ve Ortalama Puan Dağılımı
  // -------------------------------------------------------------
  Widget _buildRestaurantInfoCard(bool isTr, bool isRu) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Üst Satır: Restoran Adı + Favori Kalp Butonu
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  widget.order.shopName.isNotEmpty ? widget.order.shopName : "Gelsin",
                  style: GoogleFonts.nunito(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF111827),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              GestureDetector(
                onTap: () {
                  setState(() => _isFavorite = !_isFavorite);
                },
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isFavorite ? const Color(0xFFFEE2E2) : const Color(0xFFF8FAFC),
                    border: Border.all(
                      color: _isFavorite ? const Color(0xFFFCA5A5) : const Color(0xFFE2E8F0),
                      width: 1,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    _isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    size: 18,
                    color: _isFavorite ? const Color(0xFFEF4444) : const Color(0xFF475569),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Orta Bölüm: Büyük Mor Puan Rozeti + 3'lü Kriter Dökümü
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Büyük Mor Puan Rozeti (Örn: ★ 3.9)
              Container(
                width: 72,
                height: 52,
                decoration: BoxDecoration(
                  color: const Color(0xFF5D3EBC),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Icon(Icons.star_rounded, color: Color(0xFFFFD500), size: 19),
                    const SizedBox(width: 4),
                    Text(
                      _shopRating.toStringAsFixed(1),
                      style: GoogleFonts.nunito(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 16),

              // Sağ Taraf Kriter Çubukları (Servis, Lezzet, Teslimat)
              Expanded(
                child: Column(
                  children: [
                    _buildMiniRatingRow(isRu ? "Сервис:" : (isTr ? "Servis:" : "Hyzmat:"), _serviceAvgRating),
                    const SizedBox(height: 3),
                    _buildMiniRatingRow(isRu ? "Вкус:" : (isTr ? "Lezzet:" : "Tagam:"), _tasteAvgRating),
                    const SizedBox(height: 3),
                    _buildMiniRatingRow(isRu ? "Доставка:" : (isTr ? "Teslimat:" : "Eltip bermek:"), _speedAvgRating),
                  ],
                ),
              ),
            ],
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, thickness: 0.8, color: Color(0xFFF1F5F9)),
          ),

          // Alt Satır: Değerlendirme & Yorum Sayısı
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  const Icon(Icons.star_rounded, size: 15, color: Color(0xFF9CA3AF)),
                  const SizedBox(width: 4),
                  Text(
                    "$_shopReviewCount ${isRu ? 'Оценок' : (isTr ? 'Değerlendirme' : 'Bahalandyrma')}",
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      color: const Color(0xFF6B7280),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 14),
                width: 1,
                height: 12,
                color: const Color(0xFFE5E7EB),
              ),
              Row(
                children: [
                  const Icon(Icons.chat_bubble_outline_rounded, size: 13, color: Color(0xFF9CA3AF)),
                  const SizedBox(width: 4),
                  Text(
                    "$_shopCommentCount ${isRu ? 'Отзывов' : (isTr ? 'Yorum' : 'Teswir')}",
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      color: const Color(0xFF6B7280),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniRatingRow(String label, double rating) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        SizedBox(
          width: 70,
          child: Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF4B5563),
            ),
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(5, (index) {
            final filled = (index + 1) <= rating.round();
            return Icon(
              Icons.star_rounded,
              size: 13,
              color: filled ? const Color(0xFF5D3EBC) : const Color(0xFFE2E8F0),
            );
          }),
        ),
        const SizedBox(width: 6),
        Text(
          rating.toStringAsFixed(1),
          style: GoogleFonts.nunito(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF5D3EBC),
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // KART 2: "Restoranı Değerlendir" (Servis, Lezzet, Teslimat Etkileşimli Yıldızlar)
  // -------------------------------------------------------------
  Widget _buildRatingCriteriaCard(bool isTr, bool isRu, bool isTm) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isRu
                ? "Оцените ресторан"
                : (isTr ? "Restoranı Değerlendir" : "Restorany bahalandyryň"),
            style: GoogleFonts.nunito(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 12),

          // Servis / Hyzmat Satırı
          _buildInteractiveStarRow(
            label: isRu ? "Сервис:" : (isTr ? "Servis:" : "Hyzmat:"),
            currentValue: _serviceRating,
            onChanged: (val) => setState(() => _serviceRating = val),
          ),

          const SizedBox(height: 8),

          // Lezzet / Tagam Satırı
          _buildInteractiveStarRow(
            label: isRu ? "Вкус:" : (isTr ? "Lezzet:" : "Tagam:"),
            currentValue: _tasteRating,
            onChanged: (val) => setState(() => _tasteRating = val),
          ),

          const SizedBox(height: 8),

          // Teslimat / Eltip bermek Satırı
          _buildInteractiveStarRow(
            label: isRu ? "Доставка:" : (isTr ? "Teslimat:" : "Eltip bermek:"),
            currentValue: _speedRating,
            onChanged: (val) => setState(() => _speedRating = val),
          ),
        ],
      ),
    );
  }

  Widget _buildInteractiveStarRow({
    required String label,
    required double currentValue,
    required ValueChanged<double> onChanged,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 82,
          child: Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF374151),
            ),
          ),
        ),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(5, (index) {
              final starNum = index + 1.0;
              final isFilled = starNum <= currentValue;

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(starNum),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: AnimatedScale(
                    scale: isFilled ? 1.08 : 0.95,
                    duration: const Duration(milliseconds: 140),
                    child: Icon(
                      Icons.star_rounded,
                      size: 34,
                      color: isFilled
                          ? const Color(0xFF5D3EBC) // Görsel 2'deki gibi mor dolgu
                          : const Color(0xFFF1F5F9), // Seçilmemiş açık gri yıldız
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // KART 3: "Yorumun" (Metin Giriş Kutusu)
  // -------------------------------------------------------------
  Widget _buildCommentCard(bool isTr, bool isRu, bool isTm) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isRu ? "Ваш отзыв" : (isTr ? "Yorumun" : "Teswiriňiz"),
                style: GoogleFonts.nunito(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF111827),
                ),
              ),
              Text(
                isRu
                    ? "Правила публикации"
                    : (isTr ? "Yayınlanma Kriterleri" : "Düzgünler"),
                style: GoogleFonts.nunito(
                  fontSize: 11.5,
                  color: const Color(0xFF5D3EBC),
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.underline,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Gri Giriş Alanı (Odaklanınca dış çerçeve mor yanar, içeride kayma olmaz)
          TextField(
            controller: _commentController,
            maxLines: 3,
            maxLength: 500,
            scrollPadding: const EdgeInsets.only(bottom: 36),
            style: GoogleFonts.nunito(
              fontSize: 13.5,
              color: const Color(0xFF1E293B),
              fontWeight: FontWeight.w500,
            ),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              hintText: isRu
                  ? "Напишите ваш отзыв о заказе здесь..."
                  : (isTr
                      ? "Siparişinizle ilgili yorumunuzu buraya yazabilirsiniz"
                      : "Sargydyňyz barada pikiriňizi bu ýere ýazyp bilersiňiz..."),
              hintStyle: GoogleFonts.nunito(
                fontSize: 13,
                color: const Color(0xFF94A3B8),
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w400,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0), width: 0.8),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0), width: 0.8),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF5D3EBC), width: 1.5),
              ),
              counterText: "",
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // KART 4: "Ürünleri Değerlendir" (Like / Dislike Butonları)
  // -------------------------------------------------------------
  Widget _buildProductsReviewCard(bool isTr, bool isRu, bool isTm) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isRu
                ? "Оцените товары"
                : (isTr ? "Ürünleri Değerlendir" : "Harytlary bahalandyryň"),
            style: GoogleFonts.nunito(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 10),

          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: widget.order.items.length,
            separatorBuilder: (_, _) => const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Divider(height: 1, thickness: 0.6, color: Color(0xFFF1F5F9)),
            ),
            itemBuilder: (context, index) {
              final item = widget.order.items[index];
              final currentRating = _itemRatings[item.name];

              return Row(
                children: [
                  Expanded(
                    child: Text(
                      item.name,
                      style: GoogleFonts.nunito(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1E293B),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Dislike Butonu
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        if (_itemRatings[item.name] == false) {
                          _itemRatings.remove(item.name);
                        } else {
                          _itemRatings[item.name] = false;
                        }
                      });
                    },
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: currentRating == false
                            ? const Color(0xFFFEE2E2)
                            : Colors.white,
                        border: Border.all(
                          color: currentRating == false
                              ? const Color(0xFFEF4444)
                              : const Color(0xFFE2E8F0),
                          width: 1,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        currentRating == false
                            ? Icons.thumb_down_rounded
                            : Icons.thumb_down_outlined,
                        size: 17,
                        color: currentRating == false
                            ? const Color(0xFFEF4444)
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ),

                  const SizedBox(width: 8),

                  // Like Butonu
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        if (_itemRatings[item.name] == true) {
                          _itemRatings.remove(item.name);
                        } else {
                          _itemRatings[item.name] = true;
                        }
                      });
                    },
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: currentRating == true
                            ? const Color(0xFFEDE9FE)
                            : Colors.white,
                        border: Border.all(
                          color: currentRating == true
                              ? const Color(0xFF5D3EBC)
                              : const Color(0xFFE2E8F0),
                          width: 1,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        currentRating == true
                            ? Icons.thumb_up_rounded
                            : Icons.thumb_up_outlined,
                        size: 17,
                        color: currentRating == true
                            ? const Color(0xFF5D3EBC)
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
