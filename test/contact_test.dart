import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wazna/l10n.dart';
import 'package:wazna/widgets/contact.dart';

void main() {
  testWidgets('contact card shows email, TikTok and Instagram', (tester) async {
    Lang.en = false;
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ContactSection())),
    );
    expect(find.text('تواصل معنا'), findsOneWidget);
    expect(find.text('info@wazna.ly'), findsOneWidget);
    expect(find.text('@wazna.ly'), findsNWidgets(2));
    expect(find.text('TikTok'), findsOneWidget);
    expect(find.text('Instagram'), findsOneWidget);
  });

  test('links open the right places', () {
    final urls = contactLinks().map((l) => l.url).toList();
    expect(urls, [
      'mailto:info@wazna.ly',
      'https://www.tiktok.com/@wazna.ly',
      'https://www.instagram.com/wazna.ly',
    ]);
  });
}
