import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';

/// App colours, taken from the painted triangles inside Ghadames houses:
/// sand walls, terracotta red, olive green and saffron gold.
class AppColors {
  static const bg = Color(0xFFF5EEE1); // sand
  static const card = Color(0xFFFFFBF4); // whitewash
  static const cardBorder = Color(0xFFE6DAC4);
  static const accent = Color(0xFFA8432A); // terracotta
  static const accentSoft = Color(0xFFF3DDD3);
  static const green = Color(0xFF2F5D4A); // olive
  static const saffron = Color(0xFFC9962B);
  static const text = Color(0xFF2A1E17); // dark earth
  static const muted = Color(0xFF7D6E60);
  static const up = Color(0xFF2F7D52);
  static const down = Color(0xFFB23B2A);
}

ThemeData buildTheme() {
  const scheme = ColorScheme.light(
    primary: AppColors.accent,
    onPrimary: Colors.white,
    secondary: AppColors.green,
    surface: AppColors.bg,
    onSurface: AppColors.text,
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true, fontFamily: 'Almarai');
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bg,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bg,
      foregroundColor: AppColors.text,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      elevation: 0,
      titleTextStyle: TextStyle(fontFamily: 'Almarai', fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.card,
      indicatorColor: AppColors.accentSoft,
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith((st) => TextStyle(
            fontFamily: 'Almarai',
            fontSize: 12.5,
            fontWeight: st.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w400,
            color: st.contains(WidgetState.selected) ? AppColors.accent : AppColors.muted,
          )),
      iconTheme: WidgetStateProperty.resolveWith((st) =>
          IconThemeData(color: st.contains(WidgetState.selected) ? AppColors.accent : AppColors.muted)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.card,
      labelStyle: const TextStyle(color: AppColors.muted),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: AppColors.cardBorder)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: AppColors.cardBorder)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: AppColors.accent, width: 1.6)),
    ),
  );
}

/// A strip of Ghadames-style triangles used as a decorative border.
class GhadamesBand extends StatelessWidget {
  const GhadamesBand({super.key, this.height = 14});
  final double height;
  @override
  Widget build(BuildContext context) =>
      SizedBox(height: height, width: double.infinity, child: CustomPaint(painter: _TrianglePainter()));
}

class _TrianglePainter extends CustomPainter {
  static const _colors = [AppColors.accent, AppColors.green, AppColors.saffron];
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.height * 1.15;
    var i = 0;
    canvas.clipRect(Offset.zero & size);
    for (double x = 0; x < size.width; x += w) {
      final path = Path()
        ..moveTo(x, size.height)
        ..lineTo(x + w / 2, 0)
        ..lineTo(x + w, size.height)
        ..close();
      canvas.drawPath(path, Paint()..color = _colors[i % 3]);
      i++;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: highlight ? AppColors.accent : AppColors.cardBorder),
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
      decoration: BoxDecoration(color: filled ? AppColors.accent : AppColors.accentSoft, borderRadius: BorderRadius.circular(size * 0.28)),
      child: Icon(icon, color: filled ? Colors.white : AppColors.accent, size: size * 0.5),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
        child: Row(children: [
          CustomPaint(size: const Size(12, 10), painter: _MiniTriangle()),
          const SizedBox(width: 8),
          Text(text, style: const TextStyle(color: AppColors.green, fontSize: 16, fontWeight: FontWeight.w800)),
        ]),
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
        decoration: const BoxDecoration(color: Color(0xFFEDE3D0), border: BorderDirectional(start: BorderSide(color: AppColors.green, width: 3))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: AppColors.green, size: 20),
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

class _MiniTriangle extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height)
        ..lineTo(size.width / 2, 0)
        ..lineTo(size.width, size.height)
        ..close(),
      Paint()..color = AppColors.accent,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
