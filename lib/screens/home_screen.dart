import 'package:material_ui/material_ui.dart';

import '../core/pricing.dart';
import '../main.dart' show appName;
import '../widgets/common.dart';
import 'hallmark_screen.dart';
import 'learn_screen.dart';
import 'settings_screen.dart';
import 'valuation_screen.dart';
import 'zakat_screen.dart';

/// App shell: bottom tab bar with four sections.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: const [PricesTab(), ValuationScreen(), ZakatScreen(), MoreTab()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.sell_outlined), selectedIcon: Icon(Icons.sell), label: 'الأسعار'),
          NavigationDestination(icon: Icon(Icons.calculate_outlined), selectedIcon: Icon(Icons.calculate), label: 'التقدير'),
          NavigationDestination(icon: Icon(Icons.volunteer_activism_outlined), selectedIcon: Icon(Icons.volunteer_activism), label: 'الزكاة'),
          NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view), label: 'المزيد'),
        ],
      ),
    );
  }
}

/// Main prices tab: pick a karat, see one big price, then the full table.
class PricesTab extends StatefulWidget {
  const PricesTab({super.key});

  @override
  State<PricesTab> createState() => _PricesTabState();
}

class _PricesTabState extends State<PricesTab> {
  int _karat = 21;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final k = goldKarats.firstWhere((g) => g.karat == _karat);
    String p(double v) => s.hasPrices ? lyd(v) : '—';

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.accent,
        onRefresh: s.refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          children: [
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text(appName, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.accent)),
                  Text(timeAgo(s.updatedAt), style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                ]),
              ),
              IconButton.filledTonal(
                onPressed: s.loading ? null : s.refresh,
                icon: s.loading
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.refresh),
              ),
            ]),
            const SizedBox(height: 14),
            const PriceStatusBanner(),

            // Karat selector
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: const Color(0xFFEDE3D0), borderRadius: BorderRadius.circular(8)),
              child: Row(children: [
                for (final g in goldKarats)
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _karat = g.karat),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: g.karat == _karat ? AppColors.accent : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text('${g.karat}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: g.karat == _karat ? Colors.white : AppColors.text,
                            )),
                      ),
                    ),
                  ),
              ]),
            ),

            // Big price
            const SizedBox(height: 22),
            Text('غرام الذهب عيار $_karat', style: const TextStyle(fontSize: 16, color: AppColors.muted)),
            const SizedBox(height: 4),
            FittedBox(
              alignment: AlignmentDirectional.centerStart,
              fit: BoxFit.scaleDown,
              child: Text(p(s.goldGram(_karat)),
                  style: const TextStyle(fontSize: 52, fontWeight: FontWeight.w800, color: AppColors.text, height: 1.15)),
            ),
            const SizedBox(height: 6),
            Wrap(spacing: 8, runSpacing: 6, children: [
              _Pill('دمغة ${k.stamp}'),
              _Pill('${(k.purity * 100).toStringAsFixed(1)}% ذهب'),
              const _Trend(),
            ]),
            const SizedBox(height: 10),
            Text(k.note, style: const TextStyle(color: AppColors.muted, height: 1.6)),
            const SizedBox(height: 18),
            const GhadamesBand(),

            // Full table
            const SectionTitle('كل العيارات'),
            _Table(rows: [
              for (final g in goldKarats) ('عيار ${g.karat}', g.stamp, p(s.goldGram(g.karat))),
              ('الليرة الإنجليزية', '${liraWeightGrams.toStringAsFixed(2)} غ · 22', p(s.goldGram(liraKarat) * liraWeightGrams)),
            ]),
            const SectionTitle('الفضة'),
            _Table(rows: [
              for (final g in silverGrades) ('فضة ${g.stamp}', g.note, p(s.silverGram(g.purity))),
            ]),
            const SectionTitle('السعر العالمي'),
            _Table(rows: [
              ('أونصة الذهب', 'دولار', s.goldOunceUsd == null ? '—' : '\$${s.goldOunceUsd!.toStringAsFixed(0)}'),
              ('أونصة الفضة', 'دولار', s.silverOunceUsd == null ? '—' : '\$${s.silverOunceUsd!.toStringAsFixed(2)}'),
              ('الدولار (السوق الموازي)', 'دينار', '${s.usdToLyd.toStringAsFixed(2)} د.ل'),
            ]),
            const SizedBox(height: 16),
            const InfoNote('سعر الغرام = السعر العالمي × سعر الدولار في السوق الموازي. '
                'سعر المحل يكون أعلى قليلاً بسبب المصنعية — استعمل «التقدير» لحساب السعر الكامل.'),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, {this.color = AppColors.green});
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(border: Border.all(color: color), borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w700)),
      );
}

/// Today's movement compared with a price saved about a day earlier.
class _Trend extends StatelessWidget {
  const _Trend();
  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context).dailyChange;
    if (c == null) return const SizedBox.shrink();
    if (c.abs() < 0.002) return const _Pill('مستقر اليوم', color: AppColors.muted);
    final up = c > 0;
    return _Pill('${up ? '▲' : '▼'} ${(c.abs() * 100).toStringAsFixed(1)}% منذ أمس',
        color: up ? AppColors.up : AppColors.down);
  }
}

class _Table extends StatelessWidget {
  const _Table({required this.rows});
  final List<(String, String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(children: [
        for (var i = 0; i < rows.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              border: i == rows.length - 1 ? null : const Border(bottom: BorderSide(color: AppColors.cardBorder)),
            ),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(rows[i].$1, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(rows[i].$2, style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
                ]),
              ),
              Text(rows[i].$3, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            ]),
          ),
      ]),
    );
  }
}

/// "More" tab: hallmark guide, lessons, settings.
class MoreTab extends StatelessWidget {
  const MoreTab({super.key});

  @override
  Widget build(BuildContext context) {
    void open(Widget page) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    Widget item(IconData icon, String title, String sub, Widget page) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AppCard(
            onTap: () => open(page),
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              GoldIcon(icon, size: 44),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(sub, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                ]),
              ),
              const Icon(Icons.chevron_right, color: AppColors.muted),
            ]),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('المزيد')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          item(Icons.verified_outlined, 'التحقق من الدمغة', 'اعرف العيار واكشف المطلي', const HallmarkScreen()),
          item(Icons.menu_book_outlined, 'تعلّم الذهب', 'دروس قصيرة للمبتدئين', const LearnScreen()),
          item(Icons.tune, 'الإعدادات', 'سعر الدولار وعن التطبيق', const SettingsScreen()),
          const SizedBox(height: 10),
          const GhadamesBand(height: 10),
        ],
      ),
    );
  }
}
