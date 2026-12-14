/// Zakat math for gold and silver. Pure functions, easy to test.
library;

/// Nisab: 85 g of pure gold, 595 g of pure silver.
const double goldNisabGrams = 85;
const double silverNisabGrams = 595;
const double zakatRate = 0.025;

/// One lunar (hijri) year in days, used for the hawl reminder.
const int hawlDays = 354;

class ZakatResult {
  const ZakatResult({
    required this.pureGoldGrams,
    required this.pureSilverGrams,
    required this.goldReachesNisab,
    required this.silverReachesNisab,
    required this.goldZakatGrams,
    required this.silverZakatGrams,
    required this.zakatLyd,
  });

  final double pureGoldGrams;
  final double pureSilverGrams;
  final bool goldReachesNisab;
  final bool silverReachesNisab;
  final double goldZakatGrams;
  final double silverZakatGrams;
  final double zakatLyd;

  bool get isDue => goldReachesNisab || silverReachesNisab;
}

/// [goldGramsByKarat] maps karat (24, 21, 18...) to weight in grams.
/// [silverGramsByPurity] maps purity (0.999, 0.925) to weight in grams.
ZakatResult calculateZakat({
  required Map<int, double> goldGramsByKarat,
  required Map<double, double> silverGramsByPurity,
  required double pureGoldGramLyd,
  required double pureSilverGramLyd,
}) {
  var pureGold = 0.0;
  goldGramsByKarat.forEach((k, w) => pureGold += w * k / 24.0);
  var pureSilver = 0.0;
  silverGramsByPurity.forEach((p, w) => pureSilver += w * p);

  final goldDue = pureGold >= goldNisabGrams;
  final silverDue = pureSilver >= silverNisabGrams;
  final goldZ = goldDue ? pureGold * zakatRate : 0.0;
  final silverZ = silverDue ? pureSilver * zakatRate : 0.0;

  return ZakatResult(
    pureGoldGrams: pureGold,
    pureSilverGrams: pureSilver,
    goldReachesNisab: goldDue,
    silverReachesNisab: silverDue,
    goldZakatGrams: goldZ,
    silverZakatGrams: silverZ,
    zakatLyd: goldZ * pureGoldGramLyd + silverZ * pureSilverGramLyd,
  );
}

DateTime hawlDueDate(DateTime start) =>
    start.add(const Duration(days: hawlDays));
