import 'package:material_ui/material_ui.dart';

import '../widgets/common.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _rate = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final m = AppScope.of(context).manualRate;
    if (_rate.text.isEmpty && m != null) _rate.text = m.toString();
  }

  @override
  void dispose() {
    _rate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      appBar: libyanAppBar('الإعدادات'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          const SectionTitle('سعر الدولار (السوق الموازي)'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'السعر المستعمل الآن: ${s.usdToLyd.toStringAsFixed(2)} د.ل',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.manualRate != null
                      ? 'أدخلته أنت يدوياً'
                      : 'يُحدَّث تلقائياً من قناة «سعر الدولار في ليبيا» على تيليجرام${s.remoteRateDate != null ? ' (آخر تحديث ${s.remoteRateDate!.year}/${s.remoteRateDate!.month}/${s.remoteRateDate!.day})' : ''}',
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 14),
                NumberField(
                  label: 'أدخل سعراً بنفسك (اختياري)',
                  suffix: 'د.ل',
                  controller: _rate,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          final v = parseNum(_rate.text);
                          if (v > 0) {
                            s.setManualRate(v);
                            FocusScope.of(context).unfocus();
                          }
                        },
                        child: const Text('حفظ'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          _rate.clear();
                          s.setManualRate(null);
                        },
                        child: const Text('رجوع للتلقائي'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const InfoNote(
            'إذا كان سعر الدولار في سوقك مختلفاً عن السعر هنا، أدخل السعر الذي تعرفه وستتغير كل الأسعار في التطبيق.',
          ),
          const SectionTitle('عن التطبيق'),
          const AppCard(
            child: Text(
              'أسعار الذهب والفضة العالمية من gold-api.com، وسعر الدولار في السوق الموازي من قناة «سعر الدولار في ليبيا» على تيليجرام (t.me/dollar_ly). '
              'الأسعار تقريبية للتوعية، وقد يختلف سعر المحل بسبب المصنعية وربح التاجر.',
              style: TextStyle(height: 1.7, color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}
