import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/features/categories/categories_page.dart';
import 'package:jiyun_app_client/features/categories/data/category_tree.dart';
import 'package:jiyun_app_client/features/categories/data/product_categories.dart';
import 'package:jiyun_app_client/features/search/search_page.dart';
import 'package:jiyun_app_client/features/search/search_image_page.dart';
import 'package:jiyun_app_client/features/search/search_results_page.dart';
import 'package:jiyun_app_client/shared/widgets/category_image.dart';
import 'package:jiyun_app_client/shared/widgets/empty_state.dart';
import 'package:jiyun_app_client/shared/widgets/error_state.dart';
import 'package:jiyun_app_client/shared/widgets/skeleton_box.dart';

import '../../support/home_fakes.dart';
import '../home/home_test_support.dart';

/// Electronics > [Smart > Home, Kits; Audio (no children); Big > 30 items],
/// Fashion > Shoes (no children), Empty (no children).
List<ProductCategory> _tree() => [
  fakeCategory(1, name: 'Electronics'),
  fakeCategory(2, name: 'Fashion'),
  fakeCategory(3, name: 'Bare'),
  fakeCategory(10, parentId: 'c1', name: 'Smart'),
  fakeCategory(11, parentId: 'c1', name: 'Audio'),
  fakeCategory(12, parentId: 'c1', name: 'Big'),
  fakeCategory(100, parentId: 'c10', name: 'Smart Home'),
  fakeCategory(101, parentId: 'c10', name: 'Kits'),
  for (var i = 0; i < 30; i++)
    fakeCategory(200 + i, parentId: 'c12', name: 'Item $i'),
  fakeCategory(20, parentId: 'c2', name: 'Shoes'),
];

Future<HomeFixture> _open(
  WidgetTester tester, {
  HomeFixture? fixture,
  bool settle = true,
}) async {
  final f = fixture ?? HomeFixture(categories: () async => _tree());
  usePhoneSurface(tester);
  tester.platformDispatcher.defaultRouteNameTestValue = '/categories';
  addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
  await tester.pumpWidget(await f.app());
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(milliseconds: 100));
  }
  return f;
}

double _panelOffset(WidgetTester tester) => tester
    .state<ScrollableState>(
      find
          .descendant(
            of: find.byType(CategoriesPage),
            matching: find.byType(Scrollable),
          )
          .last,
    )
    .position
    .pixels;

void main() {
  homeTestSetUp();

  group('buildCategoryTree', () {
    test(
      'groups by parent in API order and ignores orphans / deeper levels',
      () {
        final tree = buildCategoryTree([
          ...(_tree()),
          fakeCategory(900, parentId: 'missing', name: 'Orphan'),
          fakeCategory(300, parentId: 'c100', name: 'Level 4'),
        ]);
        expect(tree.map((n) => n.category.name), [
          'Electronics',
          'Fashion',
          'Bare',
        ]);
        final smart = tree.first.children.first;
        expect(smart.children.map((n) => n.category.name), [
          'Smart Home',
          'Kits',
        ]);
        expect(smart.children.first.children, isEmpty);
        // A second-level category without children is its own only tile.
        final audio = tree.first.children[1];
        expect(audio.tiles.map((c) => c.name), ['Audio']);
        expect(smart.tiles.map((c) => c.name), ['Smart Home', 'Kits']);
      },
    );
  });

  testWidgets('selects the first category and groups its sub-categories', (
    tester,
  ) async {
    await _open(tester);
    expect(find.byType(CategoriesPage), findsOneWidget);
    // Rail: every top-level category.
    for (final name in ['Electronics', 'Fashion', 'Bare']) {
      expect(find.text(name), findsOneWidget);
    }
    // Panel: second-level headings; Smart has two tiles; Audio shows itself.
    expect(find.text('Smart'), findsOneWidget);
    expect(find.text('Smart Home'), findsOneWidget);
    expect(find.text('Kits'), findsOneWidget);
    expect(find.text('Audio'), findsNWidgets(2)); // heading + its only tile
    expect(find.text('Shoes'), findsNothing);
    // 60 px round images, placeholders without URL.
    expect(
      tester.getSize(find.byType(CategoryImage).first),
      const Size(60, 60),
    );
    expect(find.byType(CategoryImagePlaceholder), findsWidgets);
  });

  testWidgets('the rail changes the panel, which starts at the top', (
    tester,
  ) async {
    await _open(tester);
    await tester.drag(find.text('Smart'), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(_panelOffset(tester), greaterThan(0));

    await tester.tap(find.text('Fashion'));
    await tester.pumpAndSettle();
    expect(find.text('Shoes'), findsNWidgets(2));
    expect(find.text('Smart'), findsNothing);

    await tester.tap(find.text('Electronics'));
    await tester.pumpAndSettle();
    expect(_panelOffset(tester), 0);
    expect(find.text('Smart'), findsOneWidget);
  });

  testWidgets('a top-level category without children says so', (tester) async {
    await _open(tester);
    await tester.tap(find.text('Bare'));
    await tester.pumpAndSettle();
    expect(find.text('No sub-categories'), findsOneWidget);
  });

  testWidgets('a tile runs a product search with the category', (tester) async {
    await _open(tester);
    await tester.tap(find.text('Kits'));
    await tester.pumpAndSettle();
    final page = tester.widget<SearchResultsPage>(
      find.byType(SearchResultsPage),
    );
    expect(page.keyword, 'keyword 101');
    expect(page.category, 'Kits');
    expect(page.img, isNull);
  });

  testWidgets('a second-level category without children searches itself', (
    tester,
  ) async {
    await _open(tester);
    // The tile (the second "Audio"; the first is the heading).
    await tester.tap(find.text('Audio').last);
    await tester.pumpAndSettle();
    final page = tester.widget<SearchResultsPage>(
      find.byType(SearchResultsPage),
    );
    expect(page.keyword, 'keyword 11');
    expect(page.category, 'Audio');
  });

  testWidgets('the search bar opens Search', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(tester);
    await tester.tap(find.text('Enter product name/link'));
    await tester.pumpAndSettle();
    expect(find.byType(SearchPage), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    semantics.dispose();
  });

  testWidgets('the camera opens image search for a signed-in customer', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _open(
      tester,
      fixture: HomeFixture(token: 'tok', categories: () async => _tree()),
    );
    await tester.tap(find.bySemanticsLabel('Upload image to search'));
    await tester.pumpAndSettle();
    expect(find.byType(SearchImagePage), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('the selection survives a tab switch', (tester) async {
    await _open(tester);
    await tester.tap(find.text('Fashion'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Categories').last);
    await tester.pumpAndSettle();
    expect(find.text('Shoes'), findsNWidgets(2));
  });

  testWidgets(
    'falls back to the first category when the selected one is gone',
    (tester) async {
      var reloaded = false;
      final f = await _open(
        tester,
        fixture: HomeFixture(
          categories: () async =>
              reloaded ? _tree().where((c) => c.id != 'c2').toList() : _tree(),
        ),
      );
      await tester.tap(find.text('Fashion'));
      await tester.pumpAndSettle();
      expect(find.text('Shoes'), findsNWidgets(2));

      reloaded = true;
      f.container.invalidate(productCategoriesProvider);
      await tester.pumpAndSettle();
      expect(find.text('Fashion'), findsNothing);
      expect(find.text('Smart'), findsOneWidget);
    },
  );

  testWidgets('shows the skeleton while loading', (tester) async {
    final pending = Completer<List<ProductCategory>>();
    await _open(
      tester,
      fixture: HomeFixture(categories: () => pending.future),
      settle: false,
    );
    expect(find.byType(SkeletonBox), findsWidgets);
    expect(find.text('Electronics'), findsNothing);
    // Search stays usable while loading.
    expect(find.text('Enter product name/link'), findsOneWidget);

    pending.complete(_tree());
    await tester.pumpAndSettle();
    expect(find.byType(SkeletonBox), findsNothing);
    expect(find.text('Electronics'), findsOneWidget);
  });

  testWidgets('shows an error with retry', (tester) async {
    var attempts = 0;
    await _open(
      tester,
      fixture: HomeFixture(
        categories: () async {
          if (++attempts == 1) throw const NetworkFailure();
          return _tree();
        },
      ),
    );
    expect(find.byType(ErrorState), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(ErrorState), findsNothing);
    expect(find.text('Electronics'), findsOneWidget);
    expect(attempts, 2);
  });

  testWidgets('no categories shows the empty state', (tester) async {
    await _open(tester, fixture: HomeFixture(categories: () async => []));
    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.text('No data'), findsOneWidget);
  });

  testWidgets('an image URL keeps the placeholder until it loads', (
    tester,
  ) async {
    await _open(
      tester,
      fixture: HomeFixture(
        categories: () async => [
          fakeCategory(1, name: 'Electronics'),
          fakeCategory(10, parentId: 'c1', name: 'Smart'),
          fakeCategory(
            100,
            parentId: 'c10',
            name: 'Smart Home',
            imageUrl: 'https://img.example/a.jpg',
          ),
        ],
      ),
      settle: false,
    );
    expect(find.text('Smart Home'), findsOneWidget);
    expect(find.byType(CategoryImagePlaceholder), findsOneWidget);
  });

  testWidgets('RTL: the rail is on the right and the bar on its start', (
    tester,
  ) async {
    await _open(
      tester,
      fixture: HomeFixture(locale: 'ar', categories: () async => _tree()),
    );
    final rail = tester.getRect(find.text('Electronics'));
    final panel = tester.getRect(find.text('Smart Home'));
    expect(rail.center.dx, greaterThan(panel.center.dx));
    // 96-wide rail flush with the right edge; text starts at its right side.
    expect(rail.right, greaterThan(390 - 96));
    expect(rail.right, lessThanOrEqualTo(390));
  });
}
