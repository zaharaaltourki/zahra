/// Texts the owner can change from the admin page (wazna.ly/admin).
///
/// Each has its built-in Arabic and English text here. The admin page saves
/// changes in config/site.json under "texts"; the app reads that file live.
/// An empty text there means: use the built-in one.
///
/// web/admin/texts.json must list the same texts (a test checks this).
library;

import 'l10n.dart';

class SiteTextDefault {
  const SiteTextDefault(this.label, this.ar, this.en);
  final String label;
  final String ar;
  final String en;
}

const editableTexts = <String, SiteTextDefault>{
  'prices_note': SiteTextDefault(
    'Prices page: note under the prices',
    'سعر الغرام = السعر العالمي × سعر الدولار في السوق الموازي. سعر المحل يكون أعلى قليلاً بسبب المصنعية — استعمل «التقدير» لحساب السعر الكامل.',
    'Gram price = world price × black-market dollar rate. Shop prices are a little higher because of the making charge — use "Value" to work out the full price.',
  ),
  'rate_info': SiteTextDefault(
    'Settings: how the dollar rate updates',
    'يُحدَّث تلقائياً كل ساعتين من قنوات أسعار الدولار في ليبيا على تيليجرام.',
    'Updated automatically every 2 hours from Libyan dollar-rate channels on Telegram.',
  ),
  'rate_hint': SiteTextDefault(
    'Settings: note about entering your own rate',
    'إذا كان سعر الدولار في سوقك مختلفاً عن السعر هنا، أدخل السعر الذي تعرفه وستتغير كل الأسعار في التطبيق.',
    'If the dollar rate in your market differs from this one, enter the rate you know and every price in the app will change.',
  ),
  'about': SiteTextDefault(
    'Settings: About',
    'أسعار الذهب والفضة العالمية من gold-api.com، وسعر الدولار في السوق الموازي.\n\nموقع وزنة: wazna.ly',
    'World gold and silver prices from gold-api.com, and the black-market dollar rate.\n\nWebsite: wazna.ly',
  ),
  'valuation_note': SiteTextDefault(
    'Valuation: buying and selling note',
    'عند الشراء تدفع قيمة الذهب + المصنعية. عند البيع، المحل غالباً يدفع لك قيمة الذهب فقط (وأحياناً أقل قليلاً)، لأن المصنعية لا تُسترجع. لذلك الذهب الثقيل قليل النقش أفضل للادخار.',
    'When buying you pay the gold value + the making charge. When selling, a shop usually pays only the gold value (sometimes a little less), because the making charge is not refunded. So heavy, plain pieces are better for saving.',
  ),
  'zakat_note': SiteTextDefault(
    'Zakat: jewellery note',
    'ذهب الزينة الذي تلبسه المرأة: جمهور العلماء ومنهم المالكية (المذهب السائد في ليبيا) يرون أنه لا زكاة فيه، وأوجبها الحنفية. أدخل هنا ذهب الادخار، واسأل أهل العلم في حالتك.',
    'Jewellery a woman wears: most scholars, including the Maliki school followed in Libya, say no zakat is due on it, while the Hanafi school says it is. Enter your savings gold here, and ask a scholar about your own case.',
  ),
  'hallmark_intro': SiteTextDefault(
    'Hallmarks: intro',
    'الدمغة رقم صغير محفور على القطعة (غالباً عند القفل أو داخل الخاتم) يدل على العيار. استعمل عدسة مكبرة أو كاميرا الهاتف لقراءته.',
    'The hallmark is a small number stamped on the piece (often by the clasp or inside a ring) that shows the karat. Use a magnifying glass or your phone camera to read it.',
  ),
  'hallmark_note': SiteTextDefault(
    'Hallmarks: awareness note',
    'هذه النصائح للتوعية فقط. الفحص الأكيد يكون عند صائغ موثوق أو بجهاز فحص الذهب.',
    'These tips are for awareness only. A sure test is done by a trusted goldsmith or a gold testing machine.',
  ),
  'share_note': SiteTextDefault(
    'Today\'s prices image: note',
    'الأسعار في الصورة هي أسعار هذه اللحظة. حدّث الأسعار قبل النشر لتكون دقيقة.',
    'The image shows the prices right now. Refresh before posting so they are current.',
  ),
};

/// The owner's changes, from config/site.json. Set by AppState.
class SiteTexts {
  static Map<String, Map<String, String>> overrides = {};

  /// Reads the "texts" part of config/site.json.
  static Map<String, Map<String, String>> parse(Object? texts) {
    final out = <String, Map<String, String>>{};
    if (texts is! Map) return out;
    texts.forEach((key, value) {
      if (key is String && value is Map) {
        out[key] = {
          for (final lang in const ['ar', 'en'])
            if (value[lang] is String &&
                (value[lang] as String).trim().isNotEmpty)
              lang: (value[lang] as String).trim(),
        };
      }
    });
    return out;
  }
}

/// The text for [key] in the current language: the owner's version if set,
/// otherwise the built-in one.
String siteText(String key) {
  final t = editableTexts[key]!;
  final o = SiteTexts.overrides[key]?[Lang.en ? 'en' : 'ar'];
  return o ?? tr(t.ar, t.en);
}
