import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/pages/profile/live_support_page.dart';

class HelpSupportPage extends StatelessWidget {
  const HelpSupportPage({super.key});

  static const String _supportPhone = "+99362752609";
  static const String _supportPhoneFormatted = "+993 62 752609";
  static const String _supportEmail = "destek@gelsin.app";

  Future<void> _launchUrlHelper(String urlString) async {
    try {
      final uri = Uri.parse(urlString);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint("Error launching $urlString: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = context.watch<LanguageProvider>();
    final isRu = langProvider.selectedLang == 'RU';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: Column(
          children: [
            // Modern Gelsin Header (Buzlu Hissi Veren Orijinal Gelsin Mor Gradyanı)
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF531ABF),
                    Color(0xFF3B1488),
                    Color(0xFF240954),
                  ],
                  stops: [0.0, 0.55, 1.0],
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
                  child: Row(
                    children: [
                      InkWell(
                        onTap: () => Navigator.pop(context),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              langProvider.translate('help_center_title'),
                              style: GoogleFonts.nunito(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              isRu ? "Центр поддержки клиентов Gelsin" : "Gelsin müşderi goldaw gullugy",
                              style: GoogleFonts.nunito(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withOpacity(0.75),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Content
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                child: Column(
                  children: [
                    // Habarlaşyň / İletişim Kartı
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: const Color(0xFFF1F5F9)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF2B0F6B).withOpacity(0.05),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            langProvider.translate('contact_us'),
                            style: GoogleFonts.nunito(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF1E293B),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // 1. Göni goldaw (Canlı Destek)
                          _buildModernContactRow(
                            icon: Icons.support_agent_rounded,
                            iconColor: const Color(0xFF5D24C6),
                            bgColor: const Color(0xFFF3EEFD),
                            title: langProvider.translate('direct_support'),
                            subtitle: langProvider.translate('live_support_sub'),
                            badge: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                isRu ? "Онлайн" : "Onlaýn",
                                style: GoogleFonts.nunito(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF16A34A),
                                ),
                              ),
                            ),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const LiveSupportPage()),
                              );
                            },
                          ),

                          _buildDivider(),

                          // 2. WhatsApp
                          _buildModernContactRow(
                            icon: Icons.chat_bubble_rounded,
                            iconColor: const Color(0xFF16A34A),
                            bgColor: const Color(0xFFDCFCE7),
                            title: langProvider.translate('whatsapp_line'),
                            subtitle: "$_supportPhoneFormatted • ${langProvider.translate('whatsapp_desc')}",
                            onTap: () => _launchUrlHelper("https://wa.me/99362752609"),
                          ),

                          _buildDivider(),

                          // 3. Imo (Türkmence & Rusça Özel Eklenen)
                          _buildModernContactRow(
                            icon: Icons.forum_rounded,
                            iconColor: const Color(0xFF0288D1),
                            bgColor: const Color(0xFFE1F5FE),
                            title: langProvider.translate('imo_line'),
                            subtitle: "$_supportPhoneFormatted • ${langProvider.translate('imo_desc')}",
                            onTap: () => _launchUrlHelper("tel:$_supportPhone"),
                          ),

                          _buildDivider(),

                          // 4. Telefon Jaň
                          _buildModernContactRow(
                            icon: Icons.phone_in_talk_rounded,
                            iconColor: const Color(0xFF3B82F6),
                            bgColor: const Color(0xFFEFF6FF),
                            title: langProvider.translate('call_support'),
                            subtitle: "$_supportPhoneFormatted • ${langProvider.translate('call_support_hours')}",
                            onTap: () => _launchUrlHelper("tel:$_supportPhone"),
                          ),

                          _buildDivider(),

                          // 5. E-poçta
                          _buildModernContactRow(
                            icon: Icons.alternate_email_rounded,
                            iconColor: const Color(0xFFEA580C),
                            bgColor: const Color(0xFFFFF7ED),
                            title: langProvider.translate('send_email'),
                            subtitle: _supportEmail,
                            onTap: () => _launchUrlHelper("mailto:$_supportEmail"),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Ýygy-ýygydan berilýän soraglar (FAQ)
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: const Color(0xFFF1F5F9)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF2B0F6B).withOpacity(0.05),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            child: Text(
                              langProvider.translate('faq_title'),
                              style: GoogleFonts.nunito(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                color: const Color(0xFF1E293B),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          _buildModernFAQItem(
                            langProvider.translate('faq_q1'),
                            langProvider.translate('faq_a1'),
                          ),
                          _buildDivider(),
                          _buildModernFAQItem(
                            langProvider.translate('faq_q2'),
                            langProvider.translate('faq_a2'),
                          ),
                          _buildDivider(),
                          _buildModernFAQItem(
                            langProvider.translate('faq_q3'),
                            langProvider.translate('faq_a3'),
                          ),
                          _buildDivider(),
                          _buildModernFAQItem(
                            langProvider.translate('faq_q4'),
                            langProvider.translate('faq_a4'),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 6),
      child: Divider(color: Color(0xFFF1F5F9), height: 1),
    );
  }

  Widget _buildModernContactRow({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required String title,
    required String subtitle,
    Widget? badge,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: GoogleFonts.nunito(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF1E293B),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (badge != null) ...[
                        const SizedBox(width: 8),
                        badge,
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.nunito(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF64748B),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8), size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildModernFAQItem(String question, String answer) {
    return Theme(
      data: ThemeData().copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 0),
        childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
        title: Text(
          question,
          style: GoogleFonts.nunito(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF334155),
          ),
        ),
        iconColor: const Color(0xFF5D24C6),
        collapsedIconColor: const Color(0xFF94A3B8),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              answer,
              style: GoogleFonts.nunito(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF64748B),
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

