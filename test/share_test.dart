import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wazna/l10n.dart';
import 'package:wazna/screens/share_screen.dart';

void main() {
  testWidgets('price post shows karat prices, lira, dollar and link', (
    tester,
  ) async {
    Lang.en = false;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: Center(
          child: PricePost(
            pureGold: 800,
            pureSilver: 10,
            usdToLyd: 8,
            date: DateTime(2026, 12, 15),
          ),
        ),
      ),
    );
    expect(find.text('800 د.ل'), findsOneWidget); // 24k
    expect(find.text('700 د.ل'), findsOneWidget); // 21k
    expect(find.text('600 د.ل'), findsOneWidget); // 18k
    expect(find.text('8.00 د.ل'), findsOneWidget); // dollar
    expect(find.text(shareLink), findsOneWidget);
    expect(find.text('الثلاثاء 15 ديسمبر 2026'), findsOneWidget);
  });
}
