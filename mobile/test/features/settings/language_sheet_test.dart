import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/l10n/locale_provider.dart';
import 'package:jiyun_app_client/features/settings/language_options.dart';

import '../home/home_test_support.dart';

// One test per file: a second EasyLocalization boot in the same isolate does
// not finish loading (see me_test_support.dart).
void main() {
  homeTestSetUp();

  testWidgets('Language: list, back, pick applies and returns to the menu', (
    tester,
  ) async {
    final f = HomeFixture();
    startAtHome(tester);
    await tester.pumpWidget(await f.localizedApp());
    await tester.pumpAndSettle();
    expect(f.categoryRequests, 1);

    // The pill opens the first sheet with the current values.
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(find.text('Language & Currency'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('USD'), findsWidgets);

    // The Language row opens the list of the 12 site languages.
    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    expect(find.text('Language & Currency'), findsNothing);
    for (final language in appLanguages) {
      expect(find.text(language.name), findsOneWidget, reason: language.code);
    }
    expect(appLanguages, hasLength(12));

    // Back returns to the first sheet without changing anything.
    final semantics = tester.ensureSemantics();
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Language & Currency'), findsOneWidget);
    expect(f.container.read(localeProvider), const Locale('en'));

    // Picking applies at once, persists, refetches localized data and returns
    // to the first sheet, now in the new language.
    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('中文'));
    await tester.pumpAndSettle();

    expect(f.container.read(localeProvider), const Locale('zh'));
    expect(f.prefs.getString('locale'), 'zh');
    expect(f.categoryRequests, 2);
    expect(find.text('语言和货币'), findsOneWidget); // sheet title
    expect(find.text('中文'), findsNWidgets(2)); // row value + Home pill
    semantics.dispose();
  });
}
