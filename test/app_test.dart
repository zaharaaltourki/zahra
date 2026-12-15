import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wazna/data/app_state.dart';
import 'package:wazna/main.dart';
import 'package:wazna/widgets/common.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('home shows LYD gram prices from fetched data', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final client = MockClient((req) async {
      final url = req.url.toString();
      if (url.contains('XAU')) return http.Response('{"price": 3110.35}', 200);
      if (url.contains('XAG')) return http.Response('{"price": 31.1035}', 200);
      return http.Response(
        '{"usd_lyd_black_market": 8.0, "updated_at": "2026-12-14"}',
        200,
      );
    });
    final state = AppState(client: client);
    await tester.runAsync(state.init);
    await tester.pumpWidget(WaznaApp(state: state));
    await tester.pump();

    // 3110.35 USD/oz → 100 USD/g → 800 LYD/g pure; 21k = 700.
    expect(find.text('800 د.ل'), findsWidgets);
    expect(find.text('700 د.ل'), findsWidgets);
    expect(find.text('التقدير'), findsOneWidget);
  });

  testWidgets('switching to English shows English labels', (tester) async {
    SharedPreferences.setMockInitialValues({'lang': 'en'});
    final client = MockClient((req) async {
      final url = req.url.toString();
      if (url.contains('XAU')) return http.Response('{"price": 3110.35}', 200);
      if (url.contains('XAG')) return http.Response('{"price": 31.1035}', 200);
      return http.Response('{"usd_lyd_black_market": 8.0}', 200);
    });
    final state = AppState(client: client);
    await tester.runAsync(state.init);
    await tester.pumpWidget(WaznaApp(state: state));
    await tester.pump();

    expect(find.text('Prices'), findsOneWidget);
    expect(find.text('700 LYD'), findsWidgets);
    expect(find.text('الأسعار'), findsNothing);

    await tester.runAsync(() => state.setLang('ar'));
    await tester.pump();
    expect(find.text('الأسعار'), findsOneWidget);
  });

  testWidgets('dark mode setting switches colours and is saved', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final client = MockClient((req) async {
      final url = req.url.toString();
      if (url.contains('XAU')) return http.Response('{"price": 3110.35}', 200);
      if (url.contains('XAG')) return http.Response('{"price": 31.1035}', 200);
      return http.Response('{"usd_lyd_black_market": 8.0}', 200);
    });
    final state = AppState(client: client);
    await tester.runAsync(state.init);
    await tester.runAsync(() => state.setThemeMode('light'));
    await tester.pumpWidget(WaznaApp(state: state));
    await tester.pump();
    expect(AppColors.dark, isFalse);
    final lightBg = AppColors.bg;

    await tester.runAsync(() => state.setThemeMode('dark'));
    await tester.pump();
    expect(AppColors.dark, isTrue);
    expect(AppColors.bg, isNot(lightBg));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('theme'), 'dark');
  });

  test('old "auto" theme setting opens in light', () async {
    SharedPreferences.setMockInitialValues({'theme': 'system'});
    final state = AppState(
      client: MockClient((_) async => http.Response('', 500)),
    );
    await state.init();
    expect(state.themeMode, 'light');
  });

  testWidgets('old dollar rate shows a warning; fresh or manual does not', (
    tester,
  ) async {
    Future<AppState> load(DateTime posted) async {
      SharedPreferences.setMockInitialValues({'lang': 'en'});
      final client = MockClient((req) async {
        final url = req.url.toString();
        if (url.contains('XAU')) {
          return http.Response('{"price": 3110.35}', 200);
        }
        if (url.contains('XAG')) {
          return http.Response('{"price": 31.1035}', 200);
        }
        return http.Response(
          '{"usd_lyd_black_market": 8.0, '
          '"updated_at": "${posted.toUtc().toIso8601String()}", '
          '"checked_at": "2026-12-15"}',
          200,
        );
      });
      final state = AppState(client: client);
      await tester.runAsync(state.init);
      return state;
    }

    final old = await load(DateTime.now().subtract(const Duration(days: 3)));
    expect(old.rateStale, isTrue);
    expect(old.rateCheckedAt, DateTime(2026, 12, 15));
    await tester.pumpWidget(WaznaApp(state: old));
    await tester.pump();
    expect(find.textContaining('has not updated since'), findsOneWidget);

    await tester.runAsync(() => old.setManualRate(9));
    expect(old.rateStale, isFalse);

    final fresh = await load(DateTime.now().subtract(const Duration(hours: 3)));
    expect(fresh.rateStale, isFalse);
  });

  testWidgets('owner announcement and hand-set rate from the admin page', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'lang': 'en'});
    final client = MockClient((req) async {
      final url = req.url.toString();
      if (url.contains('XAU')) return http.Response('{"price": 3110.35}', 200);
      if (url.contains('XAG')) return http.Response('{"price": 31.1035}', 200);
      if (url.contains('site.json')) {
        return http.Response.bytes(
          utf8.encode(
            '{"announcement": {"enabled": true, "ar": "مرحبا", '
            '"en": "Gold souq closed Friday"}}',
          ),
          200,
        );
      }
      return http.Response(
        '{"usd_lyd_black_market": 8.0, "manual": true, '
        '"updated_at": "2026-01-01T00:00:00Z"}',
        200,
      );
    });
    final state = AppState(client: client);
    await tester.runAsync(state.init);
    expect(state.announcement?.text, "Gold souq closed Friday");
    expect(state.rateSetByOwner, isTrue);
    expect(state.rateStale, isFalse); // old date, but set by the owner
    await tester.pumpWidget(WaznaApp(state: state));
    await tester.pump();
    expect(find.text('Gold souq closed Friday'), findsOneWidget);

    expect(
      Announcement.fromJson({
        'announcement': {'enabled': false, 'ar': 'x'},
      }),
      isNull,
    );
  });
}
