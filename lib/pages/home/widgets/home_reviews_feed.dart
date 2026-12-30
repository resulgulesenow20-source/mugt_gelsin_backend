import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/models/review_model.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/pages/restaurant/restaurant_detail_page.dart';

class HomeReviewsFeed extends StatelessWidget {
  final List<Restaurant> allRestaurants;
  final int shuffleSeed;

  const HomeReviewsFeed({
    super.key,
    required this.allRestaurants,
    this.shuffleSeed = 0,
  });

  Restaurant? _findRestaurant(String? id) {
    if (id == null || id.isEmpty) return null;
    final cleanId = id.trim().toLowerCase();
    try {
      return allRestaurants.firstWhere(
        (r) {
          final resId = r.id.trim().toLowerCase();
          final docId = (r.docId ?? '').trim().toLowerCase();
          if (resId == cleanId || docId == cleanId) return true;
          if (cleanId.replaceFirst('mugut_', '') == resId ||
              cleanId.replaceFirst('shop_', '') == resId) {
            return true;
          }
          if (resId.replaceFirst('mugut_', '') == cleanId ||
              resId.replaceFirst('shop_', '') == cleanId) {
            return true;
          }
          return false;
        },
      );
    } catch (_) {
      return null;
    }
  }

  String _toTitleCase(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return trimmed;
    return trimmed.split(RegExp(r'\s+')).map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  String _capitalizeFirst(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return trimmed;
    return trimmed[0].toUpperCase() + trimmed.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    if (allRestaurants.isEmpty) {
      return const SizedBox.shrink();
    }

    final langProvider = Provider.of<LanguageProvider>(context);

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('Yorumlar')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }

        final docs = snapshot.data!.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return Review.fromMap(data, doc.id);
        }).toList();

        // 🏙️ ŞEHİR FİLTRESİ: SADECE seçili şehirde/bölgede aktif olan restoranlara ait yorumları al!
        final cityReviews = docs.where((r) {
          if (r.restaurantId == null || r.restaurantId!.isEmpty) return false;
          return _findRestaurant(r.restaurantId) != null;
        }).toList();

        // En son eklenenleri en başa al (timestamp descending)
        cityReviews.sort((a, b) => b.timestamp.compareTo(a.timestamp));

        // Son 30 yorum havuzundan oturum tohumuna göre karıştır ve dükkanlara göre dağıt
        final withComment = cityReviews.where((r) => r.comment.trim().isNotEmpty).toList();
        final pool = (withComment.isNotEmpty ? withComment : cityReviews).take(30).toList();
        if (shuffleSeed != 0 && pool.length > 1) {
          pool.shuffle(Random((shuffleSeed + 606) & 0x3FFFFFFF));
        }
        final reviews = pool.take(15).toList();

        if (reviews.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDE8FA),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.forum_rounded,
                      color: Color(0xFF4B1BBF),
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      langProvider.translate('customer_reviews'),
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.w600,
                        fontSize: 16.5,
                        height: 1.35,
                        color: const Color(0xFF130A2A),
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 118,
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: reviews.length,
                itemBuilder: (context, index) {
                  final review = reviews[index];
                  final matchedRes = _findRestaurant(review.restaurantId);
                  final rawShopName = matchedRes?.name ?? review.restaurantName ?? '';
                  final formattedShopName = _toTitleCase(rawShopName);
                  final formattedUserName = _toTitleCase(review.userName.isNotEmpty ? review.userName : 'Müşteri');
                  final initialLetter = formattedUserName.isNotEmpty
                      ? formattedUserName[0].toUpperCase()
                      : 'M';
                  final formattedComment = _capitalizeFirst(review.comment);
                  final cardWidth = (MediaQuery.of(context).size.width * 0.62).clamp(215.0, 245.0);

                  return GestureDetector(
                    onTap: () {
                      if (matchedRes != null) {
                        Navigator.of(context, rootNavigator: true).push(
                          MaterialPageRoute(
                            builder: (context) => RestaurantDetailPage(restaurant: matchedRes),
                          ),
                        );
                      }
                    },
                    child: Container(
                      width: cardWidth,
                      margin: EdgeInsets.only(right: index == reviews.length - 1 ? 0 : 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFFF1F5F9),
                          width: 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                        child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                // 1. Üst Satır: Avatar, İsim, Yıldızlar, Tarih
                                Row(
                                  children: [
                                    Container(
                                      width: 22,
                                      height: 22,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF5D24C6).withValues(alpha: 0.12),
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
                                        formattedUserName,
                                        style: const TextStyle(
                                          fontFamily: 'Nunito',
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12,
                                          color: Color(0xFF1E0A45),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: List.generate(
                                        5,
                                        (starIndex) {
                                          final isFilled = starIndex < review.rating.round();
                                          return Icon(
                                            isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
                                            color: isFilled ? const Color(0xFFFFB800) : Colors.grey.shade300,
                                            size: 12.5,
                                          );
                                        },
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      "${review.timestamp.day.toString().padLeft(2, '0')}.${review.timestamp.month.toString().padLeft(2, '0')}.${review.timestamp.year}",
                                      style: const TextStyle(
                                        fontFamily: 'Nunito',
                                        color: Color(0xFF9CA3AF),
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),

                                // 2. Müşteri Yorumu (Kalın ve profesyonel tipografi)
                                if (formattedComment.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 2.0),
                                    child: Text(
                                      formattedComment,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.nunito(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF1F2937),
                                        height: 1.3,
                                      ),
                                    ),
                                  ),

                                // 3. Alt Restoran Çizgisi (Profesyonel Footer Entegrasyonu)
                                if (formattedShopName.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.only(top: 5),
                                    decoration: BoxDecoration(
                                      border: Border(
                                        top: BorderSide(
                                          color: Colors.black.withValues(alpha: 0.05),
                                          width: 0.8,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        // Kafe İkonu (Siyah kare ve çökme sorununu kökten çözen profesyonel rozet)
                                        Container(
                                          width: 20,
                                          height: 20,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF5D24C6).withValues(alpha: 0.10),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: const Center(
                                            child: Icon(
                                              Icons.storefront_rounded,
                                              size: 12.5,
                                              color: Color(0xFF5D24C6),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            formattedShopName,
                                            style: const TextStyle(
                                              fontFamily: 'Nunito',
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF374151),
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (matchedRes != null)
                                          const Icon(
                                            Icons.chevron_right_rounded,
                                            size: 14,
                                            color: Color(0xFF9CA3AF),
                                          ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
              ),
            ),
          ],
        );
      },
    );
  }
}
