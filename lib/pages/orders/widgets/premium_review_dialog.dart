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

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _submit() async {
    setState(() => _isLoading = true);

    final langProvider = context.read<LanguageProvider>();
    final isRu = langProvider.selectedLang == 'RU';

    final authProvider = context.read<app_auth.AuthProvider>();
    final userId = authProvider.user?.uid ?? "unknown";
    final userName = authProvider.userData?['name'] ?? (isRu ? "Пользователь" : "Ulanyjy");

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
          content: Text(
            isRu ? "Отлично! Спасибо за ваш отзыв! 🎉" : "Ajaýyp! Bahalandyrmaňyz üçin sag boluň! 🎉",
            style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          backgroundColor: const Color(0xFF10B981),
        ),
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
    final isTm = langProvider.selectedLang == 'TM';

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      elevation: 0,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 390),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(36),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF5D3EBC).withValues(alpha: 0.18),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(36),
              child: Stack(
                children: [
                  // Decorative Waves Background
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _ReviewDialogWavePainter(),
                    ),
                  ),

                  // Main Content
                  SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Header Row: Gelsin Logo & Close (X) Button
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Gelsin Brand Logo
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [Color(0xFF4F28D9), Color(0xFF6D28D9)],
                                ),
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF4F28D9).withValues(alpha: 0.28),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'g',
                                style: GoogleFonts.nunito(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  color: const Color(0xFFFFD500),
                                  height: 1.0,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),

                            // Brand Text
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Gelsin',
                                  style: GoogleFonts.nunito(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                    color: const Color(0xFF2E1065),
                                    height: 1.1,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                Text(
                                  isRu ? "Для тебя" : (isTm ? "Seniň üçin" : "Senin için"),
                                  style: GoogleFonts.nunito(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF7C3AED),
                                    height: 1.1,
                                  ),
                                ),
                              ],
                            ),

                            const Spacer(),

                            // Circular Close Button
                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () => Navigator.of(context).pop(),
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFF1F5F9),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.close_rounded,
                                    size: 19,
                                    color: Color(0xFF475569),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 10),

                        // Center 3D Floating Speech Bubble with Heart & Sparkles
                        Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          height: 126,
                          child: Center(
                            child: Image.asset(
                              'assets/images/review_heart_bubble_3d.png',
                              height: 126,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),

                        const SizedBox(height: 8),

                        // Title: "Siz nähili gördüňiz?" / "Как все прошло?"
                        Text(
                          isRu
                              ? "Как все прошло?"
                              : (isTm ? "Siz nähili gördüňiz?" : "Nasıl buldunuz?"),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.nunito(
                            fontSize: 23,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFF1E1B4B),
                            height: 1.22,
                            letterSpacing: -0.4,
                          ),
                        ),

                        const SizedBox(height: 6),

                        // Subtitle: "Siziň pikirleriňiz biz üçin örän gymmatlydyr 💜"
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            isRu
                                ? "Ваше мнение очень важно для нас 💜"
                                : (isTm
                                    ? "Siziň pikirleriňiz biz üçin örän gymmatlydyr 💜"
                                    : "Görüşleriniz bizim için çok değerlidir 💜"),
                            textAlign: TextAlign.center,
                            style: GoogleFonts.nunito(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF64748B),
                              height: 1.3,
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // 5 Big Golden Rounded Stars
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
                                  scale: isFilled ? 1.12 : 0.94,
                                  duration: const Duration(milliseconds: 150),
                                  child: Icon(
                                    Icons.star_rounded,
                                    color: isFilled ? const Color(0xFFFFB800) : const Color(0xFFE2E8F0),
                                    size: 40,
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),

                        const SizedBox(height: 18),

                        // Comment Input Box with character count
                        Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: const Color(0xFFE2E8F0),
                              width: 1.2,
                            ),
                          ),
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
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
                                      color: Color(0xFF94A3B8),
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
                                        color: const Color(0xFF0F172A),
                                        fontWeight: FontWeight.w600,
                                      ),
                                      onChanged: (_) => setState(() {}),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        contentPadding: EdgeInsets.zero,
                                        hintText: isRu
                                            ? 'Напишите ваш отзыв...'
                                            : (isTm
                                                ? 'Öz pikiriňizi ýazyp bilersiňiz...'
                                                : 'Görüşlerinizi yazabilirsiniz...'),
                                        hintStyle: GoogleFonts.nunito(
                                          fontSize: 13.5,
                                          color: const Color(0xFF94A3B8),
                                          fontWeight: FontWeight.w500,
                                        ),
                                        border: InputBorder.none,
                                        counterText: "",
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Align(
                                alignment: Alignment.bottomRight,
                                child: Text(
                                  "${_commentController.text.length}/500",
                                  style: GoogleFonts.nunito(
                                    fontSize: 11.5,
                                    color: const Color(0xFF94A3B8),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),

                        // Full Width Purple Pill Submit Button with Arrow
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF5D3EBC), Color(0xFF4F28D9)],
                              ),
                              borderRadius: BorderRadius.circular(28),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF5D3EBC).withValues(alpha: 0.35),
                                  blurRadius: 16,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _submit,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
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
                                              ? "Отправить отзыв"
                                              : (isTm ? "Ýatda goýmaga iberiň" : "Kaydet ve gönder"),
                                          style: GoogleFonts.nunito(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15.5,
                                            color: Colors.white,
                                            letterSpacing: 0.1,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        const Icon(Icons.arrow_forward_rounded, size: 20, color: Colors.white),
                                      ],
                                    ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 4),
                      ],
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
}

/// Custom painter for the top and bottom decorative fluid waves
class _ReviewDialogWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // 1. Top Soft Purple Decorative Wave
    final topPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF8B5CF6),
          Color(0xFFA78BFA),
          Color(0xFFC4B5FD),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, 100))
      ..style = PaintingStyle.fill;

    final topPath = Path();
    topPath.moveTo(0, 0);
    topPath.lineTo(size.width, 0);
    topPath.lineTo(size.width, 42);
    topPath.quadraticBezierTo(size.width * 0.72, 74, size.width * 0.44, 50);
    topPath.quadraticBezierTo(size.width * 0.16, 26, 0, 68);
    topPath.close();

    canvas.saveLayer(Rect.fromLTWH(0, 0, size.width, 100), Paint()..color = Colors.white.withValues(alpha: 0.85));
    canvas.drawPath(topPath, topPaint);
    canvas.restore();

    // 2. Bottom Yellow Accent Curve (Underneath purple wave)
    final yellowPaint = Paint()
      ..color = const Color(0xFFFFD500)
      ..style = PaintingStyle.fill;

    final yellowPath = Path();
    yellowPath.moveTo(size.width * 0.42, size.height);
    yellowPath.quadraticBezierTo(size.width * 0.72, size.height - 28, size.width, size.height - 6);
    yellowPath.lineTo(size.width, size.height);
    yellowPath.close();
    canvas.drawPath(yellowPath, yellowPaint);

    // 3. Bottom Royal Purple Wave
    final bottomPurplePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [
          Color(0xFF5D3EBC),
          Color(0xFF7C3AED),
        ],
      ).createShader(Rect.fromLTWH(0, size.height - 35, size.width, 35))
      ..style = PaintingStyle.fill;

    final purplePath = Path();
    purplePath.moveTo(0, size.height - 20);
    purplePath.quadraticBezierTo(size.width * 0.38, size.height - 36, size.width * 0.86, size.height - 4);
    purplePath.lineTo(size.width, size.height - 14);
    purplePath.lineTo(size.width, size.height);
    purplePath.lineTo(0, size.height);
    purplePath.close();
    canvas.drawPath(purplePath, bottomPurplePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

