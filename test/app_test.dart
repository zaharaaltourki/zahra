import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:khlala/data/app_state.dart';
import 'package:khlala/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('home shows LYD gram prices from fetched data', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final client = MockClient((req) async {
      final url = req.url.toString();
      if (url.contains('XAU')) return http.Response('{"price": 3110.35}', 200);
      if (url.contains('XAG')) return http.Response('{"price": 31.1035}', 200);
      return http.Response('{"usd_lyd_black_market": 8.0, "updated_at": "2026-12-14"}', 200);
    });
    final state = AppState(client: client);
    await tester.runAsync(state.init);
    await tester.pumpWidget(KhlalaApp(state: state));
    await tester.pump();

    // 3110.35 USD/oz → 100 USD/g → 800 LYD/g pure; 21k = 700.
    expect(find.text('800 د.ل'), findsOneWidget);
    expect(find.text('700 د.ل'), findsOneWidget);
    expect(find.text('التقدير'), findsOneWidget);
  });
}
