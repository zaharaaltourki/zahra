import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../l10n.dart';

/// App colours from Libyan culture: the crimson and gold embroidery of the
/// Libyan bridal dress, the sand and whitewash of Ghadames, olive green.
class AppColors {
  static const bg = Color(0xFFF4ECDD); // sand
  static const card = Color(0xFFFFFAF1); // whitewash
  static const cardBorder = Color(0xFFE4D6BE);
  static const accent = Color(0xFF8E1F1F); // bridal crimson
  static const accentDeep = Color(0xFF6B1414);
  static const accentSoft = Color(0xFFF2DCD3);
  static const green = Color(0xFF2F5D4A); // olive
  static const saffron = Color(0xFFC9962B); // embroidery gold
  static const cream = Color(0xFFFBF1DE);
  static const text = Color(0xFF2A1A14); // dark earth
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
  final base = ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    fontFamily: 'Almarai',
  );
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bg,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.accent,
      foregroundColor: AppColors.cream,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      elevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: 'ArefRuqaa',
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: AppColors.cream,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.card,
      indicatorColor: AppColors.accentSoft,
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (st) => TextStyle(
          fontFamily: 'Almarai',
          fontSize: 12.5,
          fontWeight: st.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w400,
          color: st.contains(WidgetState.selected)
              ? AppColors.accent
              : AppColors.muted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (st) => IconThemeData(
          color: st.contains(WidgetState.selected)
              ? AppColors.accent
              : AppColors.muted,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.card,
      labelStyle: const TextStyle(color: AppColors.muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: AppColors.cardBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: AppColors.cardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: AppColors.accent, width: 1.6),
      ),
    ),
  );
}

/// A strip of Ghadames-style triangles used as a decorative border.
class GhadamesBand extends StatelessWidget {
  const GhadamesBand({super.key, this.height = 14});
  final double height;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    width: double.infinity,
    child: CustomPaint(painter: _TrianglePainter()),
  );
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
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

final _money = NumberFormat('#,##0', 'en');
final _money2 = NumberFormat('#,##0.00', 'en');

/// Formats a Libyan dinar amount, e.g. "1,234 د.ل".
String lyd(double v, {bool decimals = false}) =>
    '${(decimals ? _money2 : _money).format(v)} ${tr('د.ل', 'LYD')}';

String grams(double v) => '${_money2.format(v)} ${tr('غ', 'g')}';

String timeAgo(DateTime? t) {
  if (t == null) return tr('لم يتم التحديث بعد', 'Not updated yet');
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return tr('محدّث الآن', 'Updated just now');
  if (d.inMinutes < 60) {
    return tr('قبل ${d.inMinutes} دقيقة', '${d.inMinutes} min ago');
  }
  if (d.inHours < 24) return tr('قبل ${d.inHours} ساعة', '${d.inHours} h ago');
  return DateFormat('yyyy/MM/dd HH:mm').format(t);
}

/// Rounded card used across the app.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(18),
    this.highlight = false,
  });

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
        side: BorderSide(
          color: highlight ? AppColors.accent : AppColors.cardBorder,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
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
      decoration: BoxDecoration(
        color: filled ? AppColors.accent : AppColors.accentSoft,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(
        icon,
        color: filled ? Colors.white : AppColors.accent,
        size: size * 0.5,
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
    child: Row(
      children: [
        CustomPaint(size: const Size(12, 14), painter: _MiniTriangle()),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(
            color: AppColors.accent,
            fontFamily: 'ArefRuqaa',
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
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
    decoration: const BoxDecoration(
      color: Color(0xFFEDE3D0),
      border: BorderDirectional(
        start: BorderSide(color: AppColors.green, width: 3),
      ),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.green, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.text,
              height: 1.6,
              fontSize: 14,
            ),
          ),
        ),
      ],
    ),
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
  const NumberField({
    super.key,
    required this.label,
    required this.controller,
    this.suffix,
    this.onChanged,
  });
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
        ..moveTo(size.width / 2, 0)
        ..lineTo(size.width, size.height / 2)
        ..lineTo(size.width / 2, size.height)
        ..lineTo(0, size.height / 2)
        ..close(),
      Paint()..color = AppColors.saffron,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Gold diamond-chain border, like the embroidery on a Libyan bridal dress.
class EmbroideryBand extends StatelessWidget {
  const EmbroideryBand({
    super.key,
    this.height = 18,
    this.background = AppColors.accent,
  });
  final double height;
  final Color background;
  @override
  Widget build(BuildContext context) => Container(
    height: height,
    width: double.infinity,
    color: background,
    child: CustomPaint(painter: _EmbroideryPainter()),
  );
}

class _EmbroideryPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final h = size.height;
    final w = h * 1.2;
    final mid = h / 2;
    final line = Paint()
      ..color = AppColors.saffron
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(0, 1.5), Offset(size.width, 1.5), line);
    canvas.drawLine(Offset(0, h - 1.5), Offset(size.width, h - 1.5), line);
    final outline = Paint()
      ..color = AppColors.saffron
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final fill = Paint()..color = AppColors.saffron;
    var i = 0;
    for (double x = 0; x < size.width + w; x += w) {
      final cx = x + w / 2;
      final d = Path()
        ..moveTo(cx, 3.5)
        ..lineTo(cx + w / 2 - 1, mid)
        ..lineTo(cx, h - 3.5)
        ..lineTo(cx - w / 2 + 1, mid)
        ..close();
      canvas.drawPath(d, outline);
      if (i.isEven) {
        canvas.drawCircle(Offset(cx, mid), h * 0.12, fill);
      } else {
        canvas.drawCircle(Offset(cx, mid), h * 0.06, fill);
      }
      i++;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// AppBar in crimson with a Ruqaa title and an embroidery border underneath.
PreferredSizeWidget libyanAppBar(String title) => AppBar(
  title: Text(title),
  bottom: const PreferredSize(
    preferredSize: Size.fromHeight(18),
    child: EmbroideryBand(),
  ),
);

/// Panel shaped like an arch of a Tripoli medina door, framed with brass studs.
class StuddedArch extends StatelessWidget {
  const StuddedArch({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 34, 20, 22),
  });
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _ArchPainter(),
    child: Padding(padding: padding, child: child),
  );
}

class _ArchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final outer = Offset.zero & size;
    // Clamp the arch so wide panels get a gentle curve, not a half circle.
    Path shape(Rect r) {
      final rad = (r.height * 0.42).clamp(0.0, r.width / 2);
      return Path()
        ..moveTo(r.left, r.bottom)
        ..lineTo(r.left, r.top + rad)
        ..quadraticBezierTo(r.left, r.top, r.left + rad * 1.2, r.top)
        ..lineTo(r.right - rad * 1.2, r.top)
        ..quadraticBezierTo(r.right, r.top, r.right, r.top + rad)
        ..lineTo(r.right, r.bottom)
        ..close();
    }

    canvas.drawPath(shape(outer), Paint()..color = AppColors.card);
    canvas.drawPath(
      shape(outer.deflate(1)),
      Paint()
        ..color = AppColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final inner = shape(outer.deflate(9));
    final studs = Paint()..color = AppColors.saffron;
    for (final m in inner.computeMetrics()) {
      for (double d = 0; d < m.length; d += 16) {
        final t = m.getTangentForOffset(d);
        if (t != null) canvas.drawCircle(t.position, 2.4, studs);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
