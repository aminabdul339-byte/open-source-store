import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/prefs/prefs.dart';
import 'package:jiyun_app_client/features/auth/login_page.dart';
import 'package:jiyun_app_client/features/home/home_page.dart';
import 'package:jiyun_app_client/features/product/product_page.dart';
import 'package:jiyun_app_client/features/search/search_image_page.dart';
import 'package:jiyun_app_client/features/search/search_page.dart';
import 'package:jiyun_app_client/features/search/search_results_page.dart';
import 'package:jiyun_app_client/shared/widgets/platform_logo.dart';

import '../home/home_test_support.dart';
import '../product/product_test_support.dart';
import 'search_test_support.dart';

Future<SearchFixture> _open(
  WidgetTester tester, {
  String route = '/search',
  List<String> history = const [],
  String? token,
  bool productFakes = false,
}) async {
  final f = SearchFixture(
    route: route,
    token: productFakes ? 'tok' : token,
    extraOverrides: productFakes
        ? productOverrides(
            FakeProductRepository(
              product: fakeProductJson(images: 0, video: false),
            ),
          )
        : const [],
  );
  final app = await f.app(tester);
  if (history.isNotEmpty) {
    await f.home.prefs.setStringList(PrefKeys.searchHistory, history);
  }
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
  return f;
}

Finder get _input => find.byType(TextField);

List<String> _history(SearchFixture f) =>
    f.home.prefs.getStringList(PrefKeys.searchHistory) ?? const [];

void main() {
  homeTestSetUp();

  testWidgets('opens with the input focused and the keyboard up', (
    tester,
  ) async {
    await _open(tester);
    expect(find.byType(SearchPage), findsOneWidget);
    final editable = tester.widget<EditableText>(find.byType(EditableText));
    expect(editable.focusNode.hasFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
    expect(find.text('Enter product name/link'), findsOneWidget);
    expect(find.text('Search'), findsOneWidget);
  });

  testWidgets('no history: the how-to card with the three platforms', (
    tester,
  ) async {
    await _open(tester);
    expect(find.text('Search history'), findsNothing);
    expect(
      find.textContaining('paste a product link from Taobao, 1688 or Weidian'),
      findsOneWidget,
    );
    final logos = tester
        .widgetList<PlatformLogo>(find.byType(PlatformLogo))
        .map((l) => l.platform);
    expect(logos, ['taobao', '1688', 'weidian']);
  });

  testWidgets('the clear button shows with text and empties the input', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _open(tester);
    expect(find.bySemanticsLabel('Clear'), findsNothing);
    await tester.enterText(_input, 'running');
    await tester.pump();
    expect(find.bySemanticsLabel('Clear'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Clear'));
    await tester.pump();
    expect(find.text('running'), findsNothing);
    expect(find.bySemanticsLabel('Clear'), findsNothing);
    semantics.dispose();
  });

  testWidgets('empty or blank input shows the toast and stays', (tester) async {
    final f = await _open(tester);
    await tester.tap(find.text('Search'));
    await tester.pump();
    expect(f.toaster.messages, ['info: Please enter a product name or link']);

    await tester.enterText(_input, '   ');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(f.toaster.messages, hasLength(2));
    expect(find.byType(SearchPage), findsOneWidget);
    expect(_history(f), isEmpty);
  });

  testWidgets('a keyword opens the results and is remembered', (tester) async {
    final f = await _open(tester);
    await tester.enterText(_input, '  running shoes ');
    await tester.tap(find.text('Search'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final page = tester.widget<SearchResultsPage>(
      find.byType(SearchResultsPage),
    );
    expect(page.keyword, 'running shoes');
    expect(page.img, isNull);
    // The Search page is replaced, not stacked under the results.
    expect(find.byType(SearchPage), findsNothing);
    expect(_history(f), ['running shoes']);
  });

  testWidgets('the keyboard search key does the same', (tester) async {
    final f = await _open(tester);
    await tester.enterText(_input, 'phone case');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      tester.widget<SearchResultsPage>(find.byType(SearchResultsPage)).keyword,
      'phone case',
    );
    expect(_history(f), ['phone case']);
  });

  testWidgets('a pasted product link opens that product', (tester) async {
    final f = await _open(tester, productFakes: true);
    const link = 'https://item.taobao.com/item.htm?id=7820123456';
    await tester.enterText(_input, link);
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();

    final page = tester.widget<ProductPage>(find.byType(ProductPage));
    expect(page.channel, 'taobao');
    expect(page.id, '7820123456');
    expect(find.byType(SearchResultsPage), findsNothing);
    // Links are remembered like keywords.
    expect(_history(f), [link]);
  });

  testWidgets('a short link goes to the product page whole', (tester) async {
    await _open(tester, productFakes: true);
    const link = 'https://e.tb.cn/h.abc123?tk=x';
    await tester.enterText(_input, link);
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    final page = tester.widget<ProductPage>(find.byType(ProductPage));
    expect(page.channel, 'taobao');
    expect(page.id, link);
  });

  testWidgets('history chips: newest first, tap searches again', (
    tester,
  ) async {
    final f = await _open(tester, history: ['hoodie', 'tote bag', 'earbuds']);
    expect(find.text('Search history'), findsOneWidget);
    expect(find.textContaining('paste a product link'), findsNothing);
    final terms = ['hoodie', 'tote bag', 'earbuds'];
    final reading = [...terms]
      ..sort((a, b) {
        final p = tester.getTopLeft(find.text(a));
        final q = tester.getTopLeft(find.text(b));
        // Rows first, then left to right.
        return p.dy != q.dy ? p.dy.compareTo(q.dy) : p.dx.compareTo(q.dx);
      });
    expect(reading, terms);

    await tester.tap(find.text('earbuds'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      tester.widget<SearchResultsPage>(find.byType(SearchResultsPage)).keyword,
      'earbuds',
    );
    // De-duplicated and moved to the front.
    expect(_history(f), ['earbuds', 'hoodie', 'tote bag']);
  });

  testWidgets('a long term is cut with an ellipsis inside its chip', (
    tester,
  ) async {
    final long = 'https://item.taobao.com/item.htm?id=${'7' * 200}';
    await _open(tester, history: [long]);
    final chip = tester.getRect(find.text(long));
    expect(chip.right, lessThanOrEqualTo(390));
    final text = tester.widget<Text>(find.text(long));
    expect(text.overflow, TextOverflow.ellipsis);
    expect(text.maxLines, 1);
  });

  testWidgets('trash asks first; Cancel keeps, Clear empties to the how-to', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final f = await _open(tester, history: ['hoodie']);
    await tester.tap(find.bySemanticsLabel('Clear search history'));
    await tester.pumpAndSettle();
    expect(find.text('Clear search history?'), findsOneWidget);
    expect(
      find.text('Your recent searches on this device will be removed.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('hoodie'), findsOneWidget);
    expect(_history(f), ['hoodie']);

    await tester.tap(find.bySemanticsLabel('Clear search history'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(find.text('hoodie'), findsNothing);
    expect(find.text('Search history'), findsNothing);
    expect(find.textContaining('paste a product link'), findsOneWidget);
    expect(_history(f), isEmpty);
    semantics.dispose();
  });

  testWidgets('the route prefills the input', (tester) async {
    await _open(tester, route: '/search?q=running%20shoes');
    final controller = tester
        .widget<EditableText>(find.byType(EditableText))
        .controller;
    expect(controller.text, 'running shoes');
  });

  testWidgets('the camera: guests sign in first, customers get image search', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _open(tester);
    await tester.tap(find.bySemanticsLabel('Upload image to search'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('the camera opens image search for a signed-in customer', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _open(tester, token: 'tok');
    await tester.tap(find.bySemanticsLabel('Upload image to search'));
    await tester.pumpAndSettle();
    expect(find.byType(SearchImagePage), findsOneWidget);
    semantics.dispose();
  });

  testWidgets(
    'back from the Search page leaves for Home when nothing is below',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await _open(tester);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsOneWidget);
      semantics.dispose();
    },
  );
}
