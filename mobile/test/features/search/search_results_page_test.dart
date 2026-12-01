import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/features/auth/login_page.dart';
import 'package:jiyun_app_client/features/product/product_page.dart';
import 'package:jiyun_app_client/features/search/data/search_product.dart';
import 'package:jiyun_app_client/features/search/data/search_query.dart';
import 'package:jiyun_app_client/features/search/search_page.dart';
import 'package:jiyun_app_client/features/search/search_results_page.dart';
import 'package:jiyun_app_client/features/search/widgets/search_source_tabs.dart';
import 'package:jiyun_app_client/shared/widgets/error_state.dart';
import 'package:jiyun_app_client/shared/widgets/product_card.dart';
import 'package:jiyun_app_client/shared/widgets/skeleton_box.dart';

import '../../support/test_app.dart';
import '../home/home_test_support.dart';
import '../product/product_test_support.dart';
import 'search_test_support.dart';

const _kw = SearchQuery(keyword: 'running shoes', language: 'en');

Future<SearchFixture> _open(
  WidgetTester tester, {
  String route = '/search/results?keyword=running%20shoes',
  String? token,
  FakeSearchRepository? repository,
  bool productFakes = false,
}) async {
  final f = SearchFixture(
    route: route,
    token: productFakes ? 'tok' : token,
    repository: repository ?? FakeSearchRepository(),
    extraOverrides: productFakes
        ? productOverrides(
            FakeProductRepository(
              product: fakeProductJson(images: 0, video: false),
            ),
          )
        : const [],
  );
  await tester.pumpWidget(await f.app(tester));
  await _settle(tester);
  return f;
}

Finder get _gridScrollable => find
    .descendant(
      of: find.byType(CustomScrollView),
      matching: find.byType(Scrollable),
    )
    .first;

Finder _title(String text) => find.textContaining(text, findRichText: true);

/// Skeletons and spinners animate forever, so `pumpAndSettle` would time out.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  homeTestSetUp();

  testWidgets('first load shows the skeleton, then the grid', (tester) async {
    final f = await _open(tester);
    expect(find.byType(SkeletonBox), findsWidgets);
    expect(find.byType(ProductCard), findsNothing);
    expect(f.repository.requests.single.page, 1);
    expect(
      f.repository.requests.single.query.channel,
      SearchChannel.alibaba1688,
    );
    expect(f.repository.requests.single.query.keyword, 'running shoes');

    f.repository.complete(_kw, 1, fakePage(0, 6, hasMore: false));
    await _settle(tester);
    expect(find.byType(SkeletonBox), findsNothing);
    expect(find.byType(ProductCard), findsNWidgets(6));
    expect(_title('Running shoe 0'), findsOneWidget);
  });

  testWidgets(
    'the Searching line uses the full padded width and start alignment',
    (tester) async {
      await _open(tester);
      final searching = find.textContaining(
        'Searching "running shoes" … here\'s what we found',
      );
      final page = tester.getRect(find.byType(SearchResultsPage));
      final line = tester.getRect(searching);
      expect(line.left, page.left + 16);
      expect(line.right, page.right - 16);
      expect(tester.widget<Text>(searching).textAlign, TextAlign.start);
    },
  );

  testWidgets('a category shows its name; the API keyword does the search', (
    tester,
  ) async {
    final f = await _open(
      tester,
      route: '/search/results?keyword=kw%20xyz&category=Shoes',
    );
    expect(find.textContaining('"Shoes"'), findsOneWidget);
    expect(find.textContaining('kw xyz'), findsNothing);
    expect(f.repository.requests.single.query.keyword, 'kw xyz');
  });

  testWidgets('cards: price in the display currency, no sort or filter', (
    tester,
  ) async {
    final f = await _open(tester);
    f.repository.complete(_kw, 1, fakePage(0, 2, hasMore: false));
    await _settle(tester);
    // 123.45 CNY at the fake rate 0.14 USD per CNY.
    expect(find.text('\$17.28'), findsNWidgets(2));
    expect(find.text('Comprehensive'), findsNothing);
    expect(find.text('Filter'), findsNothing);
  });

  testWidgets('a product without a price shows none', (tester) async {
    final f = await _open(tester);
    f.repository.complete(
      _kw,
      1,
      ProductSearchPage(items: [fakeProduct(0, cents: null)], hasMore: false),
    );
    await _settle(tester);
    expect(find.byType(ProductCard), findsOneWidget);
    expect(find.textContaining('\$'), findsNothing);
  });

  testWidgets('tapping a card opens the product', (tester) async {
    final f = await _open(tester, productFakes: true);
    f.repository.complete(_kw, 1, fakePage(0, 2, hasMore: false));
    await _settle(tester);
    await tester.tap(_title('Running shoe 1'));
    await tester.pumpAndSettle();
    final page = tester.widget<ProductPage>(find.byType(ProductPage));
    expect(page.channel, '1688');
    expect(page.id, 'p1');
  });

  testWidgets('source tabs share the screen width with large text', (
    tester,
  ) async {
    usePhoneSurface(tester);
    tester.view.physicalSize = const Size(320, 844);
    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: SearchSourceTabs(
            selected: SearchChannel.alibaba1688,
            onSelect: (_) {},
          ),
        ),
        textScale: 2,
      ),
    );
    final bar = tester.getRect(find.byType(SearchSourceTabs));
    expect(bar.left, 0);
    expect(bar.right, 320);

    var tabStart = bar.left;
    for (final channel in SearchChannel.values) {
      final tab = tester.getRect(find.bySemanticsLabel(channel.label));
      expect(tab.left, closeTo(tabStart, 0.001));
      expect(
        tab.width,
        closeTo(bar.width / SearchChannel.values.length, 0.001),
      );
      tabStart = tab.right;
    }
  });

  testWidgets('source tabs search again in that marketplace', (tester) async {
    final f = await _open(tester);
    f.repository.complete(_kw, 1, fakePage(0, 4, hasMore: false));
    await _settle(tester);

    await tester.tap(find.text('Taobao'));
    await tester.pump();
    final taobao = _kw.copyWith(channel: SearchChannel.taobao);
    expect(f.repository.requests.last.query, taobao);
    expect(find.byType(ProductCard), findsNothing);
    expect(find.byType(SkeletonBox), findsWidgets);

    f.repository.complete(taobao, 1, fakePage(50, 2, hasMore: false));
    await _settle(tester);
    expect(_title('Running shoe 50'), findsOneWidget);

    await tester.tap(find.text('Weidian'));
    await tester.pump();
    expect(f.repository.requests.last.query.channel, SearchChannel.weidian);
  });

  testWidgets('infinite scroll: loading more, then "No more products"', (
    tester,
  ) async {
    final f = await _open(tester);
    f.repository.complete(_kw, 1, fakePage(0, 20));
    await _settle(tester);
    expect(f.repository.requests.map((r) => r.page), [1]);

    // Scrolling towards the end asks for page 2 and shows the footer.
    await tester.scrollUntilVisible(
      find.text('Loading more…'),
      300,
      scrollable: _gridScrollable,
    );
    expect(f.repository.requests.map((r) => r.page), [1, 2]);

    f.repository.complete(_kw, 2, fakePage(20, 4, hasMore: false));
    await _settle(tester);
    await tester.scrollUntilVisible(
      find.text('No more products'),
      300,
      scrollable: _gridScrollable,
    );
    expect(find.text('Loading more…'), findsNothing);
    expect(f.repository.requests.map((r) => r.page), [1, 2]);
  });

  testWidgets('no results: the magnifier and "No products found"', (
    tester,
  ) async {
    final f = await _open(tester);
    f.repository.complete(_kw, 1, fakePage(0, 0, hasMore: false));
    await _settle(tester);
    expect(find.text('No products found'), findsOneWidget);
    expect(find.byType(ProductCard), findsNothing);
  });

  testWidgets('a failed first page shows the error; Try again reloads', (
    tester,
  ) async {
    final f = await _open(tester);
    f.repository.fail(_kw, 1, const NetworkFailure());
    await _settle(tester);
    expect(find.byType(ErrorState), findsOneWidget);
    expect(
      find.text('Network error, check your connection and try again'),
      findsOneWidget,
    );

    f.repository
      ..forget(_kw, 1)
      ..complete(_kw, 1, fakePage(0, 2, hasMore: false));
    await tester.tap(find.text('Try again'));
    await _settle(tester);
    expect(find.byType(ErrorState), findsNothing);
    expect(find.byType(ProductCard), findsNWidgets(2));
    expect(f.repository.requests.map((r) => r.page), [1, 1]);
  });

  testWidgets('pull to refresh reloads the first page', (tester) async {
    final f = await _open(tester);
    f.repository.complete(_kw, 1, fakePage(0, 4, hasMore: false));
    await _settle(tester);
    expect(_title('Running shoe 0'), findsOneWidget);

    f.repository
      ..forget(_kw, 1)
      ..complete(_kw, 1, fakePage(70, 2, hasMore: false));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 300));
    await _settle(tester);
    await _settle(tester);
    expect(f.repository.requests.map((r) => r.page), [1, 1]);
    expect(_title('Running shoe 0'), findsNothing);
    expect(_title('Running shoe 70'), findsOneWidget);
  });

  testWidgets('a failed refresh keeps the list and toasts the reason', (
    tester,
  ) async {
    final f = await _open(tester);
    f.repository.complete(_kw, 1, fakePage(0, 4, hasMore: false));
    await _settle(tester);

    f.repository
      ..forget(_kw, 1)
      ..fail(_kw, 1, const TimeoutFailure());
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 300));
    await _settle(tester);
    await _settle(tester);
    expect(_title('Running shoe 0'), findsOneWidget);
    expect(f.toaster.messages, [
      'error: The request timed out, please try again',
    ]);
  });

  testWidgets('the bar is display-only: it opens Search with the term', (
    tester,
  ) async {
    final f = await _open(tester);
    f.repository.complete(_kw, 1, fakePage(0, 2, hasMore: false));
    await _settle(tester);
    expect(find.byType(TextField), findsNothing);

    await tester.tap(find.text('running shoes').first);
    await tester.pumpAndSettle();
    expect(find.byType(SearchPage), findsOneWidget);
    final controller = tester
        .widget<EditableText>(find.byType(EditableText))
        .controller;
    expect(controller.text, 'running shoes');

    // Searching something else stacks new results over the old ones.
    await tester.enterText(find.byType(TextField), 'hoodie');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      tester.widget<SearchResultsPage>(find.byType(SearchResultsPage)).keyword,
      'hoodie',
    );
  });

  testWidgets('the bar\'s Search button also opens Search', (tester) async {
    await _open(tester);
    await tester.tap(find.text('Search').last);
    await tester.pumpAndSettle();
    expect(find.byType(SearchPage), findsOneWidget);
  });

  testWidgets('guests opening image results are sent to sign in', (
    tester,
  ) async {
    await _open(tester, route: '/search/results?img=tmp_a.jpg');
    expect(find.byType(LoginPage), findsOneWidget);
  });
}
