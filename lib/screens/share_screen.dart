import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../core/pricing.dart';
import '../l10n.dart';
import '../widgets/common.dart';

/// Public link printed on the image.
/// Set by the web build from the Pages settings; wazna.ly by default.
const shareLink = String.fromEnvironment('SITE', defaultValue: 'wazna.ly');

/// Size of the post in logical pixels; captured at ×3 → 1080×1350,
/// the 4:5 portrait size Facebook and Instagram show largest in the feed.
const _postSize = Size(360, 450);
const _pixelRatio = 3.0;

/// Fixed light fabric colours, so the image looks the same in dark mode.
class _C {
  static const burgundy = Color(0xFF7B1E2B);
  static const burgundyDeep = Color(0xFF55121D);
  static const paper = Color(0xFFF3EEE6);
  static const card = Color(0xFFFCFAF6);
  static const line = Color(0xFFE2D9D2);
  static const ink = Color(0xFF1F1517);
  static const muted = Color(0xFF6E6265);
  static const gold = Color(0xFFD4A537);
  static const goldDeep = Color(0xFF9A7217);
  static const highlight = Color(0xFFF0DEE0);
  static const cream = Color(0xFFFBF1DE);
}

const _monthsAr = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];
const _monthsEn = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
const _daysAr = [
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];
const _daysEn = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// "الثلاثاء 15 ديسمبر 2026" / "Tuesday 15 December 2026".
String longDate(DateTime d) => Lang.en
    ? '${_daysEn[d.weekday - 1]} ${d.day} ${_monthsEn[d.month - 1]} ${d.year}'
    : '${_daysAr[d.weekday - 1]} ${d.day} ${_monthsAr[d.month - 1]} ${d.year}';

/// Screen that previews today's prices as a post image and shares it.
class ShareScreen extends StatefulWidget {
  const ShareScreen({super.key});

  @override
  State<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends State<ShareScreen> {
  final _key = GlobalKey();
  bool _busy = false;

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      final boundary =
          _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: _pixelRatio);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final now = DateTime.now();
      final name =
          'wazna-${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}.png';
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              data!.buffer.asUint8List(),
              name: name,
              mimeType: 'image/png',
            ),
          ],
          fileNameOverrides: [name],
          text: tr(
            'أسعار الذهب اليوم في ليبيا 🟡 تابع الأسعار المحدّثة على وزنة: https://$shareLink',
            "Today's gold prices in Libya 🟡 Live prices on Wazna: https://$shareLink",
          ),
          downloadFallbackEnabled: true,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'تعذّر تجهيز الصورة، حاول مرة أخرى',
                'Could not make the image, try again',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      appBar: libyanAppBar(tr('صورة أسعار اليوم', "Today's prices image")),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Text(
            tr(
              'صورة جاهزة للنشر على فيسبوك وإنستغرام وواتساب، فيها أسعار اليوم ورابط وزنة.',
              'A ready-to-post image for Facebook, Instagram and WhatsApp with today\'s prices and the Wazna link.',
            ),
            style: TextStyle(color: AppColors.muted, height: 1.5),
          ),
          const SizedBox(height: 14),
          if (!s.hasPrices)
            InfoNote(
              tr(
                'لا توجد أسعار بعد. حدّث الأسعار أولاً من الصفحة الرئيسية.',
                'No prices yet. Refresh the prices on the main screen first.',
              ),
            )
          else ...[
            Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: FittedBox(
                  child: RepaintBoundary(
                    key: _key,
                    child: PricePost(
                      pureGold: s.pureGoldGram,
                      pureSilver: s.pureSilverGram,
                      usdToLyd: s.usdToLyd,
                      date: DateTime.now(),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _busy ? null : _share,
              icon: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.ios_share),
              label: Text(
                tr('مشاركة أو حفظ الصورة', 'Share or save the image'),
              ),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
            ),
            const SizedBox(height: 12),
            InfoNote(
              tr(
                'الأسعار في الصورة هي أسعار هذه اللحظة. حدّث الأسعار قبل النشر لتكون دقيقة.',
                'The image shows the prices right now. Refresh before posting so they are current.',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The 360×450 post itself (exported at 1080×1350).
class PricePost extends StatelessWidget {
  const PricePost({
    super.key,
    required this.pureGold,
    required this.pureSilver,
    required this.usdToLyd,
    required this.date,
  });
  final double pureGold;
  final double pureSilver;
  final double usdToLyd;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final karats = goldKarats.where((k) => k.karat >= 18).toList();
    final lira = pureGold * liraKarat / 24 * liraWeightGrams;
    return SizedBox.fromSize(
      size: _postSize,
      child: DefaultTextStyle(
        style: const TextStyle(fontFamily: 'Almarai', color: _C.ink),
        child: ColoredBox(
          color: _C.paper,
          child: Column(
            children: [
              // Header
              Container(
                width: double.infinity,
                color: _C.burgundy,
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
                child: Row(
                  children: [
                    const Text(
                      'وزنة',
                      style: TextStyle(
                        fontFamily: 'ArefRuqaa',
                        fontSize: 38,
                        height: 1.1,
                        fontWeight: FontWeight.w700,
                        color: _C.cream,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            tr(
                              'أسعار الذهب اليوم في ليبيا',
                              "Today's gold prices in Libya",
                            ),
                            style: const TextStyle(
                              color: _C.cream,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            longDate(date),
                            style: const TextStyle(
                              color: _C.gold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const EmbroideryBand(height: 14, background: _C.burgundy),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: _postSize.width,
                    child: Column(
                      children: [
                        // Gold karats
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                          child: Container(
                            decoration: BoxDecoration(
                              color: _C.card,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: _C.line),
                            ),
                            child: Column(
                              children: [
                                for (var i = 0; i < karats.length; i++)
                                  _KaratRow(
                                    karat: karats[i],
                                    price: pureGold * karats[i].purity,
                                    highlight: karats[i].karat == 21,
                                    last: i == karats.length - 1,
                                  ),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                          child: Text(
                            tr(
                              'سعر الغرام بالدينار الليبي، دون المصنعية',
                              'Price per gram in Libyan dinars, without workmanship',
                            ),
                            style: const TextStyle(
                              color: _C.muted,
                              fontSize: 9.5,
                            ),
                          ),
                        ),
                        // Lira, silver, dollar
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                          child: Row(
                            children: [
                              _Tile(
                                tr('الليرة الذهبية', 'Gold lira'),
                                lyd(lira),
                              ),
                              const SizedBox(width: 6),
                              _Tile(
                                tr('غرام الفضة', 'Silver gram'),
                                lyd(pureSilver, decimals: true),
                              ),
                              const SizedBox(width: 6),
                              _Tile(
                                tr('الدولار (موازي)', 'Dollar (market)'),
                                lyd(usdToLyd, decimals: true),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const GhadamesBand(height: 9),
              Container(
                width: double.infinity,
                color: _C.burgundyDeep,
                padding: const EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 12,
                ),
                child: Column(
                  children: [
                    Text(
                      tr(
                        'الأسعار المحدّثة على مدار اليوم',
                        'Live prices all day',
                      ),
                      style: const TextStyle(color: _C.cream, fontSize: 10.5),
                    ),
                    const SizedBox(height: 2),
                    const Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        shareLink,
                        style: TextStyle(
                          color: _C.gold,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KaratRow extends StatelessWidget {
  const _KaratRow({
    required this.karat,
    required this.price,
    required this.highlight,
    required this.last,
  });
  final GoldKarat karat;
  final double price;
  final bool highlight;
  final bool last;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    decoration: BoxDecoration(
      color: highlight ? _C.highlight : null,
      border: last ? null : const Border(bottom: BorderSide(color: _C.line)),
    ),
    child: Row(
      children: [
        Container(
          width: 8,
          height: 8,
          margin: const EdgeInsetsDirectional.only(end: 10),
          transform: Matrix4.rotationZ(0.785398),
          transformAlignment: Alignment.center,
          color: highlight ? _C.burgundy : _C.gold,
        ),
        Text(
          tr('عيار ${karat.karat}', '${karat.karat}k'),
          style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(width: 6),
        Text(
          karat.stamp,
          style: const TextStyle(color: _C.muted, fontSize: 11),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              lyd(price),
              style: TextStyle(
                fontSize: highlight ? 22 : 19,
                fontWeight: FontWeight.w800,
                color: highlight ? _C.burgundy : _C.goldDeep,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
      decoration: BoxDecoration(
        color: _C.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _C.line),
      ),
      child: Column(
        children: [
          Text(label, style: const TextStyle(color: _C.muted, fontSize: 10)),
          const SizedBox(height: 3),
          FittedBox(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
