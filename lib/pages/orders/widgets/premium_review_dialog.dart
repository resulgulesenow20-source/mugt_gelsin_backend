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
  double _tasteRating = 5;
  double _speedRating = 5;
  double _serviceRating = 5;
  
  final TextEditingController _commentController = TextEditingController();
  final List<String> _selectedTags = [];
  bool _isLoading = false;

  List<String> _positiveTags(String lang) {
    if (lang == 'RU') {
      return ["Быстро привезли ⚡", "Очень вкусно 😋", "Горячее и свежее 🔥", "Хорошая упаковка 📦", "Щедрая порция 👍"];
    } else if (lang == 'TR') {
      return ["Hızlı geldi ⚡", "Çok lezzetli 😋", "Sıcak ve taze 🔥", "İyi paketlenmiş 📦", "Porsiyon bol 👍"];
    } else {
      return ["Çalt geldi ⚡", "Tagamly 😋", "Yssy we ter 🔥", "Gowy gaplanan 📦", "Boluwly 👍"];
    }
  }

  List<String> _negativeTags(String lang) {
    if (lang == 'RU') {
      return ["Долго везли ⏳", "Еда остыла ❄️", "Неполный заказ ⚠️", "Плохая упаковка 📦", "Невкусно 👎"];
    } else if (lang == 'TR') {
      return ["Geç geldi ⏳", "Yemek soğuktu ❄️", "Eksik ürün ⚠️", "Kötü paketleme 📦", "Lezzetsiz 👎"];
    } else {
      return ["Gijä galdy ⏳", "Nahara sowuk ❄️", "Kem önüm ⚠️", "Erbet gaplanan 📦", "Tagamsyz 👎"];
    }
  }

  double get _averageRating => (_tasteRating + _speedRating + _serviceRating) / 3;

  String _getEmoji() {
    if (_averageRating >= 4.5) return "😍";
    if (_averageRating >= 3.5) return "😊";
    if (_averageRating >= 2.5) return "😐";
    if (_averageRating >= 1.5) return "🙁";
    return "😡";
  }

  void _toggleTag(String tag) {
    setState(() {
      if (_selectedTags.contains(tag)) {
        _selectedTags.remove(tag);
      } else {
        _selectedTags.add(tag);
      }
    });
  }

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
      rating: _averageRating,
      tasteRating: _tasteRating,
      speedRating: _speedRating,
      serviceRating: _serviceRating,
      comment: _commentController.text.trim(),
      tags: _selectedTags,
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

  Widget _buildCompactRatingRow({
    required IconData icon,
    required Color iconColor,
    required String title,
    required double rating,
    required Function(double) onRatingChanged,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 16, color: iconColor),
            ),
            const SizedBox(width: 10),
            Text(
              title,
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
                color: const Color(0xFF1E0A45),
              ),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(5, (index) {
            final isFilled = index < rating;
            return GestureDetector(
              onTap: () => onRatingChanged(index + 1.0),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Icon(
                  isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: isFilled ? const Color(0xFFFFB800) : Colors.grey.shade300,
                  size: 28,
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = context.watch<LanguageProvider>();
    final isRu = langProvider.selectedLang == 'RU';
    final isTm = langProvider.selectedLang == 'TM';

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
          maxWidth: 420,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Header Row: Restaurant brand info & Close button
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF5D3EBC).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.storefront_rounded, color: Color(0xFF5D3EBC), size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.order.shopName.isNotEmpty ? widget.order.shopName : "Mugt Gelsin",
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF1E0A45),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          "${isRu ? 'Заказ #' : (isTm ? 'Sargyt #' : 'Sipariş #')}${widget.order.id.length >= 5 ? widget.order.id.substring(0, 5).toUpperCase() : widget.order.id.toUpperCase()}",
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.close_rounded, size: 20, color: Colors.grey.shade600),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Animated Emoji & Title
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Text(
                  _getEmoji(),
                  key: ValueKey(_getEmoji()),
                  style: const TextStyle(fontSize: 48),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                langProvider.translate('how_was_it'),
                style: GoogleFonts.inter(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFF1E0A45),
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 12),

              // Main Overall Rating Stars (Interactive 1-5 stars)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  final starVal = index + 1.0;
                  final isFilled = starVal <= _averageRating.round();
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _tasteRating = starVal;
                        _speedRating = starVal;
                        _serviceRating = starVal;
                      });
                    },
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: Icon(
                        isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
                        color: isFilled ? const Color(0xFFFFB800) : Colors.grey.shade300,
                        size: 38,
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),

              // 3 Category Ratings: Taste, Speed, Service (Compact & Elegant)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Column(
                  children: [
                    _buildCompactRatingRow(
                      icon: Icons.restaurant_rounded,
                      iconColor: const Color(0xFFE11D48),
                      title: langProvider.translate('taste'),
                      rating: _tasteRating,
                      onRatingChanged: (r) => setState(() => _tasteRating = r),
                    ),
                    const Divider(height: 16, color: Color(0xFFE5E7EB)),
                    _buildCompactRatingRow(
                      icon: Icons.electric_moped_rounded,
                      iconColor: const Color(0xFF2563EB),
                      title: langProvider.translate('speed'),
                      rating: _speedRating,
                      onRatingChanged: (r) => setState(() => _speedRating = r),
                    ),
                    const Divider(height: 16, color: Color(0xFFE5E7EB)),
                    _buildCompactRatingRow(
                      icon: Icons.handshake_rounded,
                      iconColor: const Color(0xFF059669),
                      title: langProvider.translate('service'),
                      rating: _serviceRating,
                      onRatingChanged: (r) => setState(() => _serviceRating = r),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Smart Tags: Positive if >= 4.0, Constructive if < 4.0
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _averageRating >= 4.0
                      ? (isRu ? 'Что вам понравилось?' : (isTm ? 'Size näme ýarady?' : 'Neleri beğendiniz?'))
                      : (isRu ? 'Что можно улучшить?' : (isTm ? 'Nämeleri gowulandyrmaly?' : 'Neler geliştirilebilir?')),
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: const Color(0xFF4B5563),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: (_averageRating >= 4.0
                        ? _positiveTags(langProvider.selectedLang)
                        : _negativeTags(langProvider.selectedLang))
                    .map((tag) => _buildTagChip(tag, isPositive: _averageRating >= 4.0))
                    .toList(),
              ),

              const SizedBox(height: 18),

              // Dedicated Yorum Yazma Yeri (Comment Writing Card)
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE5E7EB), width: 1.2),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.edit_note_rounded, size: 19, color: Color(0xFF5D3EBC)),
                        const SizedBox(width: 6),
                        Text(
                          isRu
                              ? 'Ваш комментарий (необязательно)'
                              : (isTm ? 'Teswiriňiz (hökman däl)' : 'Yorumunuz (isteğe bağlı)'),
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1E0A45),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _commentController,
                      maxLines: 3,
                      style: GoogleFonts.inter(fontSize: 13.5, color: const Color(0xFF1F2937)),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: isRu
                            ? "Напишите подробнее о еде, вкусе или сервисе..."
                            : (isTm
                                ? "Tagamlar, hyzmat we kurýer barada pikiriňizi ýazyň..."
                                : "Yemekler, servis ve kurye hakkında düşüncelerinizi yazın..."),
                        hintStyle: GoogleFonts.inter(color: Colors.grey.shade400, fontSize: 12.5),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Full Width Primary Submit Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5D3EBC),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 2,
                    shadowColor: const Color(0xFF5D3EBC).withValues(alpha: 0.4),
                  ),
                  child: _isLoading
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.check_circle_outline_rounded, size: 18, color: Colors.white),
                            const SizedBox(width: 8),
                            Text(
                              isRu
                                  ? "ОТПРАВИТЬ ОТЗЫВ"
                                  : (isTm ? "BAHALANDYRMANY UGRAT" : "YORUMU GÖNDER"),
                              style: GoogleFonts.inter(fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 0.3),
                            ),
                          ],
                        ),
                ),
              ),

              const SizedBox(height: 10),

              // Later link
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  isRu
                      ? "Оценить позже"
                      : (isTm ? "Has soňrak bahalandyrmak" : "Daha sonra değerlendir"),
                  style: GoogleFonts.inter(
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTagChip(String tag, {required bool isPositive}) {
    final isSelected = _selectedTags.contains(tag);
    return GestureDetector(
      onTap: () => _toggleTag(tag),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? (isPositive ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2))
              : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? (isPositive ? const Color(0xFF10B981) : const Color(0xFFEF4444))
                : const Color(0xFFE5E7EB),
            width: isSelected ? 1.5 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: (isPositive ? const Color(0xFF10B981) : const Color(0xFFEF4444)).withValues(alpha: 0.15),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  )
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSelected) ...[
              Icon(
                isPositive ? Icons.check_rounded : Icons.close_rounded,
                size: 13,
                color: isPositive ? const Color(0xFF059669) : const Color(0xFFDC2626),
              ),
              const SizedBox(width: 4),
            ],
            Text(
              tag,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? (isPositive ? const Color(0xFF065F46) : const Color(0xFF991B1B))
                    : const Color(0xFF4B5563),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
