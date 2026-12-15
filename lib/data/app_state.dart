import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/pricing.dart';
import '../l10n.dart';
import '../site_texts.dart';

/// Where prices come from.
///  - Gold and silver ounce prices in USD: gold-api.com (free, no key).
///  - Black-market USD→LYD rate: config/rates.json in this repository,
///    which the owner updates. The user can also override it in Settings.
class PriceSources {
  static const goldUrl = 'https://api.gold-api.com/price/XAU';
  static const silverUrl = 'https://api.gold-api.com/price/XAG';
  static const rateUrl =
      'https://raw.githubusercontent.com/zaharaaltourki/zahra/main/config/rates.json';

  /// Announcement set by the owner in the admin page (wazna.ly/admin).
  static const siteUrl =
      'https://raw.githubusercontent.com/zaharaaltourki/zahra/main/config/site.json';
}

/// A short message from the owner shown at the top of the prices page.
class Announcement {
  const Announcement({required this.ar, required this.en});
  final String ar;
  final String en;

  /// Text in the current language (falls back to the other one).
  String get text =>
      Lang.en ? (en.isNotEmpty ? en : ar) : (ar.isNotEmpty ? ar : en);

  /// Reads config/site.json; null when there is nothing to show.
  static Announcement? fromJson(Map<String, dynamic> body) {
    final a = body['announcement'];
    if (a is! Map || a['enabled'] != true) return null;
    final ar = '${a['ar'] ?? ''}'.trim();
    final en = '${a['en'] ?? ''}'.trim();
    if (ar.isEmpty && en.isEmpty) return null;
    return Announcement(ar: ar, en: en);
  }
}

/// Used when the app has never fetched a rate and the rate file is unreachable.
const double fallbackUsdToLyd = 11.8;

/// Demo data for screenshots and offline web previews: --dart-define=DEMO=true
const bool demoMode = bool.fromEnvironment('DEMO');

class AppState extends ChangeNotifier {
  AppState({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  SharedPreferences? _prefs;

  double? goldOunceUsd;
  double? silverOunceUsd;
  double?
  previousGoldOunceUsd; // price saved ~a day earlier, for the daily note
  double remoteRate = fallbackUsdToLyd;
  DateTime? remoteRateDate;

  /// Day the updater last checked the channels (even if the rate was the same).
  DateTime? rateCheckedAt;

  /// The owner set the rate by hand in the admin page.
  bool rateSetByOwner = false;

  /// Owner's announcement, if any.
  Announcement? announcement;

  /// The automatic rate is more than 2 days old: warn that it may be out of date.
  bool get rateStale =>
      manualRate == null &&
      !rateSetByOwner &&
      remoteRateDate != null &&
      DateTime.now().difference(remoteRateDate!) > const Duration(days: 2);
  double? manualRate; // user override
  DateTime? updatedAt;
  bool loading = false;
  bool _failed = false;

  /// Message shown when the last refresh failed, in the current language.
  String? get error {
    if (!_failed) return null;
    return hasPrices
        ? tr(
            'تعذر التحديث — نعرض آخر أسعار محفوظة',
            'Could not update — showing the last saved prices',
          )
        : tr(
            'تعذر جلب الأسعار. تأكد من الاتصال بالإنترنت ثم حاول مجدداً.',
            'Could not load prices. Check your internet connection and try again.',
          );
  }

  /// 'ar' or 'en'. Arabic by default; the user can switch in Settings.
  String lang = 'ar';
  bool get isEnglish => lang == 'en';

  /// Look of the app: 'light' (default) or 'dark'.
  String themeMode = 'light';

  // Zakat inputs persist so the reminder survives restarts.
  DateTime? hawlStart;

  double get usdToLyd => manualRate ?? remoteRate;
  bool get hasPrices => goldOunceUsd != null;

  double get pureGoldGram =>
      pureGramPriceLyd(ounceUsd: goldOunceUsd ?? 0, usdToLyd: usdToLyd);
  double get pureSilverGram =>
      pureGramPriceLyd(ounceUsd: silverOunceUsd ?? 0, usdToLyd: usdToLyd);

  double goldGram(int karat) => pureGoldGram * karat / 24.0;
  double silverGram(double purity) => pureSilverGram * purity;

  /// Change since the price saved about a day ago, as a fraction (0.01 = 1%).
  double? get dailyChange {
    if (previousGoldOunceUsd == null || goldOunceUsd == null) return null;
    return (goldOunceUsd! - previousGoldOunceUsd!) / previousGoldOunceUsd!;
  }

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    lang = _prefs!.getString('lang') ?? 'ar';
    // Older versions also had 'system' (follow the phone); that is light now.
    themeMode = _prefs!.getString('theme') == 'dark' ? 'dark' : 'light';
    Lang.en = isEnglish;
    final p = _prefs!;
    goldOunceUsd = p.getDouble('gold');
    silverOunceUsd = p.getDouble('silver');
    previousGoldOunceUsd = p.getDouble('goldPrev');
    remoteRate = p.getDouble('remoteRate') ?? fallbackUsdToLyd;
    manualRate = p.getDouble('manualRate');
    final u = p.getString('updatedAt');
    updatedAt = u == null ? null : DateTime.tryParse(u);
    final r = p.getString('remoteRateDate');
    remoteRateDate = r == null ? null : DateTime.tryParse(r);
    final c = p.getString('rateCheckedAt');
    rateCheckedAt = c == null ? null : DateTime.tryParse(c);
    final h = p.getString('hawlStart');
    hawlStart = h == null ? null : DateTime.tryParse(h);
    if (demoMode && goldOunceUsd == null) {
      goldOunceUsd = 4200;
      silverOunceUsd = 52;
      previousGoldOunceUsd = 4188;
      updatedAt = DateTime.now();
    }
    notifyListeners();
    await refresh();
  }

  Future<void> refresh() async {
    if (loading) return;
    loading = true;
    _failed = false;
    notifyListeners();
    try {
      final results = await Future.wait([
        _fetchPrice(PriceSources.goldUrl),
        _fetchPrice(PriceSources.silverUrl),
      ]);
      _rollPrevious(results[0]);
      goldOunceUsd = results[0];
      silverOunceUsd = results[1];
      updatedAt = DateTime.now();
      await _prefs?.setDouble('gold', goldOunceUsd!);
      await _prefs?.setDouble('silver', silverOunceUsd!);
      await _prefs?.setString('updatedAt', updatedAt!.toIso8601String());
    } catch (e) {
      _failed = true;
    }
    try {
      await _fetchRate();
    } catch (_) {
      // Keep the last saved rate.
    }
    try {
      await _fetchSite();
    } catch (_) {
      // No announcement this time.
    }
    loading = false;
    notifyListeners();
  }

  /// Keep a price from roughly a day ago to describe today's movement.
  void _rollPrevious(double newGold) {
    final p = _prefs;
    if (p == null) return;
    final savedAt = DateTime.tryParse(p.getString('goldPrevAt') ?? '');
    if (savedAt == null || DateTime.now().difference(savedAt).inHours >= 20) {
      final base = goldOunceUsd ?? newGold;
      previousGoldOunceUsd = base;
      p.setDouble('goldPrev', base);
      p.setString('goldPrevAt', DateTime.now().toIso8601String());
    }
  }

  Future<double> _fetchPrice(String url) async {
    final res = await _client
        .get(Uri.parse(url))
        .timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final price = (body['price'] as num?)?.toDouble();
    if (price == null || price <= 0) throw Exception('bad price');
    return price;
  }

  Future<void> _fetchRate() async {
    final res = await _client
        .get(Uri.parse(PriceSources.rateUrl))
        .timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) return;
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final rate = (body['usd_lyd_black_market'] as num?)?.toDouble();
    if (rate == null || rate <= 0) return;
    remoteRate = rate;
    rateSetByOwner = body['manual'] == true;
    remoteRateDate = DateTime.tryParse('${body['updated_at']}');
    rateCheckedAt = DateTime.tryParse('${body['checked_at']}');
    await _prefs?.setDouble('remoteRate', rate);
    if (rateCheckedAt != null) {
      await _prefs?.setString(
        'rateCheckedAt',
        rateCheckedAt!.toIso8601String(),
      );
    }
    if (remoteRateDate != null) {
      await _prefs?.setString(
        'remoteRateDate',
        remoteRateDate!.toIso8601String(),
      );
    }
  }

  Future<void> _fetchSite() async {
    final res = await _client
        .get(Uri.parse(PriceSources.siteUrl))
        .timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) return;
    final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    announcement = Announcement.fromJson(body);
    SiteTexts.overrides = SiteTexts.parse(body['texts']);
  }

  Future<void> setManualRate(double? rate) async {
    manualRate = rate;
    if (rate == null) {
      await _prefs?.remove('manualRate');
    } else {
      await _prefs?.setDouble('manualRate', rate);
    }
    notifyListeners();
  }

  Future<void> setThemeMode(String m) async {
    themeMode = m;
    await _prefs?.setString('theme', m);
    notifyListeners();
  }

  Future<void> setLang(String l) async {
    lang = l;
    Lang.en = isEnglish;
    await _prefs?.setString('lang', l);
    notifyListeners();
  }

  Future<void> setHawlStart(DateTime? d) async {
    hawlStart = d;
    if (d == null) {
      await _prefs?.remove('hawlStart');
    } else {
      await _prefs?.setString('hawlStart', d.toIso8601String());
    }
    notifyListeners();
  }
}
