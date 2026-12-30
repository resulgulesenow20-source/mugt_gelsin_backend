import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/pages/profile/my_addresses_page.dart';
import 'package:mugut_gelsin/pages/profile/help_support_page.dart';
import 'package:mugut_gelsin/pages/profile/privacy_policy_page.dart';
import 'package:mugut_gelsin/pages/profile/terms_page.dart';
import 'package:mugut_gelsin/pages/profile/edit_profile_page.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart' as app_auth;
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:mugut_gelsin/providers/notification_provider.dart';
import 'package:mugut_gelsin/pages/home/notifications_page.dart';
import 'package:mugut_gelsin/pages/auth/login_page.dart';
import 'package:mugut_gelsin/services/store_review_service.dart';
import 'payment_methods_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<app_auth.AuthProvider>();
    final langProvider = context.watch<LanguageProvider>();
    final notifProvider = context.watch<NotificationProvider>();
    final isRu = langProvider.selectedLang == 'RU';
    final isTr = langProvider.selectedLang == 'TR';
    final double balance = authProvider.walletBalance;

    final bool isLoggedIn = authProvider.isLoggedIn;
    final userData = authProvider.userData;

    final String rawName = (userData?['name'] ?? '').toString().trim();
    final String fullName = isLoggedIn
        ? (rawName.isNotEmpty
            ? rawName.split(' ').map((word) => word.isEmpty ? word : word[0].toUpperCase() + (word.length > 1 ? word.substring(1) : '')).join(' ')
            : (isRu ? "Пользователь" : (isTr ? "Kullanıcı" : "Ulanyjy")))
        : (isRu ? "Создать аккаунт" : (isTr ? "Hesap Aç" : "Hasap aç"));

    final String rawPhone = (userData?['phone'] ?? userData?['phoneNumber'] ?? authProvider.phone ?? '').toString().trim();
    String phoneNumber = rawPhone;
    if (rawPhone.startsWith('+993') && rawPhone.length == 12) {
      phoneNumber = "+993 ${rawPhone.substring(4, 6)} ${rawPhone.substring(6, 8)} ${rawPhone.substring(8, 10)} ${rawPhone.substring(10, 12)}";
    }
    if (!isLoggedIn) {
      phoneNumber = isRu ? "Нажмите для входа или регистрации" : (isTr ? "Giriş yapmak veya kayıt olmak için dokunun" : "Giriş etmek üçin basyň");
    }

    final String firstLetter = fullName.isNotEmpty ? fullName[0].toUpperCase() : "U";

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            // 1. Üst Orijinal Gelsin Mor Başlık Alanı (Düz Tek Renk)
            Container(
              color: const Color(0xFF531ABF),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // gelsin Logo (Ortada Halo ile) ve Bildirim Zili (Sağda)
                    SizedBox(
                      height: 44,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Ortalanmış Sarı gelsin Logosu
                          Center(
                            child: Text(
                              "gelsin",
                              style: GoogleFonts.nunito(
                                color: const Color(0xFFFFD500),
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.5,
                                height: 1.0,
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

                    // KULLANICI KARTI: Giriş yapılmışsa Kullanıcı Bilgisi, yapılmamışsa Giriş Butonu
                    GestureDetector(
                      onTap: () {
                        if (isLoggedIn) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const EditProfilePage()),
                          );
                        } else {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const LoginPage()),
                          );
                        }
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
                              child: isLoggedIn
                                  ? Text(
                                      firstLetter,
                                      style: GoogleFonts.nunito(
                                        color: const Color(0xFF1E0A45),
                                        fontSize: 26,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.person_rounded,
                                      color: Color(0xFF1E0A45),
                                      size: 30,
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
                                    Flexible(
                                      child: Text(
                                        fullName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.nunito(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Icon(
                                      isLoggedIn ? Icons.edit_rounded : Icons.arrow_forward_ios_rounded,
                                      color: Colors.white70,
                                      size: 14,
                                    ),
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
                        Navigator.of(context, rootNavigator: true).push(
                          MaterialPageRoute(builder: (_) => const MyAddressesPage()),
                        );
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

                    // 6b. Uygulamayı Değerlendir (Google Play / App Store)
                    _buildModernMenuItem(
                      icon: Icons.star_rate_rounded,
                      iconColor: const Color(0xFFF59E0B),
                      title: isRu
                          ? "Оценить приложение"
                          : (langProvider.selectedLang == 'TR' ? "Uygulamayı Değerlendir" : "Goşundyny bahalandyr"),
                      badgeText: "⭐ 5",
                      onTap: () {
                        StoreReviewService.openStoreListing();
                      },
                    ),

                    // 7. Şertnamalar we Düzgünler
                    _buildModernMenuItem(
                      icon: Icons.policy_outlined,
                      iconColor: const Color(0xFF5D24C6),
                      title: isRu ? "Условия и правила" : (langProvider.selectedLang == 'TR' ? "Şartnameler ve Kurallar" : "Şertnamalar we Düzgünler"),
                      onTap: () {
                        _showSettingsBottomSheet(context, langProvider);
                      },
                    ),

                    // 8. Gizlinlik Syýasaty / Privacy Policy (Google Play & App Store gereksinimi)
                    _buildModernMenuItem(
                      icon: Icons.privacy_tip_outlined,
                      iconColor: const Color(0xFF5D24C6),
                      title: isRu
                          ? "Политика конфиденциальности"
                          : (langProvider.selectedLang == 'TR' ? "Gizlilik Politikası" : "Gizlinlik Syýasaty"),
                      onTap: () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacyPolicyPage()));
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

                    // Çıkış Yap / Giriş Yap Butonu
                    if (isLoggedIn) ...[
                      _buildModernMenuItem(
                        icon: Icons.logout_rounded,
                        iconColor: const Color(0xFFDC2626),
                        title: isRu ? "Выйти" : (langProvider.selectedLang == 'TR' ? "Çıkış Yap" : "Hasapdan çyk"),
                        isDestructive: true,
                        onTap: () => _showLogoutDialog(context, langProvider),
                      ),
                      _buildModernMenuItem(
                        icon: Icons.delete_forever_outlined,
                        iconColor: const Color(0xFFDC2626),
                        title: isRu
                            ? "Удалить аккаунт"
                            : (langProvider.selectedLang == 'TR' ? "Hesabı Sil" : "Hasaby poz"),
                        isDestructive: true,
                        onTap: () => _showDeleteAccountDialog(context, langProvider),
                      ),
                    ]
                    else
                      _buildModernMenuItem(
                        icon: Icons.person_add_rounded,
                        iconColor: const Color(0xFF531ABF),
                        title: isRu ? "Создать аккаунт" : (langProvider.selectedLang == 'TR' ? "Hesap Aç" : "Hasap aç"),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const LoginPage()),
                          );
                        },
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
                lang.selectedLang == 'RU'
                    ? "Условия и правила"
                    : (lang.selectedLang == 'TR' ? "Şartnameler ve Kurallar" : "Şertnamalar we Düzgünler"),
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
                leading: const Icon(Icons.privacy_tip_outlined, color: Color(0xFF5D24C6)),
                title: Text(
                  lang.selectedLang == 'RU'
                      ? "Политика конфиденциальности"
                      : (lang.selectedLang == 'TR' ? "Gizlilik Politikası" : "Gizlinlik Syýasaty"),
                  style: GoogleFonts.nunito(fontWeight: FontWeight.w600),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacyPolicyPage()));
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
    showWalletSheet(context, lang, balance);
  }

  static void showWalletSheet(BuildContext context, LanguageProvider lang, double balance) {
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
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7).withOpacity(0.4),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.stars_rounded, color: Color(0xFFD97706), size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isRu
                            ? "💡 Заказывайте от 100 TMT и получайте +2.00 TMT в Mugt Gapjyk за каждый заказ!"
                            : (lang.selectedLang == 'TR'
                                ? "💡 100 TMT ve üzeri her siparişinizde Mugt Gapjyk'a +2.00 TMT bakiye kazanın!"
                                : "💡 100 TMT we ýokary her bir sargydyňyzda Mugt Gapjyk-a +2.00 TMT sowgat balans gazanyň!"),
                        style: GoogleFonts.nunito(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF92400E),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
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

  // Dil Değiştirme (Görsel 4 - Poz Penceresi Tasarımı ile Birebir)
  void _showLanguageDialog(BuildContext context, LanguageProvider langProvider) {
    showDialog(
      context: context,
      barrierColor: Colors.transparent, // Kararma yapmaması için tamamen şeffaf
      builder: (ctx) {
        final currentLang = langProvider.selectedLang;

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Dil İkonu (Açık mor yuvarlak içinde)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: const BoxDecoration(
                    color: Color(0xFFEDE9FE),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.language_rounded,
                    color: Color(0xFF5D3EBC),
                    size: 34,
                  ),
                ),
                const SizedBox(height: 16),

                // Başlık
                Text(
                  langProvider.translate('select_language'),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.nunito(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF0F172A),
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 8),

                // Açıklama Metni
                Text(
                  langProvider.selectedLang == 'RU'
                      ? "Выберите язык приложения"
                      : (langProvider.selectedLang == 'TR' ? "Uygulama dilini seçin" : "Programmanyň dilini saýlaň"),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 20),

                // 1. Türkmen dili seçeneği
                _buildLanguageOption(
                  context: ctx,
                  langCode: 'TM',
                  title: 'Türkmen dili',
                  isSelected: currentLang == 'TM',
                  onTap: () {
                    langProvider.setLanguage('TM');
                    Navigator.pop(ctx);
                  },
                ),
                const SizedBox(height: 10),

                // 2. Русский язык seçeneği
                _buildLanguageOption(
                  context: ctx,
                  langCode: 'RU',
                  title: 'Русский язык',
                  isSelected: currentLang == 'RU',
                  onTap: () {
                    langProvider.setLanguage('RU');
                    Navigator.pop(ctx);
                  },
                ),
                const SizedBox(height: 20),

                // Vazgeç / Bes et Butonu (Görsel 4 tarzı OutlinedButton)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    child: Text(
                      langProvider.translate('cancel'),
                      style: GoogleFonts.nunito(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF475569),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLanguageOption({
    required BuildContext context,
    required String langCode,
    required String title,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFFAF8FD) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? const Color(0xFF5D3EBC) : const Color(0xFFE5E7EB),
              width: isSelected ? 1.8 : 1.2,
            ),
          ),
          child: Row(
            children: [
              // Dil Başlığı
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.nunito(
                    fontSize: 15.5,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? const Color(0xFF5D3EBC) : Colors.black87,
                  ),
                ),
              ),

              // Seçim Göstergesi
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? const Color(0xFF5D3EBC) : Colors.transparent,
                  border: Border.all(
                    color: isSelected ? const Color(0xFF5D3EBC) : const Color(0xFFCBD5E1),
                    width: isSelected ? 0 : 1.5,
                  ),
                ),
                child: isSelected
                    ? const Icon(Icons.check_rounded, color: Colors.white, size: 15)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Çıkış Onayı (Görsel 4 - Poz Penceresi Tasarımı ile Birebir)
  void _showLogoutDialog(BuildContext context, LanguageProvider langProvider) {
    _showAccountActionDialog(
      context: context,
      icon: Icons.logout_rounded,
      title: langProvider.translate('logout_confirm_title'),
      description: langProvider.translate('logout_confirm_desc'),
      cancelLabel: langProvider.translate('cancel'),
      confirmLabel: langProvider.translate('logout'),
      onConfirm: () async {
        await context.read<app_auth.AuthProvider>().signOut();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                langProvider.selectedLang == 'RU'
                    ? "Вы успешно вышли из аккаунта"
                    : (langProvider.selectedLang == 'TR' ? "Hesaptan çıkış yapıldı" : "Hasapdan üstünlikli çykyldy"),
                style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
              ),
              backgroundColor: const Color(0xFF531ABF),
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
    );
  }

  void _showDeleteAccountDialog(BuildContext context, LanguageProvider langProvider) {
    final bool isRu = langProvider.selectedLang == 'RU';
    final bool isTr = langProvider.selectedLang == 'TR';
    _showAccountActionDialog(
      context: context,
      icon: Icons.delete_forever_rounded,
      title: isRu ? "Удалить аккаунт?" : (isTr ? "Hesabı Sil?" : "Hasaby pozmak isleýärsiňizmi?"),
      description: isRu
          ? "Ваш аккаунт и все данные профиля будут удалены без возможности восстановления."
          : (isTr
              ? "Hesabınız ve profil verileriniz kalıcı olarak silinecektir. Bu işlem geri alınamaz."
              : "Hasabyňyz we profil maglumatlaryňyz hemişelik pozular. Bu amaly yzyna gaýtaryp bolmaz."),
      cancelLabel: langProvider.translate('cancel'),
      confirmLabel: isRu ? "Удалить" : (isTr ? "Hesabı Sil" : "Poz"),
      onConfirm: () async {
        try {
          await context.read<app_auth.AuthProvider>().deleteAccount();
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  isRu
                      ? "Аккаунт успешно удалён"
                      : (isTr ? "Hesabınız kalıcı olarak silindi" : "Hasabyňyz üstünlikli pozuldy"),
                  style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
                ),
                backgroundColor: const Color(0xFF531ABF),
                duration: const Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(e.toString(), style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
                backgroundColor: const Color(0xFFDC2626),
                duration: const Duration(seconds: 4),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        }
      },
    );
  }

  /// Hesap çıkış ve kalıcı hesap silme onay penceresi
  void _showAccountActionDialog({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String description,
    required String cancelLabel,
    required String confirmLabel,
    required Future<void> Function() onConfirm,
  }) {
    showDialog(
      context: context,
      barrierColor: Colors.transparent,
      builder: (ctx) {
        bool isProcessing = false;
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: const BoxDecoration(
                        color: Color(0xFFFEE2E2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        icon,
                        color: const Color(0xFFDC2626),
                        size: 34,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF0F172A),
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      description,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF334155),
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: isProcessing ? null : () => Navigator.pop(ctx),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              elevation: 0,
                            ),
                            child: Text(
                              cancelLabel,
                              style: GoogleFonts.nunito(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF475569),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: isProcessing
                                ? null
                                : () async {
                                    setDialogState(() => isProcessing = true);
                                    await onConfirm();
                                    if (ctx.mounted) {
                                      Navigator.pop(ctx);
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              elevation: 0,
                              backgroundColor: const Color(0xFFDC2626),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            child: isProcessing
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                                  )
                                : Text(
                                    confirmLabel,
                                    style: GoogleFonts.nunito(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
