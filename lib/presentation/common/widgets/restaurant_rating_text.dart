import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RestaurantRatingText extends StatefulWidget {
  final String restaurantId;
  final String? docId;
  final String rating;
  final TextStyle? style;

  const RestaurantRatingText({
    super.key,
    required this.restaurantId,
    this.docId,
    required this.rating,
    this.style,
  });

  @override
  State<RestaurantRatingText> createState() => _RestaurantRatingTextState();
}

class _RestaurantRatingTextState extends State<RestaurantRatingText> {
  int? _reviewCount;
  double? _averageRating;

  @override
  void initState() {
    super.initState();
    _fetchReviewData();
  }

  @override
  void didUpdateWidget(covariant RestaurantRatingText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.restaurantId != widget.restaurantId ||
        oldWidget.docId != widget.docId ||
        oldWidget.rating != widget.rating) {
      _fetchReviewData();
    }
  }

  Future<void> _fetchReviewData() async {
    try {
      final List<String> validIds = [
        widget.restaurantId,
        if (widget.docId != null && widget.docId!.isNotEmpty) widget.docId!,
      ].where((id) => id.trim().isNotEmpty).toSet().toList();

      if (validIds.isEmpty) return;

      final snapshot = await FirebaseFirestore.instance
          .collection('Yorumlar')
          .where(
            Filter.or(
              Filter('shopId', whereIn: validIds),
              Filter('shop_id', whereIn: validIds),
              Filter('restaurantId', whereIn: validIds),
            ),
          )
          .get();

      if (mounted) {
        if (snapshot.docs.isNotEmpty) {
          double totalRating = 0.0;
          int count = 0;
          for (var doc in snapshot.docs) {
            final data = doc.data();
            final r = data['rating'];
            if (r != null) {
              final val = (r as num).toDouble();
              if (val > 0) {
                totalRating += val;
                count++;
              }
            }
          }

          setState(() {
            _reviewCount = snapshot.docs.length;
            _averageRating = count > 0 ? (totalRating / count) : 0.0;
          });
        } else {
          setState(() {
            _reviewCount = 0;
            _averageRating = double.tryParse(widget.rating) ?? 0.0;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _reviewCount = 0;
          _averageRating = double.tryParse(widget.rating) ?? 0.0;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    String reviewText = _reviewCount != null ? "($_reviewCount)" : "(...)";
    final double ratingVal = _averageRating ?? (double.tryParse(widget.rating) ?? 0.0);
    final String displayRatingStr = ratingVal > 0 
        ? ratingVal.toStringAsFixed(1)
        : "0";

    final defaultStyle = GoogleFonts.nunito(
      fontSize: 12,
      fontWeight: FontWeight.bold,
      color: Colors.orange, // Orange star/text matching design
    );

    return Text(
      "$displayRatingStr $reviewText",
      style: widget.style ?? defaultStyle,
    );
  }
}
