import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mugut_gelsin/models/review_model.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:google_fonts/google_fonts.dart';

class AllReviewsPage extends StatefulWidget {
  final String restaurantId;
  final String? docId;
  final String restaurantName;

  const AllReviewsPage({
    super.key,
    required this.restaurantId,
    this.docId,
    required this.restaurantName,
  });

  @override
  State<AllReviewsPage> createState() => _AllReviewsPageState();
}

class _AllReviewsPageState extends State<AllReviewsPage> {
  Stream<QuerySnapshot>? _reviewsStream;
  bool _hasValidIds = false;
  String _restaurantName = "";

  @override
  void initState() {
    super.initState();
    _restaurantName = widget.restaurantName.trim();
    if (_restaurantName.isEmpty) {
      _fetchRestaurantNameIfNeeded();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        try {
          Provider.of<NavigationProvider>(context, listen: false).setIsInsideRestaurant(true);
        } catch (_) {}
      }
    });

    final List<String> validIds = [
      widget.restaurantId,
      if (widget.docId != null && widget.docId!.isNotEmpty) widget.docId!,
    ].where((id) => id.trim().isNotEmpty).toSet().toList();

    if (validIds.isNotEmpty) {
      _hasValidIds = true;
      _reviewsStream = FirebaseFirestore.instance
          .collection('Yorumlar')
          .where(
            Filter.or(
              Filter('shopId', whereIn: validIds),
              Filter('shop_id', whereIn: validIds),
              Filter('restaurantId', whereIn: validIds),
            ),
          )
          .snapshots();
    }
  }

  Future<void> _fetchRestaurantNameIfNeeded() async {
    try {
      final List<String> candidates = [
        if (widget.docId != null && widget.docId!.isNotEmpty) widget.docId!,
        if (widget.restaurantId.isNotEmpty) widget.restaurantId,
      ];
      for (final id in candidates) {
        final doc = await FirebaseFirestore.instance.collection('Restoranlar').doc(id).get();
        if (doc.exists) {
          final data = doc.data();
          final name = data?['name'] ?? data?['title'] ?? data?['restaurantName'];
          if (name != null && name.toString().trim().isNotEmpty && mounted) {
            setState(() {
              _restaurantName = name.toString().trim();
            });
            return;
          }
        }
      }
      for (final id in candidates) {
        final q = await FirebaseFirestore.instance
            .collection('Restoranlar')
            .where('id', isEqualTo: id)
            .limit(1)
            .get();
        if (q.docs.isNotEmpty && mounted) {
          final name = q.docs.first.data()['name'] ?? q.docs.first.data()['title'];
          if (name != null && name.toString().trim().isNotEmpty) {
            setState(() {
              _restaurantName = name.toString().trim();
            });
            return;
          }
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    try {
      Provider.of<NavigationProvider>(context, listen: false).setIsInsideRestaurant(false);
    } catch (_) {}
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);
    final lang = langProvider.selectedLang;
    final isRu = lang == 'RU';
    final isTr = lang == 'TR';

    return Scaffold(
      backgroundColor: const Color(0xFF531ABF),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF531ABF), // Canlı elektrik menekşe moru (Görsel 2 ile birebir aynı)
                Color(0xFF3B1488), // Zengin kraliyet moru
                Color(0xFF240954), // Derin kadife gece moru
              ],
              stops: [0.0, 0.55, 1.0],
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // 1. Üst Bar: Pil/Saat alanıyla tek parça, dikişsiz birleşik başlık (Görsel 2)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: SizedBox(
                    height: 44,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Geri butonu
                        Positioned(
                          left: 0,
                          child: IconButton(
                            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ),
                        // Ortadaki Restoran Başlığı (damak)
                        Center(
                          child: Text(
                            _restaurantName.isNotEmpty
                                ? _restaurantName
                                : (isRu ? "Все комментарии" : (isTr ? "Tüm Yorumlar" : "Ähli komentariýalar")),
                            style: GoogleFonts.nunito(
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              fontSize: 18,
                              letterSpacing: -0.3,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                // 2. Beyaz İçerik Alanı
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF8F9FB),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(24),
                        topRight: Radius.circular(24),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(24),
                        topRight: Radius.circular(24),
                      ),
          child: !_hasValidIds
              ? _buildEmptyState(isRu, isTr)
              : StreamBuilder<QuerySnapshot>(
                  stream: _reviewsStream,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Text(
                          "${isRu ? 'Ошибка' : 'Säwlik'}: ${snapshot.error}",
                          style: const TextStyle(fontFamily: 'Nunito', color: Colors.red),
                        ),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: Color(0xFF5D3EBC)),
                      );
                    }

                    final docs = snapshot.data?.docs ?? [];
                    if (docs.isEmpty) {
                      return _buildEmptyState(isRu, isTr);
                    }

                    final list = docs.map((doc) => doc.data() as Map<String, dynamic>).toList();
                    list.sort((a, b) {
                      final tA = a['createdAt'] ?? a['timestamp'];
                      final tB = b['createdAt'] ?? b['timestamp'];
                      if (tA is Timestamp && tB is Timestamp) {
                        return tB.compareTo(tA);
                      }
                      return 0;
                    });

                    final reviews = list.map((m) => Review.fromMap(m)).toList();

                    // Calculate stats
                    double totalRating = 0;
                    for (var r in reviews) {
                      totalRating += r.rating;
                    }

                    final double avgRating = reviews.isNotEmpty ? (totalRating / reviews.length) : 0.0;

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                      physics: const BouncingScrollPhysics(),
                      itemCount: reviews.length + 1,
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return _buildTopHeaderBar(
                            avgRating: avgRating,
                            reviewCount: reviews.length,
                            isRu: isRu,
                            isTr: isTr,
                          );
                        }

                        final review = reviews[index - 1];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _buildReviewCard(context, review, langProvider, isRu, isTr),
                        );
                      },
                    );
                  },
                ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopHeaderBar({
    required double avgRating,
    required int reviewCount,
    required bool isRu,
    required bool isTr,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14, top: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            "$reviewCount ${isRu ? 'отзывов' : (isTr ? 'değerlendirme' : 'ses berildi')}",
            style: GoogleFonts.nunito(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1E1B4B),
              letterSpacing: -0.3,
            ),
          ),
          if (avgRating > 0)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 19),
                const SizedBox(width: 3),
                Text(
                  avgRating.toStringAsFixed(1),
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF1E1B4B),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildReviewCard(
    BuildContext context,
    Review review,
    LanguageProvider langProvider,
    bool isRu,
    bool isTr,
  ) {
    final userInitial = review.userName.trim().isNotEmpty
        ? review.userName.trim()[0].toUpperCase()
        : "U";

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Avatar + Name/Date + Rating Badge
          Row(
            children: [
              // User Avatar
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: Color(0xFFEDE9FE),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    userInitial,
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      color: const Color(0xFF432098),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // User Name and Date
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.userName,
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                        color: const Color(0xFF111827),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "${review.timestamp.day.toString().padLeft(2, '0')}.${review.timestamp.month.toString().padLeft(2, '0')}.${review.timestamp.year}",
                      style: const TextStyle(
                        fontFamily: 'Nunito',
                        color: Color(0xFF9CA3AF),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              // Rating (Clean, borderless, no yellow box)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.star_rounded,
                    color: Color(0xFFF59E0B),
                    size: 18,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    review.rating.toStringAsFixed(1),
                    style: GoogleFonts.nunito(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF1F2937),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Review Comment Text
          if (review.comment.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              review.comment.trim(),
              style: const TextStyle(
                fontFamily: 'Nunito',
                color: Color(0xFF1F2937),
                fontSize: 13.5,
                height: 1.45,
                fontWeight: FontWeight.w700, // Kalın yazı
              ),
            ),
          ],

          // Restaurant Reply Box
          if (review.reply != null && review.reply!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F3FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFDDD6FE)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.storefront_rounded, size: 15, color: Color(0xFF5D3EBC)),
                      const SizedBox(width: 5),
                      Text(
                        langProvider.translate('restaurant_reply'),
                        style: const TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF5D3EBC),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    review.reply!,
                    style: const TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 12,
                      color: Color(0xFF374151),
                      fontStyle: FontStyle.italic,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Ordered Items Chips
          if (review.orderedItems.isNotEmpty) ...[
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: review.orderedItems.map((item) {
                  final name = item['name']?.toString() ?? '';
                  final imageUrl = item['imageUrl']?.toString() ?? item['image_url']?.toString() ?? '';
                  final qty = item['quantity'] ?? 1;

                  return Container(
                    margin: const EdgeInsets.only(right: 7),
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE5E7EB), width: 0.8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (imageUrl.isNotEmpty) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(5),
                            child: kIsWeb
                                ? Image.network(
                                    imageUrl,
                                    width: 24,
                                    height: 24,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) => Container(
                                      width: 24,
                                      height: 24,
                                      color: const Color(0xFFF3F4F6),
                                      child: const Icon(Icons.fastfood_rounded, size: 13, color: Color(0xFF9CA3AF)),
                                    ),
                                  )
                                : CachedNetworkImage(
                                    imageUrl: imageUrl,
                                    width: 24,
                                    height: 24,
                                    fit: BoxFit.cover,
                                    memCacheWidth: 60,
                                    memCacheHeight: 60,
                                    placeholder: (context, url) => Container(
                                      width: 24,
                                      height: 24,
                                      color: const Color(0xFFF3F4F6),
                                    ),
                                    errorWidget: (context, url, error) => Container(
                                      width: 24,
                                      height: 24,
                                      color: const Color(0xFFF3F4F6),
                                      child: const Icon(Icons.fastfood_rounded, size: 13, color: Color(0xFF9CA3AF)),
                                    ),
                                  ),
                          ),
                          const SizedBox(width: 6),
                        ] else ...[
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: const Color(0xFFEDE9FE),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: const Icon(Icons.fastfood_rounded, size: 13, color: Color(0xFF5D3EBC)),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Text(
                          "$qty × $name",
                          style: const TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF374151),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }


  Widget _buildEmptyState(bool isRu, bool isTr) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: const Color(0xFF5D3EBC).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.rate_review_outlined,
                size: 36,
                color: Color(0xFF5D3EBC),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isRu
                  ? "Комментариев пока нет."
                  : (isTr ? "Henüz değerlendirme yok." : "Heniz komentariýa ýazylmady."),
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Color(0xFF130A2A),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isRu
                  ? "Будьте первым, кто оставит отзыв!"
                  : (isTr
                      ? "İlk değerlendirmeyi siz yapın!"
                      : "Bu restorana birinji bolup baha beriň!"),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontSize: 13,
                color: Color(0xFF6B7280),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

