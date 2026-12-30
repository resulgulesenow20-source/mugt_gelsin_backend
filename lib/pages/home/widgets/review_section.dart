import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mugut_gelsin/models/review_model.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/pages/restaurant/all_reviews_page.dart';

class ReviewSection extends StatefulWidget {
  final String restaurantId;
  final String? docId;
  final String? restaurantName;
  const ReviewSection({
    super.key,
    required this.restaurantId,
    this.docId,
    this.restaurantName,
  });

  @override
  State<ReviewSection> createState() => _ReviewSectionState();
}

class _ReviewSectionState extends State<ReviewSection> with AutomaticKeepAliveClientMixin<ReviewSection> {
  int _currentPage = 0;
  late ScrollController _scrollController;
  Stream<QuerySnapshot>? _reviewsStream;
  bool _hasValidIds = false;
  List<QueryDocumentSnapshot>? _cachedDocs;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);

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
    } else {
      _hasValidIds = false;
    }
  }

  @override
  void didUpdateWidget(covariant ReviewSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.restaurantId != widget.restaurantId || oldWidget.docId != widget.docId) {
      _currentPage = 0;
      _cachedDocs = null;
      _scrollController.removeListener(_onScroll);
      _scrollController.dispose();
      _scrollController = ScrollController();
      _scrollController.addListener(_onScroll);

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
      } else {
        _hasValidIds = false;
        _reviewsStream = null;
      }
      updateKeepAlive();
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final currentScroll = _scrollController.position.pixels;
    final itemWidth = MediaQuery.of(context).size.width * 0.85;
    int page = (currentScroll / itemWidth).round();
    if (page < 0) page = 0;
    if (page != _currentPage) {
      setState(() {
        _currentPage = page;
      });
    }
  }

  Widget _buildReviewsList(List<QueryDocumentSnapshot> docs) {
    final list = docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return data;
    }).toList();
    
    // Sort in memory descending
    list.sort((a, b) {
      final tA = a['createdAt'] ?? a['timestamp'];
      final tB = b['createdAt'] ?? b['timestamp'];
      if (tA is Timestamp && tB is Timestamp) {
        return tB.compareTo(tA);
      }
      return 0;
    });

    final commentedReviews = list
        .map((m) => Review.fromMap(m))
        .where((r) => r.comment.trim().isNotEmpty)
        .toList();

    if (commentedReviews.isEmpty) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 94,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: commentedReviews.length,
        itemBuilder: (context, index) {
          final review = commentedReviews[index];

          return Container(
            width: MediaQuery.of(context).size.width * 0.78,
            margin: EdgeInsets.only(right: index == commentedReviews.length - 1 ? 0 : 10),
            child: _buildReviewCard(context, review),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isRu = Provider.of<LanguageProvider>(context).selectedLang == 'RU';
    
    if (!_hasValidIds) {
      return _buildSection(0, _buildEmptyState(isRu), isRu);
    }

    return StreamBuilder<QuerySnapshot>(
      stream: _reviewsStream,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          _cachedDocs = snapshot.data!.docs;
        }

        final count = _cachedDocs?.length ?? 0;

        Widget content;
        if (snapshot.hasError) {
          content = Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(
              isRu ? "Ошибка при загрузке комментариев: ${snapshot.error}" : "Komentariýalar ýüklenende säwlik ýüze çykdy: ${snapshot.error}",
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
          );
        } else if (_cachedDocs == null && snapshot.connectionState == ConnectionState.waiting) {
          content = const SizedBox(height: 100, child: Center(child: CircularProgressIndicator(color: Color(0xFF5D24C6))));
        } else if (count == 0) {
          content = _buildEmptyState(isRu);
        } else {
          content = _buildReviewsList(_cachedDocs!);
        }

        return _buildSection(count, content, isRu);
      },
    );
  }

  Widget _buildEmptyState(bool isRu) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: Text(
        isRu ? "Комментариев пока нет. Будьте первым!" : "Heniz komentariýa ýazylmady. Ilkinji komentariýany siz ýazyň!",
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildSection(int reviewCount, Widget content, bool isRu) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              reviewCount > 0 
                  ? (isRu ? "Комментарии ($reviewCount)" : "Komentariýa ($reviewCount)")
                  : (isRu ? "Комментарии" : "Komentariýa"),
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1E0A45),
                letterSpacing: -0.3,
              ),
            ),
            if (reviewCount > 0)
              InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AllReviewsPage(
                        restaurantId: widget.restaurantId,
                        docId: widget.docId,
                        restaurantName: widget.restaurantName ?? "",
                      ),
                    ),
                  );
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isRu ? "Все комментарии" : "Ählisini gör",
                      style: const TextStyle(
                        fontFamily: 'Nunito',
                        color: Color(0xFF5D3EBC),
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(Icons.chevron_right_rounded, size: 15, color: Color(0xFF5D3EBC)),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        content,
      ],
    );
  }

  Widget _buildReviewCard(BuildContext context, Review review) {
    final initialLetter = review.userName.isNotEmpty ? review.userName[0].toUpperCase() : 'M';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF3F4F6), width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Top Row: User Avatar, Name, Stars next to Name & Date
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  color: Color(0xFFEDE9FE),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    initialLetter,
                    style: const TextStyle(
                      fontFamily: 'Nunito',
                      color: Color(0xFF5D24C6),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  review.userName,
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                    color: Color(0xFF1E0A45),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              // ⭐ Yıldızlar ismin hemen yanında
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                  5,
                  (index) {
                    final isFilled = index < review.rating.round();
                    return Icon(
                      isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: isFilled ? const Color(0xFFFFB800) : Colors.grey.shade300,
                      size: 13,
                    );
                  },
                ),
              ),
              const Spacer(),
              Text(
                "${review.timestamp.day.toString().padLeft(2, '0')}.${review.timestamp.month.toString().padLeft(2, '0')}.${review.timestamp.year}",
                style: const TextStyle(
                  fontFamily: 'Nunito',
                  color: Color(0xFF475569),
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),

          // Aşağısında müşterinin yazdığı yorum (kalın yazılarla!)
          if (review.comment.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2.0),
              child: Text(
                review.comment.trim(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Nunito',
                  color: Color(0xFF1F2937),
                  fontSize: 12,
                  fontWeight: FontWeight.w700, // Biraz kalın yazılarla
                  height: 1.3,
                ),
              ),
            ),

          // Ordered Items Pills
          if (review.orderedItems.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: review.orderedItems.map((item) {
                  final name = item['name']?.toString() ?? '';
                  final imageUrl = item['imageUrl']?.toString() ?? item['image_url']?.toString() ?? '';
                  final qty = item['quantity'] ?? 1;

                  return Container(
                    margin: const EdgeInsets.only(right: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: const Color(0xFFF3F4F6)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (imageUrl.isNotEmpty) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: kIsWeb
                                ? Image.network(
                                    imageUrl,
                                    width: 13,
                                    height: 13,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, url, error) => const SizedBox(),
                                  )
                                : CachedNetworkImage(
                                    imageUrl: imageUrl,
                                    width: 13,
                                    height: 13,
                                    fit: BoxFit.cover,
                                    memCacheWidth: 40,
                                    memCacheHeight: 40,
                                    errorWidget: (context, url, error) => const SizedBox(),
                                  ),
                          ),
                          const SizedBox(width: 3),
                        ],
                        Text(
                          "$qty × $name",
                          style: const TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

