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
        backgroundColor: const Color(0xFF3D1B87),
        elevation: 0,
        title: Text(
          isRu ? "Пользовательское соглашение" : "Ulanyjy şertnamasy",
          style: GoogleFonts.nunito(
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
                isRu ? "GELSIN – ПОЛЬЗОВАТЕЛЬСКОЕ СОГЛАШЕНИЕ" : "GELSIN – ULANYJY ŞERTNAMASY",
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  color: const Color(0xFF130A2A),
                ),
              ),
              const SizedBox(height: 24),
              _buildSectionTitle(isRu ? "1. Стороны и цель соглашения" : "1. Şertnamanyň taraplary we maksady"),
              _buildSectionText(
                isRu
                    ? "Настоящее соглашение заключено между клиентом (далее «Пользователь»), использующим мобильное приложение «Gelsin» (далее «Платформа»), и компанией-оператором Платформы. Целью соглашения является определение правил и условий использования Пользователем услуг официальных партнеров через Платформу, включая Рестораны, Gelsin Market, Gelsin Suw (доставка воды) и Gelsin Taxi."
                    : "Bu şertnama, «Gelsin» sanly ulgamyny (mundan beýläk «Platforma») ulanýan müşderi (mundan beýläk «Ulanyjy») bilen Platformany dolandyrýan hyzmatdaşlyk tarapynyň arasynda baglaşyldy. Şertnamanyň maksady, Ulanyjynyň Platforma arkaly hödürlenýän Restoran, Gelsin Market, Gelsin Suw we Gelsin Taxi ýaly hyzmatdaşlaryň hyzmatlaryndan peýdalanmagynyň düzgünlerini we şertlerini kesgitlemekdir."
              ),
              _buildSectionTitle(isRu ? "2. Роль платформы и услуги" : "2. Platformanyň wezipesi we hyzmatlar"),
              _buildSectionText(
                isRu
                    ? "«Gelsin» является многофункциональной цифровой посреднической платформой, объединяющей пользователей и партнеров-поставщиков услуг. Платформа обеспечивает информационно-технологическое взаимодействие по следующим направлениям:\n• Рестораны: выбор и заказ готовых блюд и напитков;\n• Gelsin Market: заказ продуктов питания, хозяйственных и потребительских товаров;\n• Gelsin Suw: заказ питьевой бутилированной воды и сопутствующих товаров;\n• Gelsin Taxi: информационное связывание пассажиров с водителями-партнерами.\n\nGelsin не является производителем продуктов питания, рестораном, магазином, производителем воды, транспортной компанией или курьерской службой. Платформа выполняет исключительно технологическую функцию передачи заказов и заявок соответствующим партнерам-исполнителям."
                    : "«Gelsin» – müşderiler bilen hyzmatdaşlary (hyzmat edijileri) birleşdirýän köp ugurly sanly aralykçy platformadyr. Platforma aşakdaky ugurlar boýunça maglumat-tehnologik aragatnaşygy üpjün edýär:\n• Restoranlar: Taýyn naharlary we içgileri saýlamak hem-de sargyt etmek;\n• Gelsin Market: Azyk, hojalyk we beýleki harytlary sargyt etmek;\n• Gelsin Suw: Arassa agyz suwuny we gaplanan suw önümlerini sargyt etmek;\n• Gelsin Taxi: Ýolagçy gatnaw hyzmatlary üçin müşderi bilen hyzmatdaş sürüjileri baglanyşdyrmak.\n\nGelsin iýmit öndüriji, restoran, dükan, suw öndüriji, ýolagçy gatnadyjy kärhana ýa-da kuryer gullugy däldir. Platforma diňe Ulanyjy bilen hyzmat edijileriň (restoranlar, marketler, suw paýlaýjylar we taksi sürüjileri) arasynda tehnologik köpri bolup hyzmat edýär."
              ),
              _buildSectionTitle(isRu ? "3. Ограничение ответственности" : "3. Jogapkärçiligiň çäklendirilişi"),
              _buildSectionText(
                isRu
                    ? "В отношении услуг и заказов, оформляемых через Платформу:\nа) Ресторанная продукция: Качество, состав, вкус, термическая обработка, соблюдение санитарных норм и упаковка блюд находятся исключительно в зоне ответственности приготовившего их заведения.\nб) Товары Gelsin Market: Качество, сроки годности, товарный вид, целостность упаковки и соответствие описанию находятся под ответственностью магазина/поставщика.\nв) Продукция Gelsin Suw: Качество питьевой воды, её соответствие санитарно-гигиеническим нормам и чистота возвратной тары гарантируются поставщиком воды.\nг) Доставка курьером: Своевременность, аккуратность и сохранность при транспортировке заказов обеспечиваются соответствующей службой доставки/курьером.\nд) Поездки Gelsin Taxi: Техническое состояние транспортного средства, соблюдение правил дорожного движения, безопасность пассажиров и наличие необходимых разрешительных документов находятся под личной ответственностью водителя.\n\nПлатформа Gelsin не несет прямой материальной и юридической ответственности за действия третьих лиц, возможные задержки, дефекты товаров или ущерб, возникший в процессе оказания услуг со стороны партнеров платформы."
                    : "Platformanyň üsti bilen ýerine ýetirilýän hyzmatlarda we sargytlarda:\na) Naharlar we iýmitler: Naharyň hili, tagamy, düzümi, gigiýenasy, saglyga zyýansyzlygy we gaplanyşy diňe sargydy taýýarlan restoranyň jogapkärçiligindedir.\nb) Market harytlary: Harytlaryň hili, ýaramlylyk möhleti, asyllylygy we haryt gabat gelmegi degişli dükanyň/marketiň jogapkärçiligindedir.\nç) Suw önümleri: Agyz suwunyň arassalygy, hil ülňülerine laýyklygy, gaplaryň arassalygy we gaplanyşy suw paýlaýjy kärhananyň jogapkärçiligindedir.\nd) Eltip bermek (Kuryer) hyzmaty: Sargytlaryň bellenen wagtda, doly we zyýan ýetirilmezden gowşurylmagy eltip beriji hyzmatdaşyň/kuryeriň jogapkärçiligindedir.\ne) Gelsin Taxi gatnawy: Ulag serişdesiniň tehniki taýdan sazlygy, howpsuzlyk kadalarynyň berjaý edilmegi, ýolagçy daşamaga degişli ygtyýarnamalaryň bolmagy we gatnaw wagtyndaky howpsuzlyk gönüden-göni hyzmatdaş sürüjiniň şahsy jogapkärçiligindedir.\n\nGelsin platformasy hyzmat edijileriň we üçünji taraplaryň hereketleri, ýüze çykyp biljek gijä galmalar, eltip bermekdäki bökdençlikler ýa-da harytlaryň/hyzmatlaryň hili üçin göni maddy we hukuk jogapkärçiligini çekmeýär."
              ),
              _buildSectionTitle(isRu ? "4. Оплата и отмена заказов" : "4. Tölegler we yzyna gaýtarmak"),
              _buildSectionText(
                isRu
                    ? "Оплата заказов и услуг может производиться Пользователем наличными средствами или банковскими картами.\n• Заказы из ресторанов и маркетов: Отмена заказа после начала его приготовления или передачи курьеру возможна только по согласованию с заведением/магазином.\n• Заказы Gelsin Suw: Отмена возможна до момента выезда курьера с заказом.\n• Поездки Gelsin Taxi: Заказ поездки может быть отменен до подачи автомобиля. При необоснованной отмене после прибытия автомобиля водителем может быть удержана плата за подачу/ожидание.\n\nПлатформа Gelsin не гарантирует возвраты средств, не подтвержденные самими поставщиками услуг."
                    : "Ulanyjy sargytlaryň we hyzmatlaryň tölegini nagt ýa-da bank kartlary arkaly amala aşyryp biler.\n• Restoran we Market sargytlarynda: Taýýarlanyp başlanan iýmit sargytlaryny ýa-da ýola çykan harytlary ýatyrmak diňe degişli söwda nokadynyň tassyklamagy bilen mümkindir.\n• Gelsin Suw sargytlarynda: Sargyt kuryere berilmezden öň ýatyrylyp bilner.\n• Gelsin Taxi hyzmatynda: Ulag ugramanka sargydy ýatyrmak mümkindir. Sürüji geleninden soň esassyz ýatyrylan ýagdaýynda hyzmatdaş tarapyndan jerime ýa-da ýol tölegi talap edilip bilner.\n\nGelsin, hyzmatdaşlar tarapyndan kabul edilmedik yzyna gaýtarmalar üçin kepillik bermeýär."
              ),
              _buildSectionTitle(isRu ? "5. Право изменения соглашения" : "5. Şertnamany üýtgetmek hukugy"),
              _buildSectionText(
                isRu
                    ? "Компания Gelsin оставляет за собой право в одностороннем порядке вносить изменения, дополнения и обновления в настоящее соглашение без предварительного специального уведомления Пользователя. Новая редакция соглашения вступает в силу с момента ее публикации на Платформе. Продолжение использования приложения Пользователем означает полное согласие с обновленными условиями."
                    : "Gelsin kompaniýasy, hyzmatlary ösdürmek, täze hyzmatlary goşmak ýa-da şertleri kämilleşdirmek maksady bilen bu şertnamanyň düzgünlerini öňünden duýdurmazdan birtaraplaýyn tertipde üýtgetmek, täzelemek we goşmaçalar girizmek hukugyny özünde saklaýar. Üýtgetmeler Platformada çap edilen pursadyndan güýje girýär. Ulanyjy, Platformany ulanmagyny dowam etdirmek bilen täzelenen şertleri kabul edendigini tassyklaýar."
              ),
              _buildSectionTitle(isRu ? "6. Разрешение споров и заключительные положения" : "6. Dawa-jenjelleri çözmek we beýleki şertler"),
              _buildSectionText(
                isRu
                    ? "Все возможные споры и разногласия, возникающие в рамках настоящего соглашения, регулируются в соответствии с действующим законодательством Туркменистана.\n\nРегистрируясь в приложении «Gelsin», оформляя заказ или пользуясь любыми его сервисами, Пользователь подтверждает, что внимательно ознакомился с условиями соглашения, понимает их и безоговорочно принимает их в полном объеме."
                    : "Bu şertnamadan gelip çykýan ähli düşünişmezlikler Türkmenistanyň hereket edýän kanunçylygyna laýyklykda çözülýär.\n\nUlanyjy «Gelsin» programmasynda hasap açmak, hyzmatlardan peýdalanmak ýa-da sargyt bermek bilen, bu şertnamanyň ähli maddalaryny doly okandygyny, düşünendigini we kabul edendigini tassyklaýar."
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
        style: GoogleFonts.nunito(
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
      style: GoogleFonts.nunito(
        fontSize: 14,
        color: Colors.grey.shade700,
        height: 1.5,
      ),
    );
  }
}
