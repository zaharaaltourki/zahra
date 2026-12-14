import 'package:material_ui/material_ui.dart';

import '../core/pricing.dart';
import '../widgets/common.dart';
import '../l10n.dart';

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
      appBar: libyanAppBar(tr('تقدير قيمة القطعة', 'Value a piece')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          const PriceStatusBanner(),
          SectionTitle(tr('١. اختر العيار', '1. Choose the karat')),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final k in goldKarats)
                ChoiceChip(
                  label: Text(
                    tr('عيار ${k.karat}', '${k.karat}k'),
                    style: const TextStyle(fontSize: 15),
                  ),
                  selected: _karat == k.karat,
                  selectedColor: AppColors.accent,
                  labelStyle: TextStyle(
                    color: _karat == k.karat
                        ? AppColors.onAccent
                        : AppColors.text,
                  ),
                  onSelected: (_) => setState(() => _karat = k.karat),
                ),
            ],
          ),
          SectionTitle(tr('٢. الوزن والمصنعية', '2. Weight and making charge')),
          NumberField(
            label: tr('الوزن', 'Weight'),
            suffix: tr('غرام', 'g'),
            controller: _weight,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          NumberField(
            label: tr(
              'المصنعية للغرام (اختياري)',
              'Making charge per gram (optional)',
            ),
            suffix: tr('د.ل', 'LYD'),
            controller: _work,
            onChanged: (_) => setState(() {}),
          ),
          SectionTitle(tr('٣. النتيجة', '3. Result')),
          AppCard(
            highlight: true,
            child: Column(
              children: [
                line(
                  tr('قيمة الذهب نفسه', 'Value of the gold itself'),
                  lyd(v.goldValue),
                ),
                line(tr('المصنعية', 'Making charge'), lyd(v.workmanship)),
                const Divider(color: AppColors.cardBorder),
                line(
                  tr('السعر العادل عند الشراء', 'Fair price when buying'),
                  lyd(v.buyPrice),
                  big: true,
                ),
                line(
                  tr(
                    'تقريباً ما ستأخذه عند البيع',
                    'About what you get when selling',
                  ),
                  lyd(v.goldValue),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          InfoNote(
            tr(
              'عند الشراء تدفع قيمة الذهب + المصنعية. عند البيع، المحل غالباً يدفع لك قيمة الذهب فقط '
                  '(وأحياناً أقل قليلاً)، لأن المصنعية لا تُسترجع. لذلك الذهب الثقيل قليل النقش أفضل للادخار.',
              'When buying you pay the gold value + the making charge. When selling, a shop usually pays only '
                  'the gold value (sometimes a little less), because the making charge is not refunded. '
                  'So heavy, plain pieces are better for saving.',
            ),
          ),
        ],
      ),
    );
  }
}
