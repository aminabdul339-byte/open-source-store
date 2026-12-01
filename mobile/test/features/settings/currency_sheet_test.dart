import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/core/currency/exchange_rates.dart';
import 'package:jiyun_app_client/shared/widgets/error_state.dart';
import 'package:jiyun_app_client/shared/widgets/skeleton_box.dart';

import '../../support/home_fakes.dart';
import '../home/home_test_support.dart';

Future<HomeFixture> _openMenu(
  WidgetTester tester, {
  HomeFixture? fixture,
}) async {
  final f = fixture ?? HomeFixture();
  startAtHome(tester);
  await tester.pumpWidget(await f.app());
  await tester.pumpAndSettle();
  await tester.tap(find.text('EN'));
  await tester.pumpAndSettle();
  return f;
}

void main() {
  homeTestSetUp();

  testWidgets('the pill and the menu show the current language and currency', (
    tester,
  ) async {
    await _openMenu(tester);
    expect(find.text('Language & Currency'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    // Pill and menu row: the store (settlement) currency by default.
    expect(find.text('USD'), findsNWidgets(2));
  });

  testWidgets('Currency: enabled currencies in API order, pick applies', (
    tester,
  ) async {
    final f = await _openMenu(tester);

    await tester.tap(find.text('Currency'));
    await tester.pumpAndSettle();
    expect(find.text('Language & Currency'), findsNothing);
    final codes = ['USD', 'EUR', 'JPY', 'CNY'];
    final tops = [
      for (final c in codes) tester.getTopLeft(find.text(c).last).dy,
    ];
    expect(tops, [...tops]..sort(), reason: 'API order');
    expect(find.text('€'), findsOneWidget);
    expect(find.text('GBP'), findsNothing); // not enabled

    await tester.tap(find.text('EUR'));
    await tester.pumpAndSettle();

    // Back on the first sheet, persisted, and the Home pill follows.
    expect(find.text('Language & Currency'), findsOneWidget);
    expect(find.text('EUR'), findsNWidgets(2)); // row value + pill
    expect(find.text('USD'), findsNothing);
    expect(f.prefs.getString('currency'), 'EUR');
    expect(f.container.read(displayCurrencyProvider)?.code, 'EUR');
  });

  testWidgets('Currency: back arrow returns without changing', (tester) async {
    final f = await _openMenu(tester);
    final semantics = tester.ensureSemantics();
    await tester.tap(find.text('Currency'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Language & Currency'), findsOneWidget);
    expect(f.prefs.getString('currency'), isNull);
    semantics.dispose();
  });

  testWidgets('Currency: skeleton while loading, error with retry', (
    tester,
  ) async {
    final pending = Completer<ExchangeRates>();
    var calls = 0;
    final f = await _openMenu(
      tester,
      fixture: HomeFixture(
        rates: () {
          calls++;
          return calls == 1 ? pending.future : Future.value(fakeRates());
        },
      ),
    );
    await tester.tap(find.text('Currency'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(SkeletonBox), findsWidgets);

    pending.completeError(const NetworkFailure());
    await tester.pumpAndSettle();
    expect(find.byType(ErrorState), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(ErrorState), findsNothing);
    expect(find.text('EUR'), findsOneWidget);
    expect(calls, 2);
    expect(f.container, isNotNull);
  });
}
