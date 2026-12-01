import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/features/auth/login_page.dart';
import 'package:jiyun_app_client/features/product/product_page.dart';
import 'package:jiyun_app_client/features/search/data/search_product.dart';
import 'package:jiyun_app_client/features/shop/shop_page.dart';
import 'package:jiyun_app_client/shared/widgets/error_state.dart';
import 'package:jiyun_app_client/shared/widgets/product_card.dart';
import 'package:jiyun_app_client/shared/widgets/skeleton_box.dart';

import '../home/home_test_support.dart';
import '../product/product_test_support.dart';
import 'shop_test_support.dart';

Future<ShopFixture> _open(
  WidgetTester tester, {
  String? route,
  String? token = 'tok',
  String locale = 'en',
  FakeShopRepository? repository,
  bool productFakes = false,
}) async {
  final f = ShopFixture(
    route: route ?? '/shop?platform=1688&shop_id=shop-1&shop_name=Fleet%20Runner%20Factory%20Store',
    token: token,
    locale: locale,
    repository: repository,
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

/// Skeletons and spinners animate forever, so `pumpAndSettle` would time out.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Finder get _gridScrollable => find
    .descendant(
      of: find.byType(CustomScrollView),
      matching: find.byType(Scrollable),
    )
    .first;

Finder _title(String text) => find.textContaining(text, findRichText: true);

void main() {
  homeTestSetUp();

  group('products', () {
    testWidgets('skeleton on first load, then the grid', (tester) async {
      final f = await _open(tester);
      expect(find.byType(SkeletonBox), findsWidgets);
      expect(find.byType(ProductCard), findsNothing);
      expect(f.repository.requests.single.page, 1);
      expect(f.repository.requests.single.query.listingShopId, 'shop-1');
      expect(f.repository.requests.single.query.keyword, '');

      f.repository.complete(shopQuery(), 1, shopPage(0, 6, hasMore: false));
      await _settle(tester);
      expect(find.byType(SkeletonBox), findsNothing);
      expect(find.byType(ProductCard), findsNWidgets(6));
      // 123.45 CNY at the fake rate 0.14 USD per CNY.
      expect(find.text('\$17.28'), findsNWidgets(6));
      expect(find.text('Fleet Runner Factory Store'), findsOneWidget);
      expect(find.text('1688 store'), findsOneWidget);
    });

    testWidgets('loading more, then "No more products"', (tester) async {
      final f = await _open(tester);
      f.repository.complete(shopQuery(), 1, shopPage(0, 20));
      await _settle(tester);
      expect(f.repository.requests.map((r) => r.page), [1]);

      await tester.scrollUntilVisible(
        find.text('Loading more…'),
        300,
        scrollable: _gridScrollable,
      );
      expect(f.repository.requests.map((r) => r.page), [1, 2]);

      f.repository.complete(shopQuery(), 2, shopPage(20, 4, hasMore: false));
      await _settle(tester);
      await tester.scrollUntilVisible(
        find.text('No more products'),
        300,
        scrollable: _gridScrollable,
      );
      expect(find.text('Loading more…'), findsNothing);
      expect(f.repository.requests.map((r) => r.page), [1, 2]);
    });

    testWidgets('empty: "No products found"', (tester) async {
      final f = await _open(tester);
      f.repository.complete(shopQuery(), 1, shopPage(0, 0, hasMore: false));
      await _settle(tester);
      expect(find.text('No products found'), findsOneWidget);
      expect(find.byType(ProductCard), findsNothing);
    });

    testWidgets('a failed first page shows the error; Try again reloads', (
      tester,
    ) async {
      final f = await _open(tester);
      f.repository.fail(shopQuery(), 1, const NetworkFailure());
      await _settle(tester);
      expect(find.byType(ErrorState), findsOneWidget);

      f.repository
        ..forget(shopQuery(), 1)
        ..complete(shopQuery(), 1, shopPage(0, 2, hasMore: false));
      await tester.tap(find.text('Try again'));
      await _settle(tester);
      expect(find.byType(ErrorState), findsNothing);
      expect(find.byType(ProductCard), findsNWidgets(2));
      expect(f.repository.requests.map((r) => r.page), [1, 1]);
    });

    testWidgets('pull to refresh reloads page 1 and resets the list', (
      tester,
    ) async {
      final f = await _open(tester);
      f.repository.complete(shopQuery(), 1, shopPage(0, 20));
      await _settle(tester);
      await tester.scrollUntilVisible(
        find.text('Loading more…'),
        300,
        scrollable: _gridScrollable,
      );
      f.repository.complete(shopQuery(), 2, shopPage(20, 2, hasMore: false));
      await _settle(tester);

      f.repository
        ..forget(shopQuery(), 1)
        ..complete(shopQuery(), 1, shopPage(100, 2, hasMore: false));
      // Back to the top, then pull past the trigger distance.
      for (var i = 0; i < 3; i++) {
        await tester.fling(_gridScrollable, const Offset(0, 2000), 4000);
        await _settle(tester);
      }
      await tester.drag(_gridScrollable, const Offset(0, 300));
      await _settle(tester);
      await tester.pump(const Duration(seconds: 2));
      expect(f.repository.requests.last.page, 1);
      expect(f.repository.requests.length, greaterThanOrEqualTo(3));
      expect(find.byType(ProductCard), findsNWidgets(2));
      expect(_title('Shop shoe 100'), findsOneWidget);
    });

    testWidgets('searching in the shop changes the request', (tester) async {
      final f = await _open(tester);
      f.repository.complete(shopQuery(), 1, shopPage(0, 4, hasMore: false));
      await _settle(tester);

      await tester.enterText(find.byType(TextField), '  sneaker ');
      await tester.tap(find.text('Search'));
      await tester.pump();
      final request = f.repository.requests.last;
      expect(request.query.keyword, 'sneaker');
      expect(request.page, 1);
      // The old items are gone while the new query loads.
      expect(find.byType(ProductCard), findsNothing);

      f.repository.complete(
        shopQuery(keyword: 'sneaker'),
        1,
        shopPage(40, 2, hasMore: false),
      );
      await _settle(tester);
      expect(_title('Shop shoe 40'), findsOneWidget);

      // An empty query lists every product again (the first result is kept).
      await tester.enterText(find.byType(TextField), '');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await _settle(tester);
      expect(find.byType(ProductCard), findsNWidgets(4));
    });

    testWidgets('Weidian shops use their own logo label and id', (
      tester,
    ) async {
      final f = await _open(
        tester,
        route:
            '/shop?platform=weidian&shop_id=w1&listing_shop_id=w9'
            '&shop_name=Daily%20Kicks',
      );
      final query = shopQuery(platform: 'weidian', listingShopId: 'w9');
      expect(f.repository.requests.single.query, query);
      expect(find.text('Weidian store'), findsOneWidget);
      f.repository.complete(query, 1, shopPage(0, 2, hasMore: false));
      await _settle(tester);
      expect(find.byType(ProductCard), findsNWidgets(2));
    });

    testWidgets('an unsupported platform is the empty state, no request', (
      tester,
    ) async {
      final f = await _open(
        tester,
        route: '/shop?platform=taobao&shop_id=t1&shop_name=Urban',
      );
      expect(f.repository.requests, isEmpty);
      expect(find.text('No products found'), findsOneWidget);
      expect(find.text('Taobao store'), findsOneWidget);
    });

    testWidgets('tapping a card opens the product', (tester) async {
      final f = await _open(tester, productFakes: true);
      f.repository.complete(shopQuery(), 1, shopPage(0, 2, hasMore: false));
      await _settle(tester);
      await tester.tap(_title('Shop shoe 1'));
      await tester.pumpAndSettle();
      final page = tester.widget<ProductPage>(find.byType(ProductPage));
      expect(page.channel, '1688');
      expect(page.id, 'p1');
    });

    testWidgets('a product without a channel opens on the shop\'s platform', (
      tester,
    ) async {
      final f = await _open(tester, productFakes: true);
      f.repository.complete(
        shopQuery(),
        1,
        ProductSearchPage(items: [shopProduct(7, channel: '')], hasMore: false),
      );
      await _settle(tester);
      await tester.tap(_title('Shop shoe 7'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<ProductPage>(find.byType(ProductPage)).channel,
        '1688',
      );
    });

    testWidgets('a guest is sent to sign in', (tester) async {
      await _open(tester, token: null);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(ShopPage), findsNothing);
    });
  });

  group('subscription', () {
    testWidgets('reads the initial state from the API', (tester) async {
      final repo = FakeShopRepository()..subscription = 'sub-9';
      await _open(tester, repository: repo);
      expect(repo.calls, ['status 1688:shop-1']);
      expect(find.text('Favorited'), findsOneWidget);
      expect(find.text('Add to Favorites'), findsNothing);
    });

    testWidgets('add: optimistic, then saved toast; remove goes back', (
      tester,
    ) async {
      final repo = FakeShopRepository();
      final f = await _open(tester, repository: repo);
      f.repository.complete(shopQuery(), 1, shopPage(0, 2, hasMore: false));
      await _settle(tester);
      expect(find.text('Add to Favorites'), findsOneWidget);

      repo.gate = Completer<void>();
      await tester.tap(find.text('Add to Favorites'));
      await tester.pump();
      // Optimistic: already "Favorited" while the request is in flight.
      expect(find.text('Favorited'), findsOneWidget);
      // A second tap in flight is ignored.
      await tester.tap(find.text('Favorited'));
      await tester.pump();
      repo.gate!.complete();
      await _settle(tester);
      expect(repo.calls.where((c) => c.startsWith('subscribe')), hasLength(1));
      final call = repo.calls.firstWhere((c) => c.startsWith('subscribe'));
      expect(call, contains('1688:shop-1'));
      expect(call, contains('name=Fleet Runner Factory Store'));
      expect(
        call,
        endsWith('url=https://shop.example/shop?platform=1688&shop_id=shop-1'),
      );
      expect(f.toaster.messages, ['success: Saved successfully']);
      expect(find.text('Favorited'), findsOneWidget);

      repo.gate = null;
      await tester.tap(find.text('Favorited'));
      await _settle(tester);
      expect(repo.calls.last, 'unsubscribe sub-1');
      expect(find.text('Add to Favorites'), findsOneWidget);
      expect(f.toaster.messages.last, 'success: Deleted successfully');
    });

    testWidgets('the saved link is the https shop page of the site', (
      tester,
    ) async {
      final repo = FakeShopRepository();
      final f = ShopFixture(
        repository: repo,
        route: '/shop?platform=1688&shop_id=shop-1&listing_shop_id=l-2',
        siteOrigin: 'https://store.example.com',
      );
      await tester.pumpWidget(await f.app(tester));
      await _settle(tester);
      await tester.tap(find.text('Add to Favorites'));
      await _settle(tester);
      expect(
        repo.calls.last,
        'subscribe 1688:shop-1 name=null url=https://store.example.com/shop'
        '?platform=1688&shop_id=shop-1&listing_shop_id=l-2',
      );
    });

    testWidgets('an http site (local API) saves no link: the API wants https', (
      tester,
    ) async {
      final repo = FakeShopRepository();
      final f = ShopFixture(
        repository: repo,
        siteOrigin: 'http://127.0.0.1:8787',
      );
      await tester.pumpWidget(await f.app(tester));
      await _settle(tester);
      await tester.tap(find.text('Add to Favorites'));
      await _settle(tester);
      expect(repo.calls.last, endsWith('url=null'));
    });

    testWidgets('failure rolls the button back and shows the error', (
      tester,
    ) async {
      final repo = FakeShopRepository()
        ..subscribeError = const NetworkFailure();
      final f = await _open(tester, repository: repo);
      await tester.tap(find.text('Add to Favorites'));
      await _settle(tester);
      expect(find.text('Add to Favorites'), findsOneWidget);
      expect(find.text('Favorited'), findsNothing);
      expect(f.toaster.messages.single, startsWith('error: '));
    });

    testWidgets('a failed removal keeps it favorited', (tester) async {
      final repo = FakeShopRepository()
        ..subscription = 'sub-9'
        ..subscribeError = const NetworkFailure();
      final f = await _open(tester, repository: repo);
      await tester.tap(find.text('Favorited'));
      await _settle(tester);
      expect(find.text('Favorited'), findsOneWidget);
      expect(f.toaster.messages.single, startsWith('error: '));
    });

    testWidgets(
      'a failed status read still allows tapping (the website reads again)',
      (tester) async {
        final repo = FakeShopRepository()..statusError = const NetworkFailure();
        await _open(tester, repository: repo);
        // The failed read still enables the button (the website reads on tap).
        await tester.tap(find.text('Add to Favorites'));
        await _settle(tester);
        expect(
          repo.calls.where((c) => c.startsWith('subscribe')),
          hasLength(1),
        );
      },
    );
  });

  group('right to left', () {
    testWidgets('Arabic lays the page out right to left', (tester) async {
      final f = await _open(tester, locale: 'ar');
      f.repository.complete(
        shopQuery(language: 'ar'),
        1,
        shopPage(0, 2, hasMore: false),
      );
      await _settle(tester);
      expect(
        Directionality.of(tester.element(find.byType(ShopPage))),
        TextDirection.rtl,
      );
      expect(find.byType(ProductCard), findsNWidgets(2));
      expect(tester.takeException(), isNull);
      // The shop card's name starts on the right, the button on the left.
      final name = tester.getCenter(find.text('Fleet Runner Factory Store'));
      final button = tester.getCenter(find.text('أضف إلى المفضلة'));
      expect(name.dx, greaterThan(button.dx));
    });
  });
}
