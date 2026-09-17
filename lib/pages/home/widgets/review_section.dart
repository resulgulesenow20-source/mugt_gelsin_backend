import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mugut_gelsin/models/review_model.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/pages/restaurant/all_reviews_page.dart';

class ReviewSection extends StatefulWidget {
  final String restaurantId;
  final String? docId;
  const ReviewSection({super.key, required this.restaurantId, this.docId});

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

    return SizedBox(
      height: 124,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: list.length,
        itemBuilder: (context, index) {
          final reviewData = list[index];
          final review = Review.fromMap(reviewData);

          return Container(
            width: MediaQuery.of(context).size.width * 0.78,
            margin: EdgeInsets.only(right: index == list.length - 1 ? 0 : 10),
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
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: Text(
        isRu ? "Комментариев пока нет. Будьте первым!" : "Heniz komentariýa ýazylmady. Ilkinji komentariýany siz ýazyň!",
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w600),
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
                fontFamily: 'Inter',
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
                        restaurantName: "",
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
                        fontFamily: 'Inter',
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
        const SizedBox(height: 6),
        content,
      ],
    );
  }

  Widget _buildReviewCard(BuildContext context, Review review) {
    final initialLetter = review.userName.isNotEmpty ? review.userName[0].toUpperCase() : 'M';
    final isPositive = review.rating >= 4.0;
    final isNeutral = review.rating >= 3.0 && review.rating < 4.0;

    final Color badgeBg = isPositive
        ? const Color(0xFFECFDF5)
        : (isNeutral ? const Color(0xFFFEF3C7) : const Color(0xFFFEF2F2));
    final Color badgeText = isPositive
        ? const Color(0xFF059669)
        : (isNeutral ? const Color(0xFFD97706) : const Color(0xFFDC2626));
    final Color badgeBorder = isPositive
        ? const Color(0xFFA7F3D0)
        : (isNeutral ? const Color(0xFFFDE68A) : const Color(0xFFFECACA));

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
          // Top Row: User Avatar, Name & Date
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  color: Color(0xFFEDE9FE),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    initialLetter,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      color: Color(0xFF5D24C6),
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        review.userName,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: Color(0xFF1E0A45),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      "${review.timestamp.day}.${review.timestamp.month}.${review.timestamp.year}",
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        color: Color(0xFF9CA3AF),
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Star Ratings + Numeric Badge + Sub-ratings (Taste, Speed, Service)
          Row(
            children: [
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
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: badgeBorder, width: 0.6),
                ),
                child: Text(
                  review.rating.toStringAsFixed(1),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    color: badgeText,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (review.tasteRating > 0 || review.speedRating > 0 || review.serviceRating > 0) ...[
                const SizedBox(width: 4),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: [
                        if (review.tasteRating > 0)
                          _buildMiniCategoryBadge("🍽️", review.tasteRating),
                        if (review.speedRating > 0) ...[
                          const SizedBox(width: 3),
                          _buildMiniCategoryBadge("⚡", review.speedRating),
                        ],
                        if (review.serviceRating > 0) ...[
                          const SizedBox(width: 3),
                          _buildMiniCategoryBadge("🤝", review.serviceRating),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),

          // Comment text (if provided)
          if (review.comment.trim().isNotEmpty)
            Text(
              review.comment.trim(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Inter',
                color: Color(0xFF374151),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),

          // Selected feedback tags ("eklediğim şeyler")
          if (review.tags.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: review.tags.map((tag) {
                  return Container(
                    margin: const EdgeInsets.only(right: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: isPositive ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: isPositive ? const Color(0xFFA7F3D0) : const Color(0xFFFECACA),
                        width: 0.6,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isPositive ? Icons.check_rounded : Icons.info_outline_rounded,
                          size: 8.5,
                          color: isPositive ? const Color(0xFF059669) : const Color(0xFFDC2626),
                        ),
                        const SizedBox(width: 2.5),
                        Text(
                          tag,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 8.5,
                            fontWeight: FontWeight.w700,
                            color: isPositive ? const Color(0xFF065F46) : const Color(0xFF991B1B),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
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
                            child: Image.network(
                              imageUrl,
                              width: 13,
                              height: 13,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => const SizedBox(),
                            ),
                          ),
                          const SizedBox(width: 3),
                        ],
                        Text(
                          "$qty x $name",
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF4B5563),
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

  Widget _buildMiniCategoryBadge(String icon, double rating) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        "$icon ${rating.toStringAsFixed(0)}★",
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 9,
          fontWeight: FontWeight.w600,
          color: Color(0xFF4B5563),
        ),
      ),
    );
  }
}

