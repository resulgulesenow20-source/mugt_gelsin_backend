/// Restoran panelinden gelen iptal sebeplerini müşterinin diline çevirir.
/// Sebep restoranın dilinde (tm/ru/tr) kaydedildiği için, bilinen
/// şablonlar eşleştirilip seçili dile göre döndürülür.
class CancelReasonTranslator {
  static const List<Map<String, String>> _reasons = [
    {
      'tm': 'Önümler / goşundylar tükendi (Stokda ýok)',
      'ru': 'Товары / ингредиенты закончились (Нет на складе)',
      'tr': 'Ürünler veya malzemeler tükendi (Stokta yok)',
    },
    {
      'tm': 'Restoran häzir aşa meşgul (Sargyt kabul edip bilemzok)',
      'ru': 'Ресторан сейчас сильно загружен (Не можем принять)',
      'tr': 'Restoran şu an aşırı yoğun (Sipariş kabul edemiyoruz)',
    },
    {
      'tm': 'Dükanyň iş wagty gutardy (Ýapylýarys)',
      'ru': 'Рабочее время заведения закончилось (Закрываемся)',
      'tr': 'İşletmenin mesai saati bitti (Kapanıyoruz)',
    },
    {
      'tm': 'Müşderi bilen habarlaşyp bolmady (Jogap bermeýär)',
      'ru': 'Не удалось связаться с клиентом (Не отвечает)',
      'tr': 'Müşteriyle iletişim kurulamadı (Cevap vermiyor)',
    },
    {
      'tm': 'Müşderiniň salgysy eltip bermek zolagyndan daşarda',
      'ru': 'Адрес доставки клиента вне зоны обслуживания',
      'tr': 'Müşteri adresi teslimat bölgesi dışında',
    },
  ];

  /// [lang]: 'TM', 'RU' veya 'TR'
  static String translate(String reason, String lang) {
    final trimmed = reason.trim();
    final key = lang.toLowerCase();
    for (final map in _reasons) {
      if (map.values.any((v) => v.trim() == trimmed)) {
        return map[key] ?? map['tm']!;
      }
    }
    return trimmed; // Özel yazılmış sebep - olduğu gibi göster
  }
}
