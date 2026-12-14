import 'package:material_ui/material_ui.dart';

import '../core/pricing.dart';
import '../widgets/common.dart';

class ValuationScreen extends StatefulWidget {
  const ValuationScreen({super.key});

  @override
  State<ValuationScreen> createState() => _ValuationScreenState();
}

class _ValuationScreenState extends State<ValuationScreen> {
  final _weight = TextEditingController();
  final _work = TextEditingController();
  int _karat = 21;

  @override
  void dispose() {
    _weight.dispose();
    _work.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final weight = parseNum(_weight.text);
    final v = valuePiece(
      weightGrams: weight,
      karat: _karat,
      pureGramPrice: s.pureGoldGram,
      workmanshipPerGram: parseNum(_work.text),
    );

    Widget line(String label, String value, {bool big = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: big ? AppColors.text : AppColors.muted,
                fontSize: big ? 17 : 15,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: big ? 24 : 17,
              fontWeight: FontWeight.w800,
              color: big ? AppColors.accent : AppColors.text,
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: libyanAppBar('تقدير قيمة القطعة'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          const PriceStatusBanner(),
          const SectionTitle('١. اختر العيار'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final k in goldKarats)
                ChoiceChip(
                  label: Text(
                    'عيار ${k.karat}',
                    style: const TextStyle(fontSize: 15),
                  ),
                  selected: _karat == k.karat,
                  selectedColor: AppColors.accent,
                  labelStyle: TextStyle(
                    color: _karat == k.karat ? Colors.white : AppColors.text,
                  ),
                  onSelected: (_) => setState(() => _karat = k.karat),
                ),
            ],
          ),
          const SectionTitle('٢. الوزن والمصنعية'),
          NumberField(
            label: 'الوزن',
            suffix: 'غرام',
            controller: _weight,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          NumberField(
            label: 'المصنعية للغرام (اختياري)',
            suffix: 'د.ل',
            controller: _work,
            onChanged: (_) => setState(() {}),
          ),
          const SectionTitle('٣. النتيجة'),
          AppCard(
            highlight: true,
            child: Column(
              children: [
                line('قيمة الذهب نفسه', lyd(v.goldValue)),
                line('المصنعية', lyd(v.workmanship)),
                const Divider(color: AppColors.cardBorder),
                line('السعر العادل عند الشراء', lyd(v.buyPrice), big: true),
                line('تقريباً ما ستأخذه عند البيع', lyd(v.goldValue)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const InfoNote(
            'عند الشراء تدفع قيمة الذهب + المصنعية. عند البيع، المحل غالباً يدفع لك قيمة الذهب فقط '
            '(وأحياناً أقل قليلاً)، لأن المصنعية لا تُسترجع. لذلك الذهب الثقيل قليل النقش أفضل للادخار.',
          ),
        ],
      ),
    );
  }
}
