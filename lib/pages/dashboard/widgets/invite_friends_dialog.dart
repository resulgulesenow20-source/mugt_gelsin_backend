import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class InviteFriendsDialog extends StatelessWidget {
  const InviteFriendsDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => const InviteFriendsDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    final authProvider = context.watch<AuthProvider>();
    
    // Generate simple referral code based on user phone or default
    final userPhone = authProvider.user?.phoneNumber?.replaceAll('+', '') ?? 'MUGT25';
    final inviteCode = userPhone.length > 6 
        ? "MUGT${userPhone.substring(userPhone.length - 4)}" 
        : "MUGT25";

    final isRu = lang.selectedLang == 'RU';
    final shareText = isRu 
        ? "Получите бесплатную доставку и 25 TMT на баланс с Mugt Gelsin! 🎁\nМой код приглашения: $inviteCode\n\n👉 https://mugut-gelsin-com.web.app"
        : "Mugt Gelsin bilen mugt eltip bermek we 25 TMT sowgat balans al! 🎁\nÇakylyk kodum: $inviteCode\n\n👉 https://mugut-gelsin-com.web.app";

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2B0F6B).withValues(alpha: 0.2),
              blurRadius: 25,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF25D366).withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.people_alt_rounded, color: Color(0xFF1E824C), size: 24),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      lang.get('invite_friends_title'),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                        color: Color(0xFF2B0F6B),
                      ),
                    ),
                  ],
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 3D-like Gift Box & Coins Graphic Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2B0F6B), Color(0xFF4A159D)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  const Icon(Icons.card_giftcard_rounded, size: 48, color: Color(0xFFFFD500)),
                  const SizedBox(height: 8),
                  Text(
                    lang.get('invite_friends_desc'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isRu
                        ? "Когда ваш друг сделает первый заказ, вы оба получите 25 TMT в подарок!"
                        : "Dostuň ilk sargydyny edende, ikinize hem 25 TMT sowgat berilýär!",
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Code Box
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF3EDFA),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF2B0F6B).withValues(alpha: 0.15), width: 1.5),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isRu ? "Ваш пригласительный код:" : "Siziň çakylyk kodyňyz:",
                        style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        inviteCode,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF2B0F6B),
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                  InkWell(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: inviteCode));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(isRu ? "Код приглашения скопирован: $inviteCode" : "Çakylyk kody göçürildi: $inviteCode"),
                          backgroundColor: const Color(0xFF2B0F6B),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFD500),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.copy_rounded, size: 16, color: Color(0xFF2B0F6B)),
                          const SizedBox(width: 6),
                          Text(
                            isRu ? "Копировать" : "Göçür",
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                              color: Color(0xFF2B0F6B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Action: Share via IMO button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: shareText));
                  
                  // Launch IMO app directly (Chats screen, NOT Story)
                  final imoUri = Uri.parse("imo://");
                  try {
                    await launchUrl(imoUri, mode: LaunchMode.externalApplication);
                  } catch (e) {
                    debugPrint("Could not launch imo://: $e");
                  }

                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Row(
                          children: [
                            const Icon(Icons.check_circle_outline, color: Color(0xFFFFD500)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isRu
                                    ? "Текст и ссылка скопированы! IMO открывается..."
                                    : "Çakylyk teksti we linki göçürildi! IMO açylýar...",
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        backgroundColor: const Color(0xFF2B0F6B),
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        duration: const Duration(seconds: 3),
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00A3E0), // IMO brand cyan-blue
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.chat_bubble_rounded, size: 20),
                label: Text(
                  lang.get('share_imo'),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
