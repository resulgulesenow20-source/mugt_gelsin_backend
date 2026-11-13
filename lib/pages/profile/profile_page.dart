import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/pages/profile/my_addresses_page.dart';
import 'package:mugut_gelsin/pages/profile/help_support_page.dart';
import 'package:mugut_gelsin/pages/profile/terms_page.dart';
import 'package:mugut_gelsin/pages/profile/edit_profile_page.dart';
import 'package:mugut_gelsin/presentation/common/dialogs/confirmation_dialog.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart' as app_auth;
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:mugut_gelsin/providers/notification_provider.dart';
import 'package:mugut_gelsin/pages/home/notifications_page.dart';
import 'payment_methods_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<app_auth.AuthProvider>();
    final langProvider = context.watch<LanguageProvider>();
    final notifProvider = context.watch<NotificationProvider>();
    final isRu = langProvider.selectedLang == 'RU';
    final double balance = authProvider.walletBalance;

    final userData = authProvider.userData;
    final String rawName = userData?['name']?.toString().trim().isNotEmpty == true
        ? userData!['name'].toString().trim()
        : "Resul G.";
    final String fullName = rawName.split(' ').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + (word.length > 1 ? word.substring(1) : '');
    }).join(' ');

    final String rawPhone = userData?['phone']?.toString().trim().isNotEmpty == true
        ? userData!['phone'].toString().trim()
        : "+993 61 234 56 78";
    String phoneNumber = rawPhone;
    if (rawPhone.startsWith('+993') && rawPhone.length == 12) {
      phoneNumber = "+993 ${rawPhone.substring(4, 6)} ${rawPhone.substring(6, 8)} ${rawPhone.substring(8, 10)} ${rawPhone.substring(10, 12)}";
    }

    final String firstLetter = fullName.isNotEmpty ? fullName[0].toUpperCase() : "R";

    return Scaffold(
      backgroundColor: const Color(0xFF531ABF),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        child: Column(
          children: [
            // 1. Üst Buzlu Hissi Veren Orijinal Gelsin Mor Başlık Alanı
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
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // gelsin Logo (Ortada Halo ile) ve Bildirim Zili (Sağda)
                    SizedBox(
                      height: 38,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Ortalanmış Sarı gelsin Logosu
                          Center(
                            child: Text(
                              "gelsin",
                              style: GoogleFonts.nunito(
                                color: const Color(0xFFFFD500),
                                fontSize: 30,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ),
                          // Sağ köşe Bildirim Zili
                          Positioned(
                            right: 0,
                            child: GestureDetector(
                              onTap: () {
                                notifProvider.markAllAsRead();
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const NotificationsPage()),
                                );
                              },
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.12),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.notifications_outlined,
                                      color: Colors.white,
                                      size: 22,
                                    ),
                                  ),
                                  if (notifProvider.unreadCount > 0)
                                    Positioned(
                                      top: 6,
                                      right: 6,
                                      child: Container(
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFFFD500),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // KULLANICI KARTI: Sarı Avatar 'R' + Resul G. + Telefon
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const EditProfilePage()),
                        );
                      },
                      behavior: HitTestBehavior.opaque,
                      child: Row(
                        children: [
                          // Sarı Yuvarlak Avatar
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFD500),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFFFD500).withOpacity(0.3),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                firstLetter,
                                style: GoogleFonts.nunito(
                                  color: const Color(0xFF1E0A45),
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),

                          // İsim ve Numara
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      fullName,
                                      style: GoogleFonts.nunito(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Icon(Icons.edit_rounded, color: Colors.white70, size: 14),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  phoneNumber,
                                  style: GoogleFonts.nunito(
                                    color: Colors.white.withOpacity(0.85),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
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

            // 2. DÜZ BEYAZ MENÜ KARTI (TAM EKRAN LİSTE)
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Colors.white,
                ),
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 130),
                  children: [
                    // 1. Siparişlerim
                    _buildModernMenuItem(
                      icon: Icons.receipt_long_rounded,
                      iconColor: const Color(0xFF5D24C6),
                      title: isRu ? "Мои заказы" : (langProvider.selectedLang == 'TR' ? "Siparişlerim" : "Sargytlarym"),
                      onTap: () {
                        context.read<NavigationProvider>().setIndex(1); // Sargytlar sekmesine geç
                      },
                    ),

                    // 2. Adreslerim
                    _buildModernMenuItem(
                      icon: Icons.location_on_outlined,
                      iconColor: const Color(0xFF5D24C6),
                      title: isRu ? "Мои адреса" : (langProvider.selectedLang == 'TR' ? "Adreslerim" : "Salgylarym"),
                      onTap: () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const MyAddressesPage()));
                      },
                    ),

                    // 3. Favorilerim
                    _buildModernMenuItem(
                      icon: Icons.favorite_border_rounded,
                      iconColor: const Color(0xFF5D24C6),
                      title: isRu ? "Избранное" : (langProvider.selectedLang == 'TR' ? "Favorilerim" : "Halanlarym"),
                      onTap: () {
                        context.read<NavigationProvider>().switchToHomeWithAllProducts();
                      },
                    ),

                    // 4. Cüzdanım (Bakiyeli ve Tıklanabilir!)
                    _buildModernMenuItem(
                      icon: Icons.account_balance_wallet_outlined,
                      iconColor: const Color(0xFF5D24C6),
                      title: isRu ? "Мой кошелёк" : (langProvider.selectedLang == 'TR' ? "Cüzdanım" : "Mugt Gapjyk"),
                      badgeText: "${balance.toInt()} TMT",
                      onTap: () {
                        _showEarningsDetailSheet(context, langProvider, balance);
                      },
                    ),

                    // 5. Bildirimler
                    _buildModernMenuItem(
                      icon: Icons.notifications_none_rounded,
                      iconColor: const Color(0xFF5D24C6),
                      title: isRu ? "Уведомления" : (langProvider.selectedLang == 'TR' ? "Bildirimler" : "Bildirişler"),
                      onTap: () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsPage()));
                      },
                    ),

                    // 6. Yardım & Destek
                    _buildModernMenuItem(
                      icon: Icons.help_outline_rounded,
                      iconColor: const Color(0xFF5D24C6),
                      title: isRu ? "Помощь и поддержка" : (langProvider.selectedLang == 'TR' ? "Yardım & Destek" : "Kömek we Goldaw"),
                      onTap: () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpSupportPage()));
                      },
                    ),

                    // 7. Ayarlar
                    _buildModernMenuItem(
                      icon: Icons.settings_outlined,
                      iconColor: const Color(0xFF5D24C6),
                      title: isRu ? "Настройки" : (langProvider.selectedLang == 'TR' ? "Ayarlar" : "Sazlamalar"),
                      onTap: () {
                        _showSettingsBottomSheet(context, langProvider);
                      },
                    ),

                    const SizedBox(height: 12),
                    const Divider(color: Color(0xFFF1F5F9), thickness: 1),
                    const SizedBox(height: 12),

                    // Dil Değiştirici
                    _buildModernMenuItem(
                      icon: Icons.language_rounded,
                      iconColor: const Color(0xFF64748B),
                      title: "Dil / Язык",
                      badgeText: langProvider.selectedLang == 'TM' ? 'Türkmen' : 'Русский',
                      onTap: () => _showLanguageDialog(context, langProvider),
                    ),

                    // Çıkış Yap Butonu
                    _buildModernMenuItem(
                      icon: Icons.logout_rounded,
                      iconColor: const Color(0xFFDC2626),
                      title: isRu ? "Выйти" : (langProvider.selectedLang == 'TR' ? "Çıkış Yap" : "Ulgamdan çyk"),
                      isDestructive: true,
                      onTap: () => _showLogoutDialog(context, langProvider),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Modern Menü Satırı (İkon + Başlık + Sağ Ok >)
  Widget _buildModernMenuItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    String? badgeText,
    bool isDestructive = false,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
        child: Row(
          children: [
            Icon(
              icon,
              color: isDestructive ? const Color(0xFFDC2626) : iconColor,
              size: 24,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.nunito(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: isDestructive ? const Color(0xFFDC2626) : const Color(0xFF1E293B),
                ),
              ),
            ),
            if (badgeText != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3EEFD),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badgeText,
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF5D24C6),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Icon(
              Icons.chevron_right_rounded,
              color: isDestructive ? const Color(0xFFDC2626).withOpacity(0.5) : const Color(0xFF94A3B8),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  // Ayarlar Alt Sayfası
  void _showSettingsBottomSheet(BuildContext context, LanguageProvider lang) {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      barrierColor: Colors.transparent,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(ctx).padding.bottom + 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                lang.translate('settings'),
                style: GoogleFonts.nunito(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.description_outlined, color: Color(0xFF5D24C6)),
                title: Text(lang.translate('terms_content'), style: GoogleFonts.nunito(fontWeight: FontWeight.w600)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const TermsPage()));
                },
              ),
              ListTile(
                leading: const Icon(Icons.credit_card_outlined, color: Color(0xFF5D24C6)),
                title: Text(lang.translate('payment_methods'), style: GoogleFonts.nunito(fontWeight: FontWeight.w600)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const PaymentMethodsPage()));
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // Cüzdan / Gazanç Detay Sayfası
  void _showEarningsDetailSheet(BuildContext context, LanguageProvider lang, double balance) {
    final isRu = lang.selectedLang == 'RU';
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      barrierColor: Colors.transparent,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          padding: EdgeInsets.fromLTRB(24, 14, 24, MediaQuery.of(ctx).padding.bottom + 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFD500).withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF2B0F6B), size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isRu ? "Ваш Баланс" : "Mugt Gapjyk Balansy",
                          style: GoogleFonts.nunito(fontSize: 19, fontWeight: FontWeight.w900, color: const Color(0xFF1C0D43)),
                        ),
                        Text(
                          isRu ? "Используйте для скидок при заказе" : "Sargytlaryňyzda arzanlaşyk hökmünde peýdalanyň",
                          style: GoogleFonts.nunito(fontSize: 12, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFD500),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      "${balance.toInt()} TMT",
                      style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w900, color: const Color(0xFF2B0F6B)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    context.read<NavigationProvider>().switchToHomeNormal();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2B0F6B),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  child: Text(
                    isRu ? "Перейти к ресторанам" : "Söwda başla",
                    style: GoogleFonts.nunito(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Dil Değiştirme
  void _showLanguageDialog(BuildContext context, LanguageProvider langProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(langProvider.translate('select_language'), style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text("Türkmen dili"),
              leading: Radio<String>(
                value: 'TM',
                groupValue: langProvider.selectedLang,
                onChanged: (val) {
                  langProvider.setLanguage('TM');
                  Navigator.pop(context);
                },
              ),
            ),
            ListTile(
              title: const Text("Русский язык"),
              leading: Radio<String>(
                value: 'RU',
                groupValue: langProvider.selectedLang,
                onChanged: (val) {
                  langProvider.setLanguage('RU');
                  Navigator.pop(context);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Çıkış Onayı
  void _showLogoutDialog(BuildContext context, LanguageProvider langProvider) {
    showDialog(
      context: context,
      builder: (ctx) => ConfirmationDialog(
        title: langProvider.translate('logout_confirmation_title'),
        content: langProvider.translate('logout_confirmation_message'),
        confirmText: langProvider.translate('logout'),
        cancelText: langProvider.translate('cancel'),
        onConfirm: () async {
          await context.read<app_auth.AuthProvider>().signOut();
        },
      ),
    );
  }
}
