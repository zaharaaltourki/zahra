import 'package:flutter_test/flutter_test.dart';
import 'package:wazna/core/pricing.dart';
import 'package:wazna/core/zakat.dart';

void main() {
  group('pricing', () {
    test('ounce USD converts to pure gram LYD', () {
      // 3110.35 USD/oz = 100 USD/g; at 8 LYD/USD = 800 LYD/g.
      expect(
        pureGramPriceLyd(ounceUsd: 3110.35, usdToLyd: 8),
        closeTo(800, 1e-9),
      );
    });

    test('21k is 87.5% of 24k', () {
      expect(gramPriceAtPurity(800, 21 / 24), closeTo(700, 1e-9));
    });

    test('valuation splits gold value and workmanship', () {
      final v = valuePiece(
        weightGrams: 10,
        karat: 18,
        pureGramPrice: 800,
        workmanshipPerGram: 20,
      );
      expect(v.goldValue, closeTo(6000, 1e-9));
      expect(v.workmanship, closeTo(200, 1e-9));
      expect(v.buyPrice, closeTo(6200, 1e-9));
    });

    test('karat list stamps match purity', () {
      final k21 = goldKarats.firstWhere((k) => k.karat == 21);
      expect(k21.stamp, '875');
      expect(k21.purity, closeTo(0.875, 1e-9));
    });
  });

  group('zakat', () {
    test('below nisab: nothing due', () {
      final r = calculateZakat(
        goldGramsByKarat: {21: 90}, // 78.75 g pure < 85
        silverGramsByPurity: {},
        pureGoldGramLyd: 800,
        pureSilverGramLyd: 10,
      );
      expect(r.pureGoldGrams, closeTo(78.75, 1e-9));
      expect(r.isDue, isFalse);
      expect(r.zakatLyd, 0);
    });

    test('above nisab: 2.5% of pure gold', () {
      final r = calculateZakat(
        goldGramsByKarat: {24: 50, 18: 80}, // 50 + 60 = 110 g pure
        silverGramsByPurity: {},
        pureGoldGramLyd: 800,
        pureSilverGramLyd: 10,
      );
      expect(r.goldReachesNisab, isTrue);
      expect(r.goldZakatGrams, closeTo(2.75, 1e-9));
      expect(r.zakatLyd, closeTo(2200, 1e-9));
    });

    test('silver nisab is independent', () {
      final r = calculateZakat(
        goldGramsByKarat: {},
        silverGramsByPurity: {0.925: 700}, // 647.5 g pure
        pureGoldGramLyd: 800,
        pureSilverGramLyd: 10,
      );
      expect(r.silverReachesNisab, isTrue);
      expect(r.zakatLyd, closeTo(647.5 * 0.025 * 10, 1e-9));
    });

    test('hawl is one lunar year', () {
      expect(
        hawlDueDate(DateTime(2026, 1, 1)),
        DateTime(2026, 1, 1).add(const Duration(days: 354)),
      );
    });
  });
}
