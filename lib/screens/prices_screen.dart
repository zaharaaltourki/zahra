import 'package:material_ui/material_ui.dart';

import '../core/pricing.dart';
import '../widgets/common.dart';

class PricesScreen extends StatelessWidget {
  const PricesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    String p(double v) => s.hasPrices ? lyd(v) : '—';

    Widget row(String title, String subtitle, String value, {String? badge}) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(children: [
              if (badge != null) ...[
                Container(
                  width: 52,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(color: AppColors.goldSoft, borderRadius: BorderRadius.circular(12)),
                  child: Text(badge,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w800, fontSize: 16)),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 12.5, height: 1.4)),
                ]),
              ),
              const SizedBox(width: 8),
              Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ]),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('أسعار الذهب والفضة')),
      body: RefreshIndicator(
        color: AppColors.gold,
        onRefresh: s.refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            const PriceStatusBanner(),
            Text('${timeAgo(s.updatedAt)} · اسحب للأسفل للتحديث',
                style: const TextStyle(color: AppColors.muted, fontSize: 13)),
            const SectionTitle('الذهب — سعر الغرام'),
            for (final k in goldKarats)
              row('عيار ${k.karat}  ·  دمغة ${k.stamp}', k.note, p(s.goldGram(k.karat)), badge: '${k.karat}'),
            const SectionTitle('الليرة الذهبية'),
            row('الليرة الإنجليزية', '${liraWeightGrams.toStringAsFixed(2)} غرام عيار $liraKarat — سعر الذهب فقط بدون مصنعية',
                p(s.goldGram(liraKarat) * liraWeightGrams), badge: '🪙'),
            const SectionTitle('الفضة — سعر الغرام'),
            for (final g in silverGrades) row('فضة ${g.stamp}', g.note, p(s.silverGram(g.purity)), badge: g.stamp),
            const SectionTitle('السعر العالمي'),
            row('أونصة الذهب', '31.1 غرام ذهب صافٍ',
                s.goldOunceUsd == null ? '—' : '\$${s.goldOunceUsd!.toStringAsFixed(0)}'),
            row('أونصة الفضة', '31.1 غرام فضة صافية',
                s.silverOunceUsd == null ? '—' : '\$${s.silverOunceUsd!.toStringAsFixed(2)}'),
            const SizedBox(height: 8),
            InfoNote(
                'الأسعار محسوبة من السعر العالمي × سعر الدولار في السوق الموازي (${s.usdToLyd.toStringAsFixed(2)} د.ل). '
                'سعر المحل يكون أعلى قليلاً بسبب المصنعية وربح التاجر — استعمل «التقدير» لحساب السعر الكامل.'),
          ],
        ),
      ),
    );
  }
}
