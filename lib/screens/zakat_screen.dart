import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/zakat.dart';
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
      helpText: 'متى ملكت النصاب؟',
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
      appBar: libyanAppBar('حاسبة الزكاة'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          const PriceStatusBanner(),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'النصاب اليوم',
                  style: TextStyle(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'الذهب: ${goldNisabGrams.toInt()} غرام عيار 24 ≈ ${s.hasPrices ? lyd(goldNisabGrams * s.pureGoldGram) : '—'}',
                ),
                const SizedBox(height: 4),
                Text(
                  'الفضة: ${silverNisabGrams.toInt()} غرام فضة صافية ≈ ${s.hasPrices ? lyd(silverNisabGrams * s.pureSilverGram) : '—'}',
                ),
              ],
            ),
          ),
          const SectionTitle('وزن الذهب عندك'),
          for (final e in _gold.entries) ...[
            NumberField(
              label: 'ذهب عيار ${e.key}',
              suffix: 'غرام',
              controller: e.value,
              onChanged: upd,
            ),
            const SizedBox(height: 10),
          ],
          const SectionTitle('وزن الفضة عندك'),
          NumberField(
            label: 'فضة 999',
            suffix: 'غرام',
            controller: _silver[0.999]!,
            onChanged: upd,
          ),
          const SizedBox(height: 10),
          NumberField(
            label: 'فضة 925',
            suffix: 'غرام',
            controller: _silver[0.925]!,
            onChanged: upd,
          ),
          const SectionTitle('النتيجة'),
          AppCard(
            highlight: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ذهب صافٍ: ${grams(r.pureGoldGrams)}  ·  فضة صافية: ${grams(r.pureSilverGrams)}',
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 10),
                if (!r.isDue)
                  const Text(
                    'لم تبلغ النصاب — لا زكاة عليك الآن',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  )
                else ...[
                  const Text(
                    'الزكاة الواجبة (2.5%)',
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
                    Text('أو ${grams(r.goldZakatGrams)} من الذهب الصافي'),
                ],
              ],
            ),
          ),
          const SectionTitle('تذكير الحول'),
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
          const InfoNote(
            'ذهب الزينة الذي تلبسه المرأة: جمهور العلماء ومنهم المالكية (المذهب السائد في ليبيا) يرون أنه لا زكاة فيه، '
            'وأوجبها الحنفية. أدخل هنا ذهب الادخار، واسأل أهل العلم في حالتك.',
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
      return const Text(
        'اضغط لتحديد تاريخ امتلاكك للنصاب، وسنحسب لك موعد الزكاة (بعد سنة هجرية)',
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
          'موعد الزكاة: ${f.format(due)}',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          left > 0 ? 'باقي $left يوماً' : 'حان موعد الزكاة',
          style: const TextStyle(color: AppColors.accent),
        ),
      ],
    );
  }
}
