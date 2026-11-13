import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/models/order_model.dart';
import 'package:mugut_gelsin/providers/order_tracking_provider.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart' as app_auth;
import 'package:mugut_gelsin/providers/language_provider.dart';

class PremiumReviewDialog extends StatefulWidget {
  final OrderModel order;

  const PremiumReviewDialog({super.key, required this.order});

  @override
  State<PremiumReviewDialog> createState() => _PremiumReviewDialogState();
}

class _PremiumReviewDialogState extends State<PremiumReviewDialog> {
  double _rating = 5.0;
  final TextEditingController _commentController = TextEditingController();
  bool _isLoading = false;

  void _submit() async {
    setState(() => _isLoading = true);

    final langProvider = context.read<LanguageProvider>();
    final isRu = langProvider.selectedLang == 'RU';

    final authProvider = context.read<app_auth.AuthProvider>();
    final userId = authProvider.user?.uid ?? "unknown";
    final userName = authProvider.userData?['name'] ?? (isRu ? "Неизвестный пользователь" : "Nätanyş ulanyjy");

    final provider = context.read<OrderTrackingProvider>();
    bool success = await provider.submitReview(
      order: widget.order,
      userId: userId,
      userName: userName,
      rating: _rating,
      tasteRating: _rating,
      speedRating: _rating,
      serviceRating: _rating,
      comment: _commentController.text.trim(),
      tags: const [],
    );

    setState(() => _isLoading = false);

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isRu ? "Отлично! Спасибо за ваш отзыв! 🎉" : "Ajaýyp! Bahalandyrmaňyz üçin sag boluň! 🎉"),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF10B981),
        ),
      );
      Navigator.pop(context);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isRu ? "Произошла ошибка, попробуйте снова." : "Säwlik ýüze çykdy, gaýtadan synanyşyň."),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildCelebrationRays({required bool isLeft}) {
    return Transform.flip(
      flipX: isLeft,
      child: SizedBox(
        width: 24,
        height: 48,
        child: Stack(
          children: [
            Positioned(
              top: 2,
              right: 0,
              child: Transform.rotate(
                angle: 0.35,
                child: Container(
                  width: 14,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: const Color(0xFF7C3AED),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 18,
              right: 3,
              child: Transform.rotate(
                angle: 0.1,
                child: Container(
                  width: 16,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFB800),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 34,
              right: 1,
              child: Transform.rotate(
                angle: -0.25,
                child: Container(
                  width: 13,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: const Color(0xFF9333EA),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = context.watch<LanguageProvider>();
    final isRu = langProvider.selectedLang == 'RU';
    final isTm = langProvider.selectedLang == 'TM';

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Close (X) button at top right
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: const BoxDecoration(
                        color: Color(0xFFF3F4F6),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close_rounded, size: 20, color: Color(0xFF4B5563)),
                    ),
                  ),
                ],
              ),

              // 3D Visual with Celebration Rays
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _buildCelebrationRays(isLeft: true),
                  const SizedBox(width: 8),
                  Container(
                    width: 86,
                    height: 86,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF5D3EBC).withValues(alpha: 0.20),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/review_feedback_emoji.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildCelebrationRays(isLeft: false),
                ],
              ),

              const SizedBox(height: 16),

              // Title: "Size nähili hyzmat berdik?"
              Text(
                isRu
                    ? "Как мы вас\nобслужили?"
                    : (isTm ? "Size nähili\nhyzmat berdik?" : "Size nasıl\nhizmet verdik?"),
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFF1E0A45),
                  height: 1.25,
                  letterSpacing: -0.5,
                ),
              ),

              const SizedBox(height: 18),

              // 5 Big Golden Interactive Stars
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  final starVal = index + 1.0;
                  final isFilled = starVal <= _rating;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _rating = starVal;
                      });
                    },
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.5),
                      child: AnimatedScale(
                        scale: isFilled ? 1.08 : 0.95,
                        duration: const Duration(milliseconds: 150),
                        child: Icon(
                          isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
                          color: isFilled ? const Color(0xFFFFB800) : const Color(0xFFD1D5DB),
                          size: 40,
                        ),
                      ),
                    ),
                  );
                }),
              ),

              const SizedBox(height: 20),

              // Comment Input Box with character count
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFEDE9FE), width: 1.2),
                ),
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 19,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _commentController,
                            maxLines: 3,
                            maxLength: 500,
                            style: GoogleFonts.nunito(
                              fontSize: 14,
                              color: const Color(0xFF1F2937),
                              fontWeight: FontWeight.w500,
                            ),
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                              hintText: isRu
                                  ? 'Напишите ваш отзыв...'
                                  : (isTm ? 'Teswiriňizi ýazyň...' : 'Yorumunuzu yazın...'),
                              hintStyle: GoogleFonts.nunito(
                                fontSize: 13.5,
                                color: const Color(0xFF9CA3AF),
                                fontWeight: FontWeight.w400,
                              ),
                              border: InputBorder.none,
                              counterText: "",
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.bottomRight,
                      child: Text(
                        "${_commentController.text.length}/500",
                        style: const TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 11,
                          color: Color(0xFF9CA3AF),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Full Width Purple Pill Submit Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5D3EBC),
                    elevation: 0,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              isRu
                                  ? "Отправить"
                                  : (isTm ? "Ugrat" : "Gönder"),
                              style: GoogleFonts.nunito(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                color: Colors.white,
                                letterSpacing: 0.2,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.send_rounded, size: 17, color: Colors.white),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
