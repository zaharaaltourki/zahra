import 'package:material_ui/material_ui.dart';

import '../main.dart' show appName;
import '../widgets/common.dart';
import 'hallmark_screen.dart';
import 'learn_screen.dart';
import 'prices_screen.dart';
import 'settings_screen.dart';
import 'valuation_screen.dart';
import 'zakat_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _open(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.gold,
          onRefresh: s.refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            children: [
              const Text(appName,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.gold, fontSize: 30, fontWeight: FontWeight.w800)),
              const Text('دليلك البسيط لأسعار الذهب في ليبيا',
                  textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 14)),
              const SizedBox(height: 18),
              const PriceStatusBanner(),
              _PriceHero(onTap: () => _open(context, const PricesScreen())),
              const SizedBox(height: 14),
              const _DailyNote(),
              const SizedBox(height: 14),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 1.05,
                children: [
                  _Tile(Icons.auto_awesome, 'التقدير', 'احسب قيمة قطعتك', () => _open(context, const ValuationScreen())),
                  _Tile(Icons.bar_chart, 'أسعار الذهب', 'كل العيارات والفضة', () => _open(context, const PricesScreen())),
                  _Tile(Icons.nightlight_round, 'حاسبة الزكاة', 'النصاب وتذكير الحول', () => _open(context, const ZakatScreen())),
                  _Tile(Icons.verified, 'التحقق من الدمغة', 'اعرف العيار واكشف المطلي', () => _open(context, const HallmarkScreen())),
                  _Tile(Icons.menu_book, 'تعلّم الذهب', 'دروس قصيرة للمبتدئين', () => _open(context, const LearnScreen())),
                  _Tile(Icons.settings, 'الإعدادات', 'سعر الدولار والدعم', () => _open(context, const SettingsScreen())),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PriceHero extends StatelessWidget {
  const _PriceHero({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    Widget price(String label, int karat) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 15)),
            const SizedBox(height: 6),
            FittedBox(
              child: Text(s.hasPrices ? lyd(s.goldGram(karat)) : '—',
                  style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: AppColors.text)),
            ),
          ]),
        );
    return AppCard(
      highlight: true,
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(
            child: Text('سعر غرام الذهب الآن', style: TextStyle(color: AppColors.gold, fontSize: 17, fontWeight: FontWeight.w700)),
          ),
          if (s.loading)
            const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.gold)),
        ]),
        const SizedBox(height: 16),
        Row(children: [price('عيار 24', 24), const SizedBox(width: 12), price('عيار 21', 21), const SizedBox(width: 12), price('عيار 18', 18)]),
        const SizedBox(height: 14),
        Text('${timeAgo(s.updatedAt)} · الدولار ${s.usdToLyd.toStringAsFixed(2)} د.ل (السوق الموازي) · اضغط للتفاصيل',
            style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
      ]),
    );
  }
}

/// Simple daily note from the price movement. The AI advisor comes later.
class _DailyNote extends StatelessWidget {
  const _DailyNote();

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final c = s.dailyChange;
    String msg;
    if (c == null) {
      msg = 'سنخبرك هنا كل يوم إن كان الذهب صاعداً أو نازلاً';
    } else if (c > 0.01) {
      msg = 'الذهب ارتفع ${(c * 100).toStringAsFixed(1)}% منذ أمس';
    } else if (c < -0.01) {
      msg = 'الذهب انخفض ${(c.abs() * 100).toStringAsFixed(1)}% منذ أمس';
    } else {
      msg = 'الذهب مستقر اليوم تقريباً';
    }
    return AppCard(
      child: Row(children: [
        const GoldIcon(Icons.lightbulb, filled: true, size: 50),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('ملاحظة اليوم', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(msg, style: const TextStyle(color: AppColors.muted, fontSize: 13.5)),
          ]),
        ),
      ]),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.icon, this.title, this.subtitle, this.onTap);
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        GoldIcon(icon),
        const Spacer(),
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 13), maxLines: 2),
      ]),
    );
  }
}
