import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class InviteFriendsDialog extends StatefulWidget {
  const InviteFriendsDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      builder: (context) => const InviteFriendsDialog(),
    );
  }

  @override
  State<InviteFriendsDialog> createState() => _InviteFriendsDialogState();
}

class _InviteFriendsDialogState extends State<InviteFriendsDialog> {
  bool _isCopied = false;

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    final authProvider = context.watch<AuthProvider>();

    final isRu = lang.selectedLang == 'RU';
    final isTr = lang.selectedLang == 'TR';

    // Generate referral code based on user phone or fallback (Strictly GELSIN prefix, NEVER MUGT)
    final userPhone = authProvider.user?.phoneNumber?.replaceAll('+', '') ?? 
        (authProvider.userData?['phone']?.toString().replaceAll('+', '') ?? '2026');
    final inviteCode = userPhone.length >= 4
        ? "GELSIN${userPhone.substring(userPhone.length - 4)}"
        : "GELSIN25";

    final shareText = isRu
        ? "🎁 Получите бесплатную доставку и 25 TMT на баланс в приложении gelsin!\n\n🔑 Мой код приглашения: $inviteCode\n\n👉 Загрузите и начните: https://gelsin.tm/invite?code=$inviteCode"
        : (isTr
            ? "🎁 gelsin uygulamasında ücretsiz teslimat ve 25 TMT hediye bakiye kazan!\n\n🔑 Davet kodum: $inviteCode\n\n👉 İndir ve kazanmaya başla: https://gelsin.tm/invite?code=$inviteCode"
            : "🎁 gelsin bilen mugt eltip bermek we 25 TMT sowgat balans al!\n\n🔑 Çakylyk kodum: $inviteCode\n\n👉 Ýükle we sargyt et: https://gelsin.tm/invite?code=$inviteCode");

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
          maxWidth: 440,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1E0A4E).withValues(alpha: 0.28),
              blurRadius: 30,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top Header Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFFD400), Color(0xFFFFB300)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF2C0F66).withValues(alpha: 0.18),
                                blurRadius: 4,
                                offset: const Offset(0, 1.5),
                              ),
                            ],
                          ),
                          child: const Center(
                            child: Icon(Icons.celebration_rounded, color: Color(0xFF1E0A4E), size: 20),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isRu ? "Пригласить друга" : (isTr ? "Arkadaşını Davet Et!" : "Dostuňy çagyr!"),
                              style: GoogleFonts.nunito(
                                fontWeight: FontWeight.w900,
                                fontSize: 17,
                                color: const Color(0xFF1E0A4E),
                              ),
                            ),
                            Text(
                              isRu ? "Бонусная программа gelsin" : (isTr ? "gelsin ödül programı" : "gelsin sowgat maksatnamasy"),
                              style: GoogleFonts.nunito(
                                fontWeight: FontWeight.w600,
                                fontSize: 11,
                                color: const Color(0xFF94A3B8),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    InkWell(
                      onTap: () => Navigator.pop(context),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(Icons.close_rounded, color: Color(0xFF64748B), size: 18),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 🌟 Hero Cosmic 3D Gift Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1E0A4E), Color(0xFF381476), Color(0xFF5D3EBC)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF1E0A4E).withValues(alpha: 0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // 3D Gift Icon with glowing circle behind
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 74,
                            height: 74,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  const Color(0xFFFFD400).withValues(alpha: 0.35),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                          Image.asset(
                            'assets/images/hd_gift_3d_icon.png',
                            height: 64,
                            width: 64,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) => Container(
                              width: 60,
                              height: 60,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFFFFD400),
                              ),
                              child: const Icon(Icons.card_giftcard_rounded, color: Color(0xFF1E0A4E), size: 36),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Golden Headline
                      ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          colors: [Color(0xFFFFFBEB), Color(0xFFFFD500), Color(0xFFFBBF24)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ).createShader(bounds),
                        child: Text(
                          isRu ? "Получите по 25 TMT каждый!" : (isTr ? "İkiniz de 25 TMT Kazanın!" : "Ikiňiz hem 25 TMT gazanyň!"),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.nunito(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        isRu
                            ? "Когда ваш друг сделает свой первый заказ, вы оба получите по 25 TMT подарка на баланс!"
                            : (isTr
                                ? "Arkadaşın ilk siparişini verdiğinde, ikinize de 25 TMT hediye bakiye yüklensin!"
                                : "Dostuň ilkinji sargydyny edende, ikinize hem 25 TMT sowgat balans berilýär!"),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.nunito(
                          color: const Color(0xFFE2E8F0),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 📌 3-Step "Nädip işleýär?" (Nasıl Çalışıyor?)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.lightbulb_rounded, size: 15, color: Color(0xFFF59E0B)),
                          const SizedBox(width: 5),
                          Text(
                            isRu ? "Как это работает?" : (isTr ? "Nasıl çalışıyor?" : "Nädip işleýär?"),
                            style: GoogleFonts.nunito(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF334155),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _buildStepItem(
                        step: "1",
                        title: isRu ? "Отправьте код" : (isTr ? "Kodunu Paylaş" : "Koduňy ugrat"),
                        desc: isRu ? "Поделитесь своим кодом или ссылкой через IMO" : (isTr ? "Kodunu veya bağlantını IMO ile gönder" : "Koduňy IMO ýa-da link arkaly dostuňa paýlaş"),
                      ),
                      const SizedBox(height: 8),
                      _buildStepItem(
                        step: "2",
                        title: isRu ? "Друг регистрируется" : (isTr ? "Arkadaşın Kaydolsun" : "Dostuň hasap açsyn"),
                        desc: isRu ? "При регистрации указывает ваш код приглашения" : (isTr ? "Kayıt olurken davet kodunu girerek hesap açar" : "Hasap açanda çakylyk kodyňy girizip ilkinji gezek ýazylýar"),
                      ),
                      const SizedBox(height: 8),
                      _buildStepItem(
                        step: "3",
                        title: isRu ? "Получите по 25 TMT" : (isTr ? "25 TMT Hediye Alın!" : "25 TMT sowgat al!"),
                        desc: isRu ? "При первом заказе бонус моментально начислится" : (isTr ? "İlk siparişinde ikinize de hediye bakiye eklenir" : "Ilkinji sargydynda ikinize hem derrew balans goşulýar"),
                        isLast: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 🔑 Personal Referral Code Box
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAF5FF),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFDDD6FE), width: 1.5),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isRu ? "Ваш личный код приглашения:" : (isTr ? "Senin kişisel davet kodun:" : "Siziň şahsy çakylyk kodyňyz:"),
                              style: GoogleFonts.nunito(
                                fontSize: 11,
                                color: const Color(0xFF7C3AED),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              inviteCode,
                              style: GoogleFonts.nunito(
                                fontSize: 21,
                                fontWeight: FontWeight.w900,
                                color: const Color(0xFF1E0A4E),
                                letterSpacing: 1.8,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Copy Button with Animated Feedback
                      GestureDetector(
                        onTap: () async {
                          await Clipboard.setData(ClipboardData(text: inviteCode));
                          setState(() => _isCopied = true);
                          Future.delayed(const Duration(seconds: 2), () {
                            if (mounted) setState(() => _isCopied = false);
                          });
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isRu ? "Код скопирован: $inviteCode" : (isTr ? "Davet kodu kopyalandı: $inviteCode" : "Çakylyk kody göçürildi: $inviteCode"),
                                  style: GoogleFonts.nunito(fontWeight: FontWeight.w800, color: Colors.white),
                                ),
                                backgroundColor: const Color(0xFF1E0A4E),
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                          decoration: BoxDecoration(
                            gradient: _isCopied
                                ? const LinearGradient(colors: [Color(0xFF10B981), Color(0xFF059669)])
                                : const LinearGradient(colors: [Color(0xFFFFD400), Color(0xFFFFB300)]),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: (_isCopied ? const Color(0xFF10B981) : const Color(0xFFFFD400)).withValues(alpha: 0.3),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _isCopied ? Icons.check_rounded : Icons.copy_rounded,
                                size: 15,
                                color: _isCopied ? Colors.white : const Color(0xFF1E0A4E),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _isCopied
                                    ? (isRu ? "Готово!" : (isTr ? "Kopyalandı!" : "Göçürildi!"))
                                    : (isRu ? "Копировать" : (isTr ? "Kopyala" : "Göçür")),
                                style: GoogleFonts.nunito(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: _isCopied ? Colors.white : const Color(0xFF1E0A4E),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 📊 Davet İstatistikleri & Takip Bilgi Kutusu (Nereden Bileceğiz?)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildStatCard(
                            icon: Icons.people_alt_rounded,
                            iconColor: const Color(0xFF5D3EBC),
                            title: isRu ? "Приглашено" : (isTr ? "Davet Edilen" : "Çagyrylan"),
                            val: "0 adam",
                          ),
                          Container(width: 1, height: 30, color: const Color(0xFFCBD5E1)),
                          _buildStatCard(
                            icon: Icons.account_balance_wallet_rounded,
                            iconColor: const Color(0xFFF59E0B),
                            title: isRu ? "Заработано" : (isTr ? "Kazanılan" : "Gazanylan"),
                            val: "0 TMT",
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline_rounded, size: 13, color: Color(0xFF64748B)),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              isRu
                                  ? "Когда друг зарегистрируется с вашим кодом и сделает заказ, статус обновится автоматически и вам придет уведомление."
                                  : (isTr
                                      ? "Arkadaşın kodunla kaydolup sipariş verdiğinde, durum anında güncellenir ve sana bildirim gelir."
                                      : "Dostuň kody girizip hasap açanda we sargyt edende, ýagdaýy derrew bu ýerde görkezilýär we habarnama gelýär."),
                              style: GoogleFonts.nunito(
                                fontSize: 10.5,
                                color: const Color(0xFF64748B),
                                fontWeight: FontWeight.w600,
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 🚀 Primary Share Button: IMO ile Paylaş
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: shareText));
                      final imoUri = Uri.parse("imo://");
                      try {
                        await launchUrl(imoUri, mode: LaunchMode.externalApplication);
                      } catch (e) {
                        debugPrint("IMO açılamadı: $e");
                      }

                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Row(
                              children: [
                                const Icon(Icons.check_circle_rounded, color: Color(0xFFFFD400), size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    isRu
                                        ? "Текст и ссылка скопированы! IMO открывается..."
                                        : (isTr
                                            ? "Davet metni kopyalandı! IMO açılıyor..."
                                            : "Çakylyk teksti we linki göçürildi! IMO açylýar..."),
                                    style: GoogleFonts.nunito(color: Colors.white, fontWeight: FontWeight.w800),
                                  ),
                                ),
                              ],
                            ),
                            backgroundColor: const Color(0xFF1E0A4E),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            duration: const Duration(seconds: 3),
                          ),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00A3E0), // IMO brand cyan
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      shadowColor: const Color(0xFF00A3E0).withValues(alpha: 0.4),
                    ),
                    icon: const Icon(Icons.chat_bubble_rounded, size: 19),
                    label: Text(
                      isRu ? "Поделиться в IMO" : (isTr ? "IMO ile Paylaş" : "IMO bilen paýlaş"),
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.w900,
                        fontSize: 14.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // 🔗 Secondary Share Button: Genel Paylaş / Link Göçür
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: shareText));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              isRu ? "Ссылка и код скопированы в буфер!" : (isTr ? "Davet bağlantısı ve kod kopyalandı!" : "Çakylyk linki we kody göçürildi!"),
                              style: GoogleFonts.nunito(fontWeight: FontWeight.w800, color: Colors.white),
                            ),
                            backgroundColor: const Color(0xFF5D3EBC),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF5D3EBC),
                      side: const BorderSide(color: Color(0xFFDDD6FE), width: 1.2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.share_rounded, size: 17),
                    label: Text(
                      isRu ? "Скопировать приглашение" : (isTr ? "Davet Bağlantısını Kopyala" : "Çakylyk linkini göçür"),
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepItem({
    required String step,
    required String title,
    required String desc,
    bool isLast = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: const Color(0xFF5D3EBC),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Center(
            child: Text(
              step,
              style: GoogleFonts.nunito(
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0F172A),
                ),
              ),
              Text(
                desc,
                style: GoogleFonts.nunito(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF64748B),
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String val,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: iconColor),
        const SizedBox(width: 7),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.nunito(
                fontSize: 10.5,
                color: const Color(0xFF64748B),
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              val,
              style: GoogleFonts.nunito(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: const Color(0xFF1E0A4E),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

