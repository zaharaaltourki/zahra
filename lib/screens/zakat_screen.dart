import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/zakat.dart';
import '../l10n.dart';
import '../widgets/common.dart';

class ZakatScreen extends StatefulWidget {
  const ZakatScreen({super.key});

  @override
  State<ZakatScreen> createState() => _ZakatScreenState();
}

class _ZakatScreenState extends State<ZakatScreen> {
  final _gold = {
    24: TextEditingController(),
    21: TextEditingController(),
    18: TextEditingController(),
  };
  final _silver = {
    0.999: TextEditingController(),
    0.925: TextEditingController(),
  };

  @override
  void dispose() {
    for (final c in [..._gold.values, ..._silver.values]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickHawl() async {
    final s = AppScope.of(context);
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: s.hawlStart ?? now,
      firstDate: DateTime(now.year - 3),
      lastDate: now,
      helpText: tr('متى ملكت النصاب؟', 'When did you reach the nisab?'),
    );
    if (d != null) await s.setHawlStart(d);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final r = calculateZakat(
      goldGramsByKarat: _gold.map((k, c) => MapEntry(k, parseNum(c.text))),
      silverGramsByPurity: _silver.map((p, c) => MapEntry(p, parseNum(c.text))),
      pureGoldGramLyd: s.pureGoldGram,
      pureSilverGramLyd: s.pureSilverGram,
    );
    void upd(_) => setState(() {});

    return Scaffold(
      appBar: libyanAppBar(tr('حاسبة الزكاة', 'Zakat calculator')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          const PriceStatusBanner(),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('النصاب اليوم', 'Nisab today'),
                  style: TextStyle(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${tr('الذهب: ${goldNisabGrams.toInt()} غرام عيار 24', 'Gold: ${goldNisabGrams.toInt()} g of 24k')} ≈ ${s.hasPrices ? lyd(goldNisabGrams * s.pureGoldGram) : '—'}',
                ),
                const SizedBox(height: 4),
                Text(
                  '${tr('الفضة: ${silverNisabGrams.toInt()} غرام فضة صافية', 'Silver: ${silverNisabGrams.toInt()} g of pure silver')} ≈ ${s.hasPrices ? lyd(silverNisabGrams * s.pureSilverGram) : '—'}',
                ),
              ],
            ),
          ),
          SectionTitle(tr('وزن الذهب عندك', 'Your gold')),
          for (final e in _gold.entries) ...[
            NumberField(
              label: tr('ذهب عيار ${e.key}', '${e.key}k gold'),
              suffix: tr('غرام', 'g'),
              controller: e.value,
              onChanged: upd,
            ),
            const SizedBox(height: 10),
          ],
          SectionTitle(tr('وزن الفضة عندك', 'Your silver')),
          NumberField(
            label: tr('فضة 999', 'Silver 999'),
            suffix: tr('غرام', 'g'),
            controller: _silver[0.999]!,
            onChanged: upd,
          ),
          const SizedBox(height: 10),
          NumberField(
            label: tr('فضة 925', 'Silver 925'),
            suffix: tr('غرام', 'g'),
            controller: _silver[0.925]!,
            onChanged: upd,
          ),
          SectionTitle(tr('النتيجة', 'Result')),
          AppCard(
            highlight: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(
                    'ذهب صافٍ: ${grams(r.pureGoldGrams)}  ·  فضة صافية: ${grams(r.pureSilverGrams)}',
                    'Pure gold: ${grams(r.pureGoldGrams)}  ·  pure silver: ${grams(r.pureSilverGrams)}',
                  ),
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 10),
                if (!r.isDue)
                  Text(
                    tr(
                      'لم تبلغ النصاب — لا زكاة عليك الآن',
                      'Below the nisab — no zakat due now',
                    ),
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  )
                else ...[
                  Text(
                    tr('الزكاة الواجبة (2.5%)', 'Zakat due (2.5%)'),
                    style: TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    lyd(r.zakatLyd),
                    style: const TextStyle(
                      color: AppColors.accent,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (r.goldZakatGrams > 0)
                    Text(
                      tr(
                        'أو ${grams(r.goldZakatGrams)} من الذهب الصافي',
                        'or ${grams(r.goldZakatGrams)} of pure gold',
                      ),
                    ),
                ],
              ],
            ),
          ),
          SectionTitle(tr('تذكير الحول', 'Hawl reminder')),
          AppCard(
            onTap: _pickHawl,
            child: Row(
              children: [
                const GoldIcon(Icons.event),
                const SizedBox(width: 14),
                Expanded(child: _HawlText(start: s.hawlStart)),
                if (s.hawlStart != null)
                  IconButton(
                    onPressed: () => s.setHawlStart(null),
                    icon: const Icon(Icons.close, color: AppColors.muted),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          InfoNote(
            tr(
              'ذهب الزينة الذي تلبسه المرأة: جمهور العلماء ومنهم المالكية (المذهب السائد في ليبيا) يرون أنه لا زكاة فيه، '
                  'وأوجبها الحنفية. أدخل هنا ذهب الادخار، واسأل أهل العلم في حالتك.',
              'Jewellery a woman wears: most scholars, including the Maliki school followed in Libya, say no zakat is due on it, '
                  'while the Hanafi school says it is. Enter your savings gold here, and ask a scholar about your own case.',
            ),
          ),
        ],
      ),
    );
  }
}

class _HawlText extends StatelessWidget {
  const _HawlText({required this.start});
  final DateTime? start;

  @override
  Widget build(BuildContext context) {
    if (start == null) {
      return Text(
        tr(
          'اضغط لتحديد تاريخ امتلاكك للنصاب، وسنحسب لك موعد الزكاة (بعد سنة هجرية)',
          'Tap to set the date you reached the nisab, and we will work out when zakat is due (one lunar year later)',
        ),
        style: TextStyle(height: 1.5),
      );
    }
    final due = hawlDueDate(start!);
    final left = due.difference(DateTime.now()).inDays;
    final f = DateFormat('yyyy/MM/dd');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('موعد الزكاة: ${f.format(due)}', 'Zakat due: ${f.format(due)}'),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          left > 0
              ? tr('باقي $left يوماً', '$left days left')
              : tr('حان موعد الزكاة', 'Zakat is due now'),
          style: const TextStyle(color: AppColors.accent),
        ),
      ],
    );
  }
}
