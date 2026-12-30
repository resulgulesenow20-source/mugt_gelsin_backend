import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';

/// Displays a clear white modal explaining why the minimum order threshold is
/// not yet met and how much more needs to be added to complete the order.
Future<void> showMinOrderInfoDialog({
  required BuildContext context,
  required double minOrderAmount,
  required double subtotal,
  required double remainingAmount,
  required double totalSaved,
  required LanguageProvider lang,
  double? originalSubtotal,
  VoidCallback? onAddItems,
}) {
  final isRu = lang.selectedLang == 'RU';
  final isTr = lang.selectedLang == 'TR';

  final String minStr = minOrderAmount % 1 == 0
      ? minOrderAmount.toStringAsFixed(0)
      : minOrderAmount.toStringAsFixed(2);
  final String curStr = subtotal.toStringAsFixed(2);
  final String remStr = remainingAmount.clamp(0.0, double.infinity).toStringAsFixed(2);
  final String origStr = (originalSubtotal ?? (subtotal + totalSaved)).toStringAsFixed(2);
  final String savedStr = totalSaved.toStringAsFixed(2);

  final String titleText = totalSaved > 0
      ? (isRu
          ? "После скидки сумма ниже минимума"
          : (isTr ? "İndirim sonrası tutar minimumun altında" : "Tölenmeli jemi minimumdan az"))
      : (isRu
          ? "Минимальная сумма заказа: $minStr TMT"
          : (isTr ? "Minimum sipariş tutarı: $minStr TMT" : "Iň az sargyt tutary: $minStr TMT"));

  final String descText = isRu
      ? (totalSaved > 0
          ? "Для заказа в этом ресторане итоговая сумма к оплате должна быть не менее $minStr TMT.\n\nПосле вычета скидки (-$savedStr TMT) от суммы корзины ($origStr TMT) к оплате осталось $curStr TMT.\n\nЧтобы оформить заказ, добавьте товары ещё на $remStr TMT."
          : "Для доставки из этого ресторана минимальная сумма заказа составляет $minStr TMT.\n\nСейчас в вашей корзине товаров на $curStr TMT.\n\nДобавьте в корзину товары ещё минимум на $remStr TMT, чтобы продолжить оформление.")
      : (isTr
          ? (totalSaved > 0
              ? "Bu restorandan sipariş verebilmek için ödenecek tutar en az $minStr TMT olmalıdır.\n\nSepet tutarınızdan ($origStr TMT) -$savedStr TMT indirim (kupon/bakiye) düşüldükten sonra kalan $curStr TMT minimum sınırın altında kaldı.\n\nSiparişi tamamlamak için $remStr TMT'lik ürün daha ekleyin."
              : "Bu restorandan sipariş verebilmek için minimum sepet tutarı $minStr TMT olmalıdır.\n\nSepetinizdeki mevcut tutar ($curStr TMT) minimum sınırın altında.\n\nDevam etmek için sepetinize en az $remStr TMT'lik ürün daha ekleyin.")
          : (totalSaved > 0
              ? "Bu restoranda sargyt etmek üçin tölenmeli jemi azyndan $minStr TMT bolmaly.\n\nSargyt bahasyndan ($origStr TMT) -$savedStr TMT arzanladyş (kupon/balans) aýrylandan soň galan töleg ($curStr TMT) minimum çäkden aşak düşdi.\n\nSargydy tassyklamak üçin sebediňize ýene $remStr TMT-lik haryt goşuň!"
              : "Bu restoranyň eltip berme hyzmaty üçin iň az sargyt tutary $minStr TMT bolmaly.\n\nHäzirki wagtda sebediňizdäki sargyt bahasy $curStr TMT.\n\nSargyt edip bilmek üçin sebediňize ýene azyndan $remStr TMT-lik haryt goşuň!"));

  final String addLabel = isRu ? "Добавить товары" : (isTr ? "Ürün Ekle" : "Haryt goş");
  final String okLabel = isRu ? "Понятно" : (isTr ? "Anladım" : "Düşündim");

  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) {
      return Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F3FF),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFDDD6FE), width: 1.5),
                  ),
                  child: const Icon(
                    Icons.shopping_bag_outlined,
                    color: Color(0xFF531ABF),
                    size: 28,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  titleText,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.nunito(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF1E0A45),
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  descText,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.nunito(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF475569),
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8F7FC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE9E5F8)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (totalSaved > 0) ...[
                        _metricRow(
                          isRu ? "Сумма корзины" : (isTr ? "Sepet tutarı" : "Sargyt bahasy"),
                          "$origStr TMT",
                          const Color(0xFF475569),
                        ),
                        const Divider(height: 12, color: Color(0xFFE9E5F8)),
                        _metricRow(
                          isRu ? "Скидка" : (isTr ? "İndirim" : "Arzanladyş"),
                          "-$savedStr TMT",
                          const Color(0xFF059669),
                        ),
                        const Divider(height: 12, color: Color(0xFFE9E5F8)),
                      ],
                      _metricRow(
                        totalSaved > 0
                            ? (isRu ? "К оплате" : (isTr ? "Ödenecek tutar" : "Jemi tölenmeli"))
                            : (isRu ? "В корзине" : (isTr ? "Sepet tutarı" : "Sargyt bahasy")),
                        "$curStr TMT",
                        const Color(0xFF1E0A45),
                      ),
                      const Divider(height: 12, color: Color(0xFFE9E5F8)),
                      _metricRow(
                        isRu ? "Минимум ресторана" : (isTr ? "Minimum tutar" : "Iň az sargyt çägi"),
                        "$minStr TMT",
                        const Color(0xFF531ABF),
                      ),
                      const Divider(height: 12, color: Color(0xFFE9E5F8)),
                      _metricRow(
                        isRu ? "Не хватает" : (isTr ? "Eksik tutar" : "Ýetmeýän möçber"),
                        "+$remStr TMT",
                        const Color(0xFFD97706),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 46,
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF475569),
                            side: const BorderSide(color: Color(0xFFE2E8F0), width: 1.5),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              okLabel,
                              maxLines: 1,
                              softWrap: false,
                              style: GoogleFonts.nunito(fontWeight: FontWeight.w800, fontSize: 14),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (onAddItems != null) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.of(dialogContext).pop();
                              onAddItems();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFFD500),
                              foregroundColor: const Color(0xFF130A2A),
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                addLabel,
                                maxLines: 1,
                                softWrap: false,
                                style: GoogleFonts.nunito(fontWeight: FontWeight.w900, fontSize: 14),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

Widget _metricRow(String label, String value, Color valueColor) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Flexible(
        child: Text(
          label,
          style: GoogleFonts.nunito(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF64748B),
          ),
        ),
      ),
      const SizedBox(width: 8),
      Text(
        value,
        style: GoogleFonts.nunito(
          fontSize: 13.5,
          fontWeight: FontWeight.w900,
          color: valueColor,
        ),
      ),
    ],
  );
}
