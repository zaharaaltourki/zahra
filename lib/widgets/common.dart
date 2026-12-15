import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../l10n.dart';

/// Colours of the woven Libyan fabric theme (burgundy, black, white and gold).
/// [dark] is set by the app before each rebuild from the user's setting.
class AppColors {
  static bool dark = false;
  static Color _p(int light, int dark_) => Color(dark ? dark_ : light);

  static Color get bg => _p(0xFFF3EEE6, 0xFF151012);
  static Color get card => _p(0xFFFCFAF6, 0xFF211A1C);
  static Color get cardBorder => _p(0xFFE2D9D2, 0xFF3A2E31);
  static Color get header => _p(0xFF7B1E2B, 0xFF5C1520);
  static Color get accent => _p(0xFF7B1E2B, 0xFFE0B550);
  static Color get accentDeep => _p(0xFF55121D, 0xFF3E0E16);
  static Color get accentSoft => _p(0xFFF0DEE0, 0xFF3A2F1C);
  static Color get green => _p(0xFF231A1C, 0xFFCFC5C7);
  static Color get saffron => _p(0xFFD4A537, 0xFFE0B550);
  static const cream = Color(0xFFFBF1DE);
  static const gold = Color(0xFFD4A537);

  /// The big gold price: deep gold on light backgrounds, bright gold on dark.
  static Color get price => _p(0xFF9A7217, 0xFFE0B550);

  /// Text on an accent-coloured background.
  static Color get onAccent => _p(0xFFFFFFFF, 0xFF1B1416);
  static Color get ink => _p(0xFF1B1416, 0xFFF1EAE3);
  static Color get note => _p(0xFFECE5DD, 0xFF2A2124);
  static Color get text => _p(0xFF1F1517, 0xFFF1EAE3);
  static Color get muted => _p(0xFF6E6265, 0xFFA99CA0);
  static Color get up => _p(0xFF2F7D52, 0xFF6BC48F);
  static Color get down => _p(0xFFB23B2A, 0xFFE07A6E);
}

ThemeData buildTheme() {
  final scheme = AppColors.dark
      ? ColorScheme.dark(
          primary: AppColors.accent,
          onPrimary: AppColors.onAccent,
          secondary: AppColors.green,
          surface: AppColors.bg,
          onSurface: AppColors.text,
        )
      : ColorScheme.light(
          primary: AppColors.accent,
          onPrimary: AppColors.onAccent,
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
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.header,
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
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (st) => st.contains(WidgetState.selected)
              ? AppColors.accentSoft
              : AppColors.card,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (st) => st.contains(WidgetState.selected)
              ? AppColors.accent
              : AppColors.text,
        ),
        side: WidgetStatePropertyAll(BorderSide(color: AppColors.cardBorder)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.card,
      labelStyle: TextStyle(color: AppColors.muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: AppColors.cardBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: AppColors.cardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: AppColors.accent, width: 1.6),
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
  static const _colors = [
    Color(0xFF8E1F1F),
    Color(0xFF2F5D4A),
    Color(0xFFD4A537),
  ];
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
        color: filled ? AppColors.onAccent : AppColors.accent,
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
          style: TextStyle(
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
    decoration: BoxDecoration(
      color: AppColors.note,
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
            style: TextStyle(color: AppColors.text, height: 1.6, fontSize: 14),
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
    final notes = <Widget>[
      if (s.announcement != null)
        InfoNote(s.announcement!.text, icon: Icons.campaign_outlined),
      if (s.error != null) InfoNote(s.error!, icon: Icons.wifi_off),
      if (s.rateStale)
        InfoNote(
          tr(
            'سعر الدولار لم يتحدّث منذ ${dayDate(s.remoteRateDate!)} وقد لا يكون دقيقاً. '
                'يمكنك إدخال السعر بنفسك من الإعدادات.',
            'The dollar rate has not updated since ${dayDate(s.remoteRateDate!)} '
                'and may be out of date. You can enter it yourself in Settings.',
          ),
          icon: Icons.update_disabled,
        ),
    ];
    if (notes.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          for (final n in notes)
            Padding(padding: const EdgeInsets.only(bottom: 8), child: n),
        ],
      ),
    );
  }
}

/// A date as year/month/day.
String dayDate(DateTime d) {
  final l = d.toLocal();
  return '${l.year}/${l.month}/${l.day}';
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
  const EmbroideryBand({super.key, this.height = 18, this.background});
  final double height;
  final Color? background;
  @override
  Widget build(BuildContext context) => Container(
    height: height,
    width: double.infinity,
    color: background ?? AppColors.header,
    child: CustomPaint(painter: _FabricPainter()),
  );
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
    var n = 0;
    for (final m in inner.computeMetrics()) {
      for (double d = 0; d < m.length; d += 16) {
        final t = m.getTangentForOffset(d);
        if (t == null) continue;
        // Woven "teeth": small squares alternating gold and ink.
        canvas.drawRect(
          Rect.fromCenter(center: t.position, width: 5, height: 5),
          Paint()..color = n.isEven ? AppColors.gold : AppColors.ink,
        );
        n++;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Woven band from the Libyan fabric: checkered "teeth" borders, a white
/// field with fine diagonal threads, and black diamonds and hourglasses.
class _FabricPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    const black = Color(0xFF1B1416);
    const white = Color(0xFFF4EEE6);
    final h = size.height;
    final sq = (h / 6).clamp(3.0, 6.0);
    // Teeth rows.
    for (var row = 0; row < 2; row++) {
      final y = row == 0 ? 0.0 : h - sq;
      var i = row;
      for (double x = 0; x < size.width; x += sq) {
        canvas.drawRect(
          Rect.fromLTWH(x, y, sq, sq),
          Paint()..color = i.isEven ? black : white,
        );
        i++;
      }
    }
    // White field with diagonal threads.
    final field = Rect.fromLTWH(0, sq, size.width, h - 2 * sq);
    canvas.drawRect(field, Paint()..color = white);
    final goldLine = Paint()
      ..color = AppColors.gold
      ..strokeWidth = 1.6;
    canvas.drawLine(
      Offset(0, field.top + 0.8),
      Offset(size.width, field.top + 0.8),
      goldLine,
    );
    canvas.drawLine(
      Offset(0, field.bottom - 0.8),
      Offset(size.width, field.bottom - 0.8),
      goldLine,
    );
    canvas.save();
    canvas.clipRect(field);
    final thread = Paint()
      ..color = black.withValues(alpha: 0.28)
      ..strokeWidth = 0.8;
    for (double x = -field.height; x < size.width; x += 4) {
      canvas.drawLine(
        Offset(x, field.bottom),
        Offset(x + field.height, field.top),
        thread,
      );
    }
    // Motifs: double diamond, then hourglass.
    final fill = Paint()..color = black;
    final mh = field.height * 0.78;
    final top = field.top + (field.height - mh) / 2;
    final w = mh * 2.4;
    var k = 0;
    for (double x = 4; x < size.width; x += w) {
      final cy = top + mh / 2;
      if (k.isEven) {
        for (final dx in [mh * 0.55, mh * 1.45]) {
          final cx = x + dx;
          canvas.drawPath(
            Path()
              ..moveTo(cx, top)
              ..lineTo(cx + mh * 0.42, cy)
              ..lineTo(cx, top + mh)
              ..lineTo(cx - mh * 0.42, cy)
              ..close(),
            fill,
          );
          canvas.drawCircle(
            Offset(cx, cy),
            mh * 0.13,
            Paint()..color = AppColors.gold,
          );
        }
      } else {
        final cx = x + mh;
        canvas.drawPath(
          Path()
            ..moveTo(cx - mh * 0.55, top)
            ..lineTo(cx + mh * 0.55, top)
            ..lineTo(cx, cy)
            ..close(),
          fill,
        );
        canvas.drawPath(
          Path()
            ..moveTo(cx - mh * 0.55, top + mh)
            ..lineTo(cx + mh * 0.55, top + mh)
            ..lineTo(cx, cy)
            ..close(),
          fill,
        );
      }
      k++;
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Thin divider of woven teeth: burgundy, black and white squares.
