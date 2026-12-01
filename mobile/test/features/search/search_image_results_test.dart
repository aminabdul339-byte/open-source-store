import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/search/data/search_query.dart';
import 'package:jiyun_app_client/features/search/widgets/search_filter_sheet.dart';
import 'package:jiyun_app_client/shared/widgets/product_card.dart';

import '../home/home_test_support.dart';
import 'search_test_support.dart';

const _img = SearchQuery(img: 'tmp_a.jpg', language: 'en');

// A 1x1 PNG, so the thumbnail decodes.
final _png = Uint8List.fromList([
  137,
  80,
  78,
  71,
  13,
  10,
  26,
  10,
  0,
  0,
  0,
  13,
  73,
  72,
  68,
  82,
  0,
  0,
  0,
  1,
  0, //
  0, 0, 1, 8, 6, 0, 0, 0, 31, 21, 196, 137, 0, 0, 0, 13, 73, 68, 65, 84, 120,
  156, 99, 248, 207, 192, 240, 31, 0, 5, 0, 1, 255, 137, 153, 61, 29, 0, 0, 0,
  0, 73, 69, 78, 68, 174, 66, 96, 130,
]);

Future<SearchFixture> _open(WidgetTester tester) async {
  final f = SearchFixture(route: '/search/results?img=tmp_a.jpg', token: 'tok')
    ..repository.imageBytes = _png;
  await tester.pumpWidget(await f.app(tester));
  await _settle(tester);
  f.repository.complete(_img, 1, fakePage(0, 4, hasMore: false));
  await _settle(tester);
  return f;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

SearchQuery _last(SearchFixture f) => f.repository.requests.last.query;

void main() {
  homeTestSetUp();

  testWidgets('searches by the uploaded image and shows its thumbnail', (
    tester,
  ) async {
    final f = await _open(tester);
    expect(f.repository.requests.first.query.img, 'tmp_a.jpg');
    expect(find.byType(ProductCard), findsNWidgets(4));
    expect(find.byType(Image), findsWidgets);
    expect(find.textContaining('Searching'), findsOneWidget);
    // The bar has the "Product Name" placeholder (no keyword to show).
    expect(find.text('Product Name'), findsOneWidget);
  });

  testWidgets('the sort row: Comprehensive, Price and Filter', (tester) async {
    await _open(tester);
    expect(find.text('Comprehensive'), findsOneWidget);
    expect(find.text('Price'), findsOneWidget);
    expect(find.text('Filter'), findsOneWidget);
  });

  testWidgets('Price toggles Low to High / High to low and reloads', (
    tester,
  ) async {
    final f = await _open(tester);
    await tester.tap(find.text('Price'));
    await tester.pump();
    expect(_last(f).refinements.sort, SearchSort.priceAsc);
    expect(f.repository.requests.last.page, 1);

    f.repository.complete(_last(f), 1, fakePage(10, 2, hasMore: false));
    await _settle(tester);
    await tester.tap(find.text('Price'));
    await tester.pump();
    expect(_last(f).refinements.sort, SearchSort.priceDesc);

    await tester.tap(find.text('Comprehensive'));
    await tester.pump();
    expect(_last(f).refinements.sort, SearchSort.bestMatch);
    expect(_last(f), _img, reason: 'back to the plain query');
  });

  testWidgets('Filter sheet: price range, sort buttons, chips, Confirm', (
    tester,
  ) async {
    final f = await _open(tester);
    await tester.tap(find.text('Filter'));
    await _settle(tester);
    expect(find.byType(SearchFilterSheet), findsOneWidget);
    for (final label in [
      'Price',
      'Minimum Price',
      'Maximum Price',
      'High to low',
      'Low to High',
      'Service Guarantee',
      'Ships Today',
      'Curated',
      'Selection 1688',
      'Ships in 24 hrs',
      'Ships in 48 hrs',
      '7-Day No Reason Return',
      'Service Quality',
      'Certified Factory',
      'Reset',
      'Confirm',
    ]) {
      expect(find.text(label), findsWidgets, reason: label);
    }

    await tester.enterText(find.byType(TextField).first, '10');
    await tester.enterText(find.byType(TextField).last, '99.5');
    await tester.tap(find.text('High to low'));
    await tester.tap(find.text('Curated'));
    await tester.tap(find.text('Certified Factory'));
    await tester.pump();
    // Nothing applies before Confirm.
    expect(_last(f).refinements, SearchRefinements.none);

    await tester.tap(find.text('Confirm'));
    await _settle(tester);
    expect(find.byType(SearchFilterSheet), findsNothing);
    expect(
      _last(f).refinements,
      const SearchRefinements(
        sort: SearchSort.priceDesc,
        priceStart: '10',
        priceEnd: '99.5',
        filters: {'isQqyx', 'certifiedFactory'},
      ),
    );
    // The badge counts the two filters.
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('the sheet reopens with the applied values; Reset clears all', (
    tester,
  ) async {
    final f = await _open(tester);
    await tester.tap(find.text('Filter'));
    await _settle(tester);
    await tester.enterText(find.byType(TextField).first, '5');
    await tester.tap(find.text('Ships Today'));
    await tester.tap(find.text('Confirm'));
    await _settle(tester);
    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.text('Filter'));
    await _settle(tester);
    expect(find.text('5'), findsOneWidget); // the min price input

    await tester.tap(find.text('Reset'));
    await _settle(tester);
    expect(find.byType(SearchFilterSheet), findsNothing);
    expect(_last(f).refinements, SearchRefinements.none);
    expect(find.text('1'), findsNothing);
  });

  testWidgets('dismissing the sheet changes nothing', (tester) async {
    final f = await _open(tester);
    await tester.tap(find.text('Filter'));
    await _settle(tester);
    await tester.tap(find.text('Ships Today'));
    await tester.tapAt(const Offset(195, 40)); // the scrim
    await _settle(tester);
    expect(find.byType(SearchFilterSheet), findsNothing);
    expect(_last(f).refinements, SearchRefinements.none);
  });

  testWidgets('filters and sort change only what the app asks for, not the '
      'request body (the endpoint has no such fields)', (tester) async {
    final f = await _open(tester);
    await tester.tap(find.text('Filter'));
    await _settle(tester);
    await tester.tap(find.text('Ships Today'));
    await tester.tap(find.text('Confirm'));
    await _settle(tester);
    expect(_last(f).refinements.filters, {'shipInToday'});
    expect(_last(f).img, 'tmp_a.jpg');
  });

  testWidgets('a result list is tall enough to scroll without overflow', (
    tester,
  ) async {
    await _open(tester);
    expect(tester.takeException(), isNull);
  });
}
