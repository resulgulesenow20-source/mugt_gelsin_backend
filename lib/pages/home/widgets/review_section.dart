import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart' as app_auth;
import 'package:mugut_gelsin/models/review_model.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:cached_network_image/cached_network_image.dart';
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
  final TextEditingController _commentController = TextEditingController();
  double _userRating = 5.0;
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
    _commentController.dispose();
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

  void _showCommentSheet() {
    final authProvider = Provider.of<app_auth.AuthProvider>(context, listen: false);
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);
    final isRu = langProvider.selectedLang == 'RU';

    if (!authProvider.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isRu ? "Войдите в аккаунт, чтобы оставить отзыв." : "Syn ýazmak üçin ulama giriň.")),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        bool isSubmitting = false;
        return StatefulBuilder(
          builder: (context, setModalState) => Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
              left: 20,
              right: 20,
              top: 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isRu ? "Ваша оценка и отзыв" : "Bahalandyrmak we syn ýazmak",
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                // Yıldızlı Puanlama
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    return IconButton(
                      icon: Icon(
                        index < _userRating ? Icons.star : Icons.star_border,
                        color: Colors.amber,
                        size: 32,
                      ),
                      onPressed: () {
                        setModalState(() {
                          _userRating = index + 1.0;
                        });
                      },
                    );
                  }),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _commentController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: isRu ? "Напишите ваши впечатления..." : "Pikirleriňizi ýazyň...",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: isSubmitting ? null : () async {
                      if (_commentController.text.isNotEmpty) {
                        setModalState(() {
                          isSubmitting = true;
                        });

                        try {
                          final fallbackName = isRu ? "Неизвестный пользователь" : "Nätanyş ulanyjy";
                          final customerName = authProvider.userData?['name'] ?? fallbackName;
                          final rating = _userRating.toInt();
                          final comment = _commentController.text.trim();

                          final reviewData = {
                            'userId': authProvider.user?.uid ?? '',
                            'userName': customerName,
                            'user_name': customerName,
                            'customerName': customerName,
                            'restaurantId': widget.restaurantId,
                            'shop_id': widget.restaurantId,
                            'rating': rating,
                            'comment': comment,
                            'createdAt': FieldValue.serverTimestamp(),
                            'timestamp': FieldValue.serverTimestamp(),
                          };

                          // Write directly to both collections
                          await FirebaseFirestore.instance.collection('Yorumlar').add(reviewData);
                          await FirebaseFirestore.instance.collection('Reviews').add(reviewData);

                          _commentController.clear();
                          _userRating = 5.0;
                          if (context.mounted) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(isRu ? "Ваш отзыв успешно отправлен." : "Synyňyz üstünlikli ugradyldy.")),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(isRu ? "Не удалось отправить отзыв: $e" : "Syn ugradyp bolmady: $e")),
                            );
                          }
                        } finally {
                          setModalState(() {
                            isSubmitting = false;
                          });
                        }
                      }
                    },
                    child: isSubmitting 
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(isRu ? "Отправить отзыв" : "Syny ugrat", style: const TextStyle(color: AppColors.textPrimary)),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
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

    // Make sure we clamp page tracker index within bounds if lists shrink
    if (_currentPage >= list.length) {
      _currentPage = 0;
    }

    return Column(
      children: [
        SizedBox(
          height: 175,
          child: ListView.builder(
            controller: _scrollController,
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: list.length,
            itemBuilder: (context, index) {
              final reviewData = list[index];
              final review = Review.fromMap(reviewData);
              final isSelected = _currentPage == index;

              return AnimatedScale(
                scale: isSelected ? 1.0 : 0.96,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                child: Container(
                  width: MediaQuery.of(context).size.width * 0.82,
                  margin: const EdgeInsets.only(right: 12),
                  child: _buildReviewCard(context, review),
                ),
              );
            },
          ),
        ),
        if (list.length > 1) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(list.length, (index) {
              final isSelected = _currentPage == index;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                height: 6,
                width: isSelected ? 18 : 6,
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF5D24C6) : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(3),
                ),
              );
            }),
          ),
        ],
      ],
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
              isRu ? "Ошибка при загрузке отзывов: ${snapshot.error}" : "Synlar ýüklenende säwlik ýüze çykdy: ${snapshot.error}",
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
        isRu ? "Отзывов пока нет. Будьте первым!" : "Heniz syn ýazylmady. Ilkinji syny siz ýazyň!",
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
                  ? (isRu ? "Отзывы клиентов ($reviewCount)" : "Müşderi synlary ($reviewCount)")
                  : (isRu ? "Отзывы клиентов" : "Müşderi synlary"),
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: Color(0xFF111827),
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
                      isRu ? "Все отзывы" : "Ählisini gör",
                      style: const TextStyle(
                        color: Color(0xFF4F46E5),
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFF4F46E5)),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        content,
      ],
    );
  }

  Widget _buildReviewCard(BuildContext context, Review review) {
    final initialLetter = review.userName.isNotEmpty ? review.userName[0].toUpperCase() : 'M';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF3F4F6), width: 1.2),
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
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Top Row: User Avatar, Name & Date
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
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
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.userName,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: Color(0xFF1E0A45),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      "${review.timestamp.day}.${review.timestamp.month}.${review.timestamp.year}",
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        color: Color(0xFF9CA3AF),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Star Ratings + Numeric Badge
          Row(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                  5,
                  (index) => const Icon(
                    Icons.star_rounded,
                    color: Color(0xFFF59E0B),
                    size: 17,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE9FE),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  review.rating.toStringAsFixed(1),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    color: Color(0xFF5D24C6),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),

          // Comment text
          Text(
            review.comment,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Inter',
              color: Color(0xFF374151),
              fontSize: 12,
              fontWeight: FontWeight.w500,
              height: 1.3,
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
                    margin: const EdgeInsets.only(right: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFF3F4F6)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (imageUrl.isNotEmpty) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.network(
                              imageUrl,
                              width: 22,
                              height: 22,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const SizedBox(),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Text(
                          "$qty x $name",
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF4B5563),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            )
          else
            const SizedBox(height: 4),
        ],
      ),
    );
  }
}

