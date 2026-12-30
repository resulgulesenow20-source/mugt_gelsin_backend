import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  static const String privacyUrl = 'https://mugut-gelsin-com.web.app/privacy.html';

  Future<void> _openInBrowser() async {
    final uri = Uri.parse(privacyUrl);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = context.watch<LanguageProvider>();
    final isRu = langProvider.selectedLang == 'RU';
    final isTr = langProvider.selectedLang == 'TR';

    return Scaffold(
      backgroundColor: const Color(0xFFF9F7FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF531ABF),
        elevation: 0,
        title: Text(
          isRu
              ? 'Политика конфиденциальности'
              : (isTr ? 'Gizlilik Politikası' : 'Gizlinlik Syýasaty'),
          style: GoogleFonts.nunito(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isRu
                    ? 'GELSIN SENIN UCIN — ПОЛИТИКА КОНФИДЕНЦИАЛЬНОСТИ'
                    : (isTr
                        ? 'GELSIN SENIN UCIN — GİZLİLİK POLİTİKASI'
                        : 'GELSIN SENIN UCIN — GIZLINLIK SYÝASATY'),
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w900,
                  fontSize: 17,
                  color: const Color(0xFF130A2A),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Resul Gulesenow • com.gelsin.app • resulgulesenow20@gmail.com',
                style: GoogleFonts.nunito(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF531ABF),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _openInBrowser,
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: Text(
                    isRu
                        ? 'Открыть веб-версию политики'
                        : (isTr ? 'Web sayfasında aç (privacy.html)' : 'Web sahypasynda aç (privacy.html)'),
                    style: GoogleFonts.nunito(fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF531ABF),
                    side: const BorderSide(color: Color(0xFF531ABF), width: 1.4),
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              _sectionTitle(isRu
                  ? '1. Какие данные мы собираем'
                  : (isTr ? '1. Toplanan Veriler ve Kullanım Amacı' : '1. Ýygnalýan Maglumatlar')),
              _sectionText(isRu
                  ? '• Номер телефона и имя профиля: для авторизации, оформления заказов и связи курьера с вами.\n• Местоположение (геолокация): запрашивается только с вашего разрешения для выбора адреса на карте и доставки заказов.\n• История заказов и отзывы: для отображения ваших заказов и улучшения качества сервиса.\n• Токен уведомлений (FCM): для отправки уведомлений о статусе заказа.'
                  : (isTr
                      ? '• Telefon numarası ve profil adı: Hesap doğrulama, sipariş oluşturma ve kurye iletişimi için kullanılır.\n• Konum (GPS): Yalnızca izninizle teslimat adresini haritada belirlemek ve yakındaki işletmeleri göstermek için kullanılır.\n• Sipariş geçmişi ve değerlendirmeler: Geçmiş siparişleri görüntülemek için saklanır.\n• Bildirim belirteci (FCM): Anlık sipariş durumu bildirimleri göndermek için işlenir.'
                      : '• Telefon belgisi we profil ady: Ulgama girmek, sargyt bermek we kuryer bilen habarlaşmak üçin ulanylýar.\n• Ýerleşýän ýeri (Geolokasiýa): Diňe siziň rugsat bermegiňiz bilen eltip berme salgysyny bellemek we ýakyn nokatlary görkezmek üçin alynýar.\n• Sargyt taryhy we teswirler: Öňki sargytlary görkezmek we hyzmaty gowulandyrmak üçin saklanýar.\n• Bildiriş tokeni (FCM): Sargydyň ýagdaýy barada habar bermek üçin ulanylýar.')),
              _sectionTitle(isRu
                  ? '2. Передача третьим лицам и безопасность'
                  : (isTr ? '2. Üçüncü Taraf Paylaşımı ve Güvenlik' : '2. Maglumatlaryň Paýlaşylmagy we Howpsuzlyk')),
              _sectionText(isRu
                  ? 'Мы не продаём ваши данные. Адрес, телефон и детали заказа передаются только выбранному ресторану, маркету и курьеру для выполнения заказа. Для хранения и уведомлений используются защищённые сервисы Google Firebase с шифрованием HTTPS/TLS.'
                  : (isTr
                      ? 'Kişisel verileriniz satılmaz. Yalnızca sipariş teslimatı için seçilen işletme ve kurye ile paylaşılır. Güvenlik için Google Firebase altyapısı ve HTTPS/TLS şifrelemesi kullanılır.'
                      : 'Şahsy maglumatlaryňyz satylmaýar. Diňe sargydy gowşurmak üçin saýlanan dükan we kuryer bilen paýlaşylýar. Tehniki howpsuzlyk üçin Google Firebase we HTTPS/TLS şifrläp geçiriş ulgamy ulanylýar.')),
              _sectionTitle(isRu
                  ? '3. Удаление аккаунта и контакты'
                  : (isTr ? '3. Hesap Silme ve İletişim' : '3. Hasaby Pozmak we Habarlaşmak')),
              _sectionText(isRu
                  ? 'Вы можете запросить удаление аккаунта и всех персональных данных, написав на resulgulesenow20@gmail.com.\n\nПолная веб-версия: $privacyUrl'
                  : (isTr
                      ? 'Hesabınızın ve verilerinizin kalıcı olarak silinmesini resulgulesenow20@gmail.com adresinden talep edebilirsiniz.\n\nResmi bağlantı: $privacyUrl'
                      : 'Hasabyňyzyň we şahsy maglumatlaryňyzyň pozulmagyny resulgulesenow20@gmail.com salgysyna ýüz tutup talap edip bilersiňiz.\n\nResmi web salgysy: $privacyUrl')),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Text(
        text,
        style: GoogleFonts.nunito(
          fontSize: 15.5,
          fontWeight: FontWeight.w800,
          color: const Color(0xFF2B0F6B),
        ),
      ),
    );
  }

  Widget _sectionText(String text) {
    return Text(
      text,
      style: GoogleFonts.nunito(
        fontSize: 13.5,
        height: 1.5,
        color: const Color(0xFF475569),
      ),
    );
  }
}
