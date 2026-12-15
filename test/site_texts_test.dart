import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wazna/l10n.dart';
import 'package:wazna/site_texts.dart';

void main() {
  tearDown(() {
    SiteTexts.overrides = {};
    Lang.en = false;
  });

  test('admin page list matches the texts in the app', () {
    final json = jsonDecode(
      File('web/admin/texts.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(json.keys.toSet(), editableTexts.keys.toSet());
    editableTexts.forEach((key, t) {
      expect(json[key]['ar'], t.ar, reason: key);
      expect(json[key]['en'], t.en, reason: key);
      expect(json[key]['label'], t.label, reason: key);
    });
  });

  test('owner text replaces the built-in one; empty keeps it', () {
    SiteTexts.overrides = SiteTexts.parse({
      'about': {'ar': 'نص جديد', 'en': '  '},
      'unknown': 'x',
    });
    expect(siteText('about'), 'نص جديد');
    Lang.en = true;
    expect(siteText('about'), editableTexts['about']!.en);
    expect(siteText('zakat_note'), editableTexts['zakat_note']!.en);
  });
}
