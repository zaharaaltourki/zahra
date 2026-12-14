/// Pure price math. No I/O, so it is easy to test.
library;

import '../l10n.dart';

const double gramsPerTroyOunce = 31.1035;

/// A gold karat and its purity (fraction of pure gold).
class GoldKarat {
  const GoldKarat(this.karat, this.stamp, this.noteAr, this.noteEn);

  final int karat;

  /// The number stamped on the piece (e.g. 875 for 21k).
  final String stamp;

  /// Short description for beginners, in Arabic and English.
  final String noteAr;
  final String noteEn;
  String get note => tr(noteAr, noteEn);

  double get purity => karat / 24.0;
}

const List<GoldKarat> goldKarats = [
  GoldKarat(
    24,
    '999',
    'ذهب صافٍ تقريباً — سبائك وأونصات، طري ولا يُستعمل كثيراً في الحُلي',
    'Almost pure gold — bars and coins; soft, so rarely used for jewellery',
  ),
  GoldKarat(
    22,
    '916',
    'يُستعمل في الليرات الذهبية وبعض الحُلي',
    'Used in gold liras and some jewellery',
  ),
  GoldKarat(
    21,
    '875',
    'الأكثر انتشاراً في حُلي الأعراس والمحلات',
    'The most common for wedding jewellery and in shops',
  ),
  GoldKarat(
    18,
    '750',
    'أقوى وأرخص — منتشر في الحُلي الحديثة والإيطالي',
    'Stronger and cheaper — common in modern and Italian jewellery',
  ),
  GoldKarat(
    14,
    '585',
    'أقل نقاوة — أرخص ثمناً وأكثر صلابة',
    'Lower purity — cheaper and harder',
  ),
];

/// Silver grade and purity.
class SilverGrade {
  const SilverGrade(this.stamp, this.purity, this.noteAr, this.noteEn);
  final String stamp;
  final double purity;
  final String noteAr;
  final String noteEn;
  String get note => tr(noteAr, noteEn);
}

const List<SilverGrade> silverGrades = [
  SilverGrade('999', 0.999, 'فضة صافية — سبائك', 'Pure silver — bars'),
  SilverGrade(
    '925',
    0.925,
    'فضة استرليني — الحُلي والأواني',
    'Sterling silver — jewellery and tableware',
  ),
];

/// Gold lira (English sovereign): 7.988 g at 22k.
const double liraWeightGrams = 7.988;
const int liraKarat = 22;

/// Converts a USD per troy ounce price to LYD per gram of pure metal.
double pureGramPriceLyd({required double ounceUsd, required double usdToLyd}) {
  return ounceUsd / gramsPerTroyOunce * usdToLyd;
}

/// Price of one gram at a given purity.
double gramPriceAtPurity(double pureGramPrice, double purity) =>
    pureGramPrice * purity;

/// Result of valuing a piece of gold.
class Valuation {
  const Valuation({required this.goldValue, required this.workmanship});

  /// What the metal itself is worth (roughly what a shop pays when you sell).
  final double goldValue;

  /// Total workmanship fee (المصنعية), paid when buying only.
  final double workmanship;

  /// What you would pay a shop to buy it.
  double get buyPrice => goldValue + workmanship;
}

Valuation valuePiece({
  required double weightGrams,
  required int karat,
  required double pureGramPrice,
  double workmanshipPerGram = 0,
}) {
  final gold = weightGrams * pureGramPrice * karat / 24.0;
  return Valuation(
    goldValue: gold,
    workmanship: weightGrams * workmanshipPerGram,
  );
}
