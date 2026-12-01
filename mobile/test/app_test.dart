import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/app.dart';
import 'package:jiyun_app_client/core/l10n/locale_codes.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/home_fakes.dart';
import 'support/prefs.dart';

Widget _app(Locale locale, SharedPreferencesWithCache prefs) => ProviderScope(
  overrides: homeOverrides(prefs: prefs),
  child: EasyLocalization(
    supportedLocales: [for (final c in supportedLocaleCodes) Locale(c)],
    path: 'assets/l10n',
    fallbackLocale: const Locale('en'),
    startLocale: locale,
    useOnlyLangCode: true,
    child: const App(),
  ),
);

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    TestWidgetsFlutterBinding.ensureInitialized();
    await EasyLocalization.ensureInitialized();
    EasyLocalization.logger.enableBuildModes = [];
  });

  testWidgets('boots with 4 tabs and switches to Cart', (tester) async {
    await tester.pumpWidget(_app(const Locale('en'), await testPrefs()));
    await tester.pumpAndSettle();

    for (final label in ['Home', 'Categories', 'Cart', 'Me']) {
      expect(find.text(label), findsWidgets);
    }
    // Home tab is active: the Home page, with its header.
    expect(find.text('Enter product name/link'), findsOneWidget);
    expect(find.text('Cart'), findsOneWidget);

    await tester.tap(find.text('Cart'));
    // The cart's loading skeleton (no session answer in this test) animates
    // forever, so `pumpAndSettle` would time out.
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Cart'), findsNWidgets(2));
  });

  testWidgets('ar locale renders RTL', (tester) async {
    await tester.pumpWidget(_app(const Locale('ar'), await testPrefs()));
    await tester.pumpAndSettle();

    expect(find.text('الرئيسية'), findsWidgets);
    final context = tester.element(find.byType(Scaffold).first);
    expect(Directionality.of(context), TextDirection.rtl);
  });
}
