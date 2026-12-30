import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/order_tracking_provider.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/pages/orders/widgets/review_thanks_snackbar.dart';

class AddReviewPage extends StatefulWidget {
  final String orderId;
  final String restaurantId;
  final String restaurantName;

  const AddReviewPage({
    super.key,
    required this.orderId,
    required this.restaurantId,
    required this.restaurantName,
  });

  @override
  State<AddReviewPage> createState() => _AddReviewPageState();
}

class _AddReviewPageState extends State<AddReviewPage> {
  double _rating = 5.0;
  final TextEditingController _commentController = TextEditingController();
  bool _isLoading = false;
  List<Map<String, dynamic>> _orderedItems = [];

  @override
  void initState() {
    super.initState();
    _fetchOrderItems();
  }

  Future<void> _fetchOrderItems() async {
    try {
      final docSnap = await FirebaseFirestore.instance.collection('Emirler').doc(widget.orderId).get();
      if (docSnap.exists) {
        final data = docSnap.data();
        if (data != null && data['items'] is List) {
          setState(() {
            _orderedItems = List<Map<String, dynamic>>.from(
                (data['items'] as List).map((e) => Map<String, dynamic>.from(e as Map)));
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching order items for review: $e");
    }
  }

  Future<void> _submitReview() async {
    final user = FirebaseAuth.instance.currentUser;
    final lang = context.read<LanguageProvider>();
    if (user == null) return;

    setState(() => _isLoading = true);

    try {
      final reviewData = {
        'userId': user.uid,
        'userName': user.displayName ?? lang.get('unknown_customer'),
        'user_name': user.displayName ?? lang.get('unknown_customer'),
        'customerName': user.displayName ?? lang.get('unknown_customer'),
        'restaurantId': widget.restaurantId,
        'shop_id': widget.restaurantId,
        'shopId': widget.restaurantId,
        'orderId': widget.orderId,
        'rating': _rating,
        'comment': _commentController.text.trim(),
        'orderedItems': _orderedItems,
        'createdAt': FieldValue.serverTimestamp(),
        'timestamp': FieldValue.serverTimestamp(),
      };

      await OrderTrackingProvider.persistReviewWrites(
        reviewData: reviewData,
        orderId: widget.orderId,
        shopId: widget.restaurantId,
        latestRating: _rating,
      );

      if (mounted) {
        showReviewThanksSnackBar(context, lang.get('review_thanks'));
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(lang.get('error_occurred').replaceAll('{error}', e.toString()))),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(lang.get('rate'), style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const CircleAvatar(
              radius: 40,
              backgroundColor: Color(0xFFF5F5F7),
              child: Icon(Icons.restaurant, size: 40, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 16),
            Text(
              widget.restaurantName,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              lang.get('how_was_order'),
              style: TextStyle(color: Colors.grey[600], fontSize: 16),
            ),
            const SizedBox(height: 32),
            
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                return IconButton(
                  onPressed: () => setState(() => _rating = index + 1.0),
                  icon: Icon(
                    index < _rating ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                    size: 40,
                  ),
                );
              }),
            ),
            const SizedBox(height: 12),
            Text(
              "$_rating / 5.0",
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.amber),
            ),
            
            const SizedBox(height: 32),
            
            TextField(
              controller: _commentController,
              maxLines: 5,
              decoration: InputDecoration(
                hintText: lang.get('write_review'),
                filled: true,
                fillColor: const Color(0xFFF5F5F7),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.all(16),
              ),
            ),
            
            const SizedBox(height: 40),
            
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _submitReview,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  elevation: 0,
                ),
                child: _isLoading 
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Text(lang.get('send'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }
}

