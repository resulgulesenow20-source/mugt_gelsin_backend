import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';

class TermsPage extends StatelessWidget {
  const TermsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final langProvider = context.watch<LanguageProvider>();
    final isRu = langProvider.selectedLang == 'RU';

    return Scaffold(
      backgroundColor: const Color(0xFFF9F7FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2B0F6B),
        elevation: 0,
        title: Text(
          isRu ? "Пользовательское соглашение" : "Ulanyjy şertnamasy",
          style: GoogleFonts.inter(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Container(
          padding: const EdgeInsets.all(24.0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isRu ? "MUGT GELSIN – ПОЛЬЗОВАТЕЛЬСКОЕ СОГЛАШЕНИЕ" : "MUGT GELSIN – ULANYJY ŞERTNAMASY",
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  color: const Color(0xFF130A2A),
                ),
              ),
              const SizedBox(height: 24),
              _buildSectionTitle(isRu ? "1. Стороны и цель соглашения" : "1. Şertnamanyň Taraplary we Maksady"),
              _buildSectionText(
                isRu
                    ? "Настоящее соглашение заключено между клиентом (далее «Пользователь»), использующим мобильное приложение «Mugt Gelsin» (далее «Платформа»), и компанией, управляющей Платформой. Целью соглашения является определение правил заказа Пользователем у независимых ресторанов через Платформу."
                    : "Bu şertnama, \"Mugt Gelsin\" mobil programmasyny (mundan beýläk \"Platforma\" diýlip atlandyrylar) ulanýan müşderi (mundan beýläk \"Ulanyjy\" diýlip atlandyrylar) bilen Platformany dolandyrýan kompaniýanyň arasynda baglaşyldy. Şertnamanyň maksady, Ulanyjynyň Platforma arkaly garaşsyz restoranlardan sargyt etmeginiň düzgünlerini kesgitlemekdir."
              ),
              _buildSectionTitle(isRu ? "2. Роль платформы" : "2. Platformanyň Wezipesi"),
              _buildSectionText(
                isRu
                    ? "Mugt Gelsin является цифровой посреднической платформой, объединяющей рестораны и клиентов. Mugt Gelsin не является производителем еды, рестораном или курьерской службой доставки. Платформа осуществляет исключительно технологическую передачу заказа Пользователя в выбранное заведение."
                    : "Mugt Gelsin, diňe restoranlar bilen müşderileri birleşdirýän sanly aralykçy platformadyr. Mugt Gelsin iýmit taýýarlaýjy, restoran ýa-da kuryer (dostawka) kompaniýasy däldir. Platforma diňe Ulanyjynyň sargydyny restorana tehnologik taýdan ýetirmek hyzmatyny amala aşyrýar."
              ),
              _buildSectionTitle(isRu ? "3. Ограничение ответственности" : "3. Jogapkärçiligiň Çäklendirilişi"),
              _buildSectionText(
                isRu
                    ? "В заказах, оформленных через Платформу;\nа) Качество, состав, гигиена, безопасность и правильность приготовления блюд;\nб) Своевременная, безопасная и полная доставка заказа клиенту находятся исключительно под ответственностью ресторана, приготовившего заказ.\n\nMugt Gelsin не несет прямой юридической или материальной ответственности за возможные задержки, утрату, остывание блюд или иной ущерб при доставке."
                    : "Platformanyň üsti bilen edilen sargytlarda;\na) Naharyň hili, düzümi, gigiýenasy, saglyga zyýansyzlygy we dogry taýýarlanmagy,\nb) Sargydyň müşderä wagtynda, howpsuz we doly ýagdaýda eltip berilmegi (dostawka) doly we diňe sargydy taýýarlan restoranyň jogapkärçiligindedir.\n\nMugt Gelsin kuryer hyzmatyny amala aşyrmaýandygy sebäpli, naharyň eltip berilmeginde ýüze çykyp biljek gijä galmalar, ýitgiler, sowamak ýa-da islendik zyýan üçin kanuny we maddy taýdan göni jogapkärçilik çekmeýär."
              ),
              _buildSectionTitle(isRu ? "4. Оплата и возврат" : "4. Tölegler we Yzyna Gaýtarma"),
              _buildSectionText(
                isRu
                    ? "При оформлении заказа Пользователь может производить оплату наличными или банковской картой. Отмена или возврат заказа, приготовление которого уже начато, возможны только с согласия заведения. Mugt Gelsin не гарантирует возвраты, не подтвержденные заведением."
                    : "Ulanyjy sargyt edende tölegleri nagt ýa-da onlaýn usulda amala aşyryp biler. Taýýarlanyp başlanan sargytlary ýatyrmak (otmen etmek) ýa-da yzyna gaýtarmak (wozwrat) diňe restoranyň tassyklamagy bilen mümkindir. Mugt Gelsin, restoran tarapyndan kabul edilmedik yzyna gaýtarmalar üçin kepillik bermeýär."
              ),
              _buildSectionTitle(isRu ? "5. Право изменения соглашения" : "5. Şertnamany Üýtgetmek Hukugy"),
              _buildSectionText(
                isRu
                    ? "Компания Mugt Gelsin оставляет за собой право в одностороннем порядке изменять, обновлять и дополнять условия настоящего соглашения при запуске собственной курьерской службы или магазинов, а также при добавлении новых услуг без предварительного уведомления. Изменения вступают в силу с момента их публикации на Платформе. Продолжая использовать приложение, Пользователь считается принявшим обновленные условия."
                    : "Mugt Gelsin kompaniýasy, geljekde öz kuryer ulgamyny ýa-da öz dükanlaryny (marketlerini) işe girizen ýagdaýynda ýa-da beýleki täze hyzmatlar goşulanda, öňünden habar bermezden bu şertnamanyň maddalaryny tek taraplaýyn üýtgetmek, täzelemek we goşmaçalar girizmek hukugyny özünde saklaýar. Üýtgedilen şertnama, Platformada yglan edilen pursadyndan güýje girýär. Ulanyjy, programmany ulanmagy dowam etdirmek bilen täze şertleri kabul eden hasaplanýar."
              ),
              _buildSectionTitle(isRu ? "6. Разрешение споров" : "6. Dawa-jenjelleri Çözmek"),
              _buildSectionText(
                isRu
                    ? "Любые разногласия, вытекающие из настоящего соглашения, регулируются законодательством Туркменистана.\n\nРегистрируясь в приложении «Mugt Gelsin» и оформляя заказ, Пользователь подтверждает, что прочитал, понял и полностью принял все условия данного соглашения."
                    : "Bu şertnamadan gelip çykyp biljek islendik düşünişmezliklerde Türkmenistanyň kanunçylygy we kazyýetleri esas alynýar.\n\nUlanyjy, \"Mugt Gelsin\" programmasynda hasap açyp we sargyt edip, bu şertnamanyň ähli maddalaryny okandygyny, düşünendigini we doly kabul edendigini tassyklaýar."
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 16.0, bottom: 8.0),
      child: Text(
        title,
        style: GoogleFonts.inter(
          fontWeight: FontWeight.bold,
          fontSize: 16,
          color: const Color(0xFF2B0F6B),
        ),
      ),
    );
  }

  Widget _buildSectionText(String text) {
    return Text(
      text,
      style: GoogleFonts.inter(
        fontSize: 14,
        color: Colors.grey.shade700,
        height: 1.5,
      ),
    );
  }
}
