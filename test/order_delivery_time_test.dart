import 'package:flutter_test/flutter_test.dart';

(int, int) parseDeliveryRange(String raw) {
  final numbers = RegExp(r'\d+')
      .allMatches(raw)
      .map((m) => int.tryParse(m.group(0)!))
      .whereType<int>()
      .toList();
  if (numbers.length >= 2) {
    final a = numbers[0];
    final b = numbers[1];
    final minVal = a <= b ? a : b;
    final maxVal = a <= b ? b : a;
    return (minVal, maxVal);
  } else if (numbers.length == 1) {
    final a = numbers[0];
    return ((a - 5).clamp(5, 120), a + 5);
  }
  return (25, 35);
}

void main() {
  group('Delivery Time Parsing Tests', () {
    test('Parses range format "30-45 dk"', () {
      final (min, max) = parseDeliveryRange('30-45 dk');
      expect(min, 30);
      expect(max, 45);
    });

    test('Parses range format "40 - 50 min"', () {
      final (min, max) = parseDeliveryRange('40 - 50 min');
      expect(min, 40);
      expect(max, 50);
    });

    test('Parses range format "20 - 30 мин"', () {
      final (min, max) = parseDeliveryRange('20 - 30 мин');
      expect(min, 20);
      expect(max, 30);
    });

    test('Parses single number "45 min"', () {
      final (min, max) = parseDeliveryRange('45 min');
      expect(min, 40);
      expect(max, 50);
    });

    test('Fallback to default 25-35 on invalid or empty string', () {
      final (min, max) = parseDeliveryRange('');
      expect(min, 25);
      expect(max, 35);
    });
  });
}
