import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';

/// App colours: deep night blue with Libyan gold.
class AppColors {
  static const bg = Color(0xFF0E1A2E);
  static const card = Color(0xFF17263F);
  static const cardBorder = Color(0xFF2B3D5C);
  static const gold = Color(0xFFD9B25F);
  static const goldSoft = Color(0xFF3A3424);
  static const text = Color(0xFFF3EEE2);
  static const muted = Color(0xFF9AA6BA);
  static const up = Color(0xFF6BC48F);
  static const down = Color(0xFFE07A6E);
}

ThemeData buildTheme() {
  const scheme = ColorScheme.dark(
    primary: AppColors.gold,
    onPrimary: Color(0xFF1B1405),
    surface: AppColors.bg,
    onSurface: AppColors.text,
    secondary: AppColors.gold,
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true, fontFamily: 'Tajawal');
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bg,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bg,
      foregroundColor: AppColors.text,
      centerTitle: true,
      elevation: 0,
      titleTextStyle: TextStyle(fontFamily: 'Tajawal', fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.text),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.card,
      labelStyle: const TextStyle(color: AppColors.muted),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.cardBorder)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.cardBorder)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.gold)),
    ),
  );
}

/// Gives every screen access to [AppState] and rebuilds on change.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

final _money = NumberFormat('#,##0', 'en');
final _money2 = NumberFormat('#,##0.00', 'en');

/// Formats a Libyan dinar amount, e.g. "1,234 د.ل".
String lyd(double v, {bool decimals = false}) =>
    '${(decimals ? _money2 : _money).format(v)} د.ل';

String grams(double v) => '${_money2.format(v)} غ';

String timeAgo(DateTime? t) {
  if (t == null) return 'لم يتم التحديث بعد';
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'محدّث الآن';
  if (d.inMinutes < 60) return 'قبل ${d.inMinutes} دقيقة';
  if (d.inHours < 24) return 'قبل ${d.inHours} ساعة';
  return DateFormat('yyyy/MM/dd HH:mm').format(t);
}

/// Rounded card used across the app.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(18), this.highlight = false});

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: highlight ? AppColors.gold.withValues(alpha: 0.55) : AppColors.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
    );
  }
}

class GoldIcon extends StatelessWidget {
  const GoldIcon(this.icon, {super.key, this.size = 46, this.filled = false});
  final IconData icon;
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: filled ? AppColors.gold : AppColors.goldSoft, shape: BoxShape.circle),
      child: Icon(icon, color: filled ? AppColors.bg : AppColors.gold, size: size * 0.5),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
        child: Text(text, style: const TextStyle(color: AppColors.gold, fontSize: 16, fontWeight: FontWeight.w700)),
      );
}

/// Short explanatory note box.
class InfoNote extends StatelessWidget {
  const InfoNote(this.text, {super.key, this.icon = Icons.info_outline});
  final String text;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.goldSoft.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(16)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: AppColors.gold, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(color: AppColors.text, height: 1.6, fontSize: 14))),
        ]),
      );
}

/// Shown when prices are missing or the last refresh failed.
class PriceStatusBanner extends StatelessWidget {
  const PriceStatusBanner({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    if (s.error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InfoNote(s.error!, icon: Icons.wifi_off),
    );
  }
}

/// Number field that accepts Arabic or Western digits.
class NumberField extends StatelessWidget {
  const NumberField({super.key, required this.label, required this.controller, this.suffix, this.onChanged});
  final String label;
  final TextEditingController controller;
  final String? suffix;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        onChanged: onChanged,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: const TextStyle(fontSize: 18),
        decoration: InputDecoration(labelText: label, suffixText: suffix),
      );
}

/// Parses user input, converting Arabic-Indic digits and comma decimals.
double parseNum(String s) {
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  final b = StringBuffer();
  for (final ch in s.trim().split('')) {
    final i = arabic.indexOf(ch);
    if (i >= 0) {
      b.write(i);
    } else if (ch == '٫' || ch == ',') {
      b.write('.');
    } else {
      b.write(ch);
    }
  }
  return double.tryParse(b.toString()) ?? 0;
}
