import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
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
      appBar: libyanAppBar(tr('الإعدادات', 'Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          SectionTitle(tr('اللغة', 'Language')),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'ar', label: Text('العربية')),
              ButtonSegment(value: 'en', label: Text('English')),
            ],
            selected: {s.lang},
            showSelectedIcon: false,
            onSelectionChanged: (v) => s.setLang(v.first),
          ),
          SectionTitle(tr('المظهر', 'Appearance')),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(
                value: 'system',
                icon: const Icon(Icons.brightness_auto_outlined),
                label: Text(tr('تلقائي', 'Auto')),
              ),
              ButtonSegment(
                value: 'light',
                icon: const Icon(Icons.light_mode_outlined),
                label: Text(tr('فاتح', 'Light')),
              ),
              ButtonSegment(
                value: 'dark',
                icon: const Icon(Icons.dark_mode_outlined),
                label: Text(tr('داكن', 'Dark')),
              ),
            ],
            selected: {s.themeMode},
            showSelectedIcon: false,
            onSelectionChanged: (v) => s.setThemeMode(v.first),
          ),
          SectionTitle(
            tr('سعر الدولار (السوق الموازي)', 'Dollar rate (black market)'),
          ),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(
                    'السعر المستعمل الآن: ${s.usdToLyd.toStringAsFixed(2)} د.ل',
                    'Rate in use: ${s.usdToLyd.toStringAsFixed(2)} LYD',
                  ),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.manualRate != null
                      ? tr('أدخلته أنت يدوياً', 'Entered by you')
                      : [
                          tr(
                            'يُحدَّث تلقائياً كل ساعتين من قنوات أسعار الدولار في ليبيا على تيليجرام.',
                            'Updated automatically every 2 hours from Libyan dollar-rate channels on Telegram.',
                          ),
                          if (s.remoteRateDate != null)
                            '${tr('آخر نشر للسعر', 'Rate last posted')}: ${dayDate(s.remoteRateDate!)}',
                          if (s.rateCheckedAt != null)
                            '${tr('آخر فحص', 'Last checked')}: ${dayDate(s.rateCheckedAt!)}',
                        ].join('\n'),
                  style: TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 14),
                NumberField(
                  label: tr(
                    'أدخل سعراً بنفسك (اختياري)',
                    'Enter your own rate (optional)',
                  ),
                  suffix: tr('د.ل', 'LYD'),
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
                        child: Text(tr('حفظ', 'Save')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          _rate.clear();
                          s.setManualRate(null);
                        },
                        child: Text(tr('رجوع للتلقائي', 'Back to automatic')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          InfoNote(
            tr(
              'إذا كان سعر الدولار في سوقك مختلفاً عن السعر هنا، أدخل السعر الذي تعرفه وستتغير كل الأسعار في التطبيق.',
              'If the dollar rate in your market differs from this one, enter the rate you know and every price in the app will change.',
            ),
          ),
          SectionTitle(tr('عن التطبيق', 'About')),
          AppCard(
            child: Text(
              tr(
                'أسعار الذهب والفضة العالمية من gold-api.com، وسعر الدولار في السوق الموازي من قناة «سعر الدولار في ليبيا» على تيليجرام (t.me/dollar_ly)، واحتياطياً من قناة t.me/libya_dollar. '
                    'الأسعار تقريبية للتوعية، وقد يختلف سعر المحل بسبب المصنعية وربح التاجر.\n\nموقع وزنة: wazna.ly',
                'World gold and silver prices from gold-api.com; the black-market dollar rate from the Telegram channel "سعر الدولار في ليبيا" (t.me/dollar_ly), with t.me/libya_dollar as a backup. '
                    'Prices are approximate, for guidance; shop prices can differ because of the making charge and the shop\'s profit.\n\nWebsite: wazna.ly',
              ),
              style: TextStyle(height: 1.7, color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}
