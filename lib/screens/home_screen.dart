import 'package:material_ui/material_ui.dart';

import '../core/pricing.dart';
import '../main.dart' show appName;
import '../widgets/common.dart';
import '../widgets/contact.dart';
import 'hallmark_screen.dart';
import 'learn_screen.dart';
import 'settings_screen.dart';
import 'share_screen.dart';
import 'valuation_screen.dart';
import 'zakat_screen.dart';
import '../l10n.dart';
import '../site_texts.dart';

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
        children: [PricesTab(), ValuationScreen(), ZakatScreen(), MoreTab()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.sell_outlined),
            selectedIcon: Icon(Icons.sell),
            label: tr('الأسعار', 'Prices'),
          ),
          NavigationDestination(
            icon: Icon(Icons.calculate_outlined),
            selectedIcon: Icon(Icons.calculate),
            label: tr('التقدير', 'Value'),
          ),
          NavigationDestination(
            icon: Icon(Icons.volunteer_activism_outlined),
            selectedIcon: Icon(Icons.volunteer_activism),
            label: tr('الزكاة', 'Zakat'),
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view),
            label: tr('المزيد', 'More'),
          ),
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

    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: s.refresh,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Crimson header with gold embroidery, like a Libyan bridal dress.
          Container(
            color: AppColors.header,
            padding: EdgeInsets.fromLTRB(
              20,
              MediaQuery.paddingOf(context).top + 10,
              20,
              20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            appName,
                            style: TextStyle(
                              fontFamily: 'ArefRuqaa',
                              fontSize: 46,
                              fontWeight: FontWeight.w700,
                              color: AppColors.cream,
                              height: 1.2,
                            ),
                          ),
                          Text(
                            '${tr('ميزان الذهب في ليبيا', 'Gold prices in Libya')} · ${timeAgo(s.updatedAt)}',
                            style: TextStyle(
                              color: AppColors.cream.withValues(alpha: 0.8),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: tr('صورة أسعار اليوم', "Today's prices image"),
                      style: IconButton.styleFrom(
                        foregroundColor: AppColors.saffron,
                        side: BorderSide(color: AppColors.saffron),
                      ),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const ShareScreen()),
                      ),
                      icon: const Icon(Icons.ios_share, size: 20),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.saffron,
                        side: BorderSide(color: AppColors.saffron),
                        shape: const CircleBorder(),
                        minimumSize: const Size(44, 44),
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: () => s.setLang(s.isEnglish ? 'ar' : 'en'),
                      child: Text(
                        s.isEnglish ? 'ع' : 'EN',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.accentDeep,
                        foregroundColor: AppColors.saffron,
                        side: BorderSide(color: AppColors.saffron),
                      ),
                      onPressed: s.loading ? null : s.refresh,
                      icon: s.loading
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.saffron,
                              ),
                            )
                          : const Icon(Icons.refresh),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                // Karat selector
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.accentDeep,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: AppColors.saffron.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Row(
                    children: [
                      for (final g in goldKarats)
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _karat = g.karat),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: g.karat == _karat
                                    ? AppColors.saffron
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(26),
                              ),
                              child: Text(
                                '${g.karat}',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: g.karat == _karat
                                      ? AppColors.accentDeep
                                      : AppColors.cream,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const EmbroideryBand(height: 20),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const PriceStatusBanner(),
                // Big price in a studded arch, like a Tripoli medina door.
                StuddedArch(
                  child: Column(
                    children: [
                      Text(
                        tr(
                          'غرام الذهب عيار $_karat',
                          '1 gram of ${_karat}k gold',
                        ),
                        style: TextStyle(fontSize: 16, color: AppColors.muted),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          p(s.goldGram(_karat)),
                          style: TextStyle(
                            fontSize: 52,
                            fontWeight: FontWeight.w800,
                            color: AppColors.price,
                            height: 1.15,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _Pill(tr('دمغة ${k.stamp}', 'Stamp ${k.stamp}')),
                          _Pill(
                            '${(k.purity * 100).toStringAsFixed(1)}% ${tr('ذهب', 'gold')}',
                          ),
                          const _Trend(),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        k.note,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.muted, height: 1.6),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const GhadamesBand(),

                // Full table
                SectionTitle(tr('كل العيارات', 'All karats')),
                _Table(
                  rows: [
                    for (final g in goldKarats)
                      (
                        tr('عيار ${g.karat}', '${g.karat}k gold'),
                        g.stamp,
                        p(s.goldGram(g.karat)),
                      ),
                    (
                      tr('الليرة الإنجليزية', 'Gold sovereign (lira)'),
                      '${liraWeightGrams.toStringAsFixed(2)} ${tr('غ', 'g')} · 22k',
                      p(s.goldGram(liraKarat) * liraWeightGrams),
                    ),
                  ],
                ),
                SectionTitle(tr('الفضة', 'Silver')),
                _Table(
                  rows: [
                    for (final g in silverGrades)
                      (
                        tr('فضة ${g.stamp}', 'Silver ${g.stamp}'),
                        g.note,
                        p(s.silverGram(g.purity)),
                      ),
                  ],
                ),
                SectionTitle(tr('السعر العالمي', 'World prices')),
                _Table(
                  rows: [
                    (
                      tr('أونصة الذهب', 'Gold ounce'),
                      'دولار',
                      s.goldOunceUsd == null
                          ? '—'
                          : '\$${s.goldOunceUsd!.toStringAsFixed(0)}',
                    ),
                    (
                      tr('أونصة الفضة', 'Silver ounce'),
                      'دولار',
                      s.silverOunceUsd == null
                          ? '—'
                          : '\$${s.silverOunceUsd!.toStringAsFixed(2)}',
                    ),
                    (
                      tr('الدولار (السوق الموازي)', 'US dollar (black market)'),
                      tr('دينار', 'Libyan dinar'),
                      '${s.usdToLyd.toStringAsFixed(2)} ${tr('د.ل', 'LYD')}',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                InfoNote(siteText('prices_note')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, {this.color, this.icon});
  final String text;
  final Color? color;
  // An icon, not a ▲/▼ character: Almarai has no arrows, and drawing one
  // made the web version download an extra 150 KB fallback font at start.
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.green;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        border: Border.all(color: c),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) Icon(icon, size: 18, color: c),
          Text(
            text,
            style: TextStyle(color: c, fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// Today's movement compared with a price saved about a day earlier.
class _Trend extends StatelessWidget {
  const _Trend();
  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context).dailyChange;
    if (c == null) return const SizedBox.shrink();
    if (c.abs() < 0.002) {
      return _Pill(tr('مستقر اليوم', 'Steady today'), color: AppColors.muted);
    }
    final up = c > 0;
    return _Pill(
      '${(c.abs() * 100).toStringAsFixed(1)}% ${tr('منذ أمس', 'since yesterday')}',
      icon: up ? Icons.arrow_drop_up : Icons.arrow_drop_down,
      color: up ? AppColors.up : AppColors.down,
    );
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
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                border: i == rows.length - 1
                    ? null
                    : Border(bottom: BorderSide(color: AppColors.cardBorder)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rows[i].$1,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          rows[i].$2,
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    rows[i].$3,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// "More" tab: hallmark guide, lessons, settings.
class MoreTab extends StatelessWidget {
  const MoreTab({super.key});

  @override
  Widget build(BuildContext context) {
    void open(Widget page) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    Widget item(IconData icon, String title, String sub, Widget page) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AppCard(
            onTap: () => open(page),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                GoldIcon(icon, size: 44),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        sub,
                        style: TextStyle(color: AppColors.muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: AppColors.muted),
              ],
            ),
          ),
        );

    return Scaffold(
      appBar: libyanAppBar(tr('المزيد', 'More')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          item(
            Icons.ios_share,
            tr('صورة أسعار اليوم للنشر', "Today's prices image"),
            tr(
              'شاركها على فيسبوك وواتساب',
              'Share it on Facebook and WhatsApp',
            ),
            const ShareScreen(),
          ),
          item(
            Icons.verified_outlined,
            tr('التحقق من الدمغة', 'Check the hallmark'),
            tr('اعرف العيار واكشف المطلي', 'Read the karat, spot plated gold'),
            const HallmarkScreen(),
          ),
          item(
            Icons.menu_book_outlined,
            tr('تعلّم الذهب', 'Learn about gold'),
            tr('دروس قصيرة للمبتدئين', 'Short lessons for beginners'),
            const LearnScreen(),
          ),
          item(
            Icons.tune,
            tr('الإعدادات', 'Settings'),
            tr('سعر الدولار وعن التطبيق', 'Language, dollar rate, about'),
            const SettingsScreen(),
          ),
          const ContactSection(),
          const SizedBox(height: 20),
          const GhadamesBand(height: 10),
        ],
      ),
    );
  }
}
