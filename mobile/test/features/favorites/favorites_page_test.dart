import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/router.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/features/favorites/widgets/favorite_cards.dart';
import 'package:jiyun_app_client/features/product/product_page.dart';
import 'package:jiyun_app_client/features/shop/shop_page.dart';
import 'package:jiyun_app_client/shared/widgets/empty_state.dart';
import 'package:jiyun_app_client/shared/widgets/platform_logo.dart';
import 'package:jiyun_app_client/shared/widgets/skeleton_box.dart';

import '../../support/fake_adapter.dart';
import '../home/home_test_support.dart';
import 'activity_test_support.dart';

Map<String, Object?> _shop(
  String id, {
  String channel = '1688',
  String? name,
  String? url,
}) => {
  'id': 'saved-$id',
  'channel': channel,
  'shopId': id,
  'name': name,
  'url': url,
  'imageUrl': null,
  'createdAt': 0,
};

FakeReply _ok() => FakeReply.json({
  'data': {'ok': true},
  'requestId': 'req_delete',
});

void main() {
  homeTestSetUp();

  for (final shops in [false, true]) {
    final path = shops ? shopsPath : favoritesPath;
    final label = shops ? 'shops' : 'products';
    final tab = shops ? 'shops' : null;
    Map<String, Object?> item(String id) => shops
        ? _shop(id, name: 'Shop $id')
        : savedProduct(id, title: 'Product $id');

    testWidgets('$label show skeleton, server error, retry and empty', (
      tester,
    ) async {
      final f = ActivityFixture();
      f.http
        ..enqueue(
          activityError(
            '$label unavailable',
            delay: const Duration(seconds: 1),
          ),
        )
        ..enqueue(activityPage([], pageSize: 10));

      await f.open(tester, FavoritesRoute(tab: tab).location);
      expect(find.byType(SkeletonBox), findsNWidgets(shops ? 12 : 24));

      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text(serviceUnavailableKey), findsOneWidget);
      expect(f.pages(path), [1]);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(f.pages(path), [1, 1]);
      expect(
        f.requests(path).every((req) => req.queryParameters['pageSize'] == 10),
        isTrue,
      );
      expect(
        tester.widget<EmptyState>(find.byType(EmptyState)).illustration,
        shops ? EmptyIllustration.shops : EmptyIllustration.favorites,
      );
      expect(
        find.text(shops ? 'No favorite shops' : 'No favorite products'),
        findsOneWidget,
      );
      expect(find.text('No more'), findsNothing);
    });

    testWidgets('$label append the next page and refresh from page one', (
      tester,
    ) async {
      final f = ActivityFixture();
      f.http
        ..enqueue(
          activityPage(
            [for (var i = 1; i <= 10; i++) item('$i')],
            pageSize: 10,
            total: 11,
          ),
        )
        ..enqueue(
          activityPage(
            [item('11')],
            page: 2,
            pageSize: 10,
            total: 11,
            delay: const Duration(seconds: 4),
          ),
        )
        ..enqueue(activityPage([item('refreshed')], pageSize: 10));

      await f.open(tester, FavoritesRoute(tab: tab).location);
      final first = shops ? 'Shop 1' : 'Product 1';
      await pumpUntilActivityVisible(tester, find.text(first));
      await tester.scrollUntilVisible(
        find.text('Loading more…'),
        260,
        scrollable: activityScrollable,
      );
      expect(f.pages(path), [1, 2]);

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('No more'),
        220,
        scrollable: activityScrollable,
      );
      expect(find.text(shops ? 'Shop 11' : 'Product 11'), findsOneWidget);

      await pullActivityToRefresh(tester);
      expect(f.pages(path), [1, 2, 1]);
      expect(find.text(first), findsNothing);
      expect(
        find.text(shops ? 'Shop refreshed' : 'Product refreshed'),
        findsOneWidget,
      );
      expect(find.text('No more'), findsOneWidget);
    });
  }

  testWidgets('tabs preserve data and open products and browsable shops', (
    tester,
  ) async {
    final f = ActivityFixture();
    f.http.enqueue(
      activityPage([
        savedProduct('item-1', channel: 'weidian', title: 'Saved item'),
      ], pageSize: 10),
    );
    await f.open(tester, const FavoritesRoute().location);
    await tester.pumpAndSettle();
    expect(find.text('My favorite'), findsOneWidget);
    expect(f.pages(shopsPath), isEmpty);

    await tester.tap(find.text('Saved item'));
    await tester.pumpAndSettle();
    final product = tester.widget<ProductPage>(find.byType(ProductPage));
    expect((product.channel, product.id), ('weidian', 'item-1'));
    f.router.pop();
    await tester.pumpAndSettle();

    f.http.enqueue(
      activityPage([
        _shop(
          'shop-open',
          name: 'Open shop',
          url: 'https://shop.example/shop?platform=1688&shop_id=shop-open&listing_shop_id=alternate',
        ),
        _shop('shop-taobao', channel: 'taobao', name: 'Taobao shop'),
      ], pageSize: 10),
    );
    await tester.ensureVisible(find.text('Favorite shops'));
    await tester.tap(find.text('Favorite shops'));
    await tester.pumpAndSettle();
    expect(find.byType(PlatformLogo), findsNWidgets(2));
    expect(find.text('Enter Store'), findsNothing);
    await tester.tap(find.text('Taobao shop'));
    await tester.pumpAndSettle();
    expect(find.byType(ShopPage), findsNothing);
    expect(find.text('Taobao shop'), findsOneWidget);

    await tester.tap(find.text('Open shop'));
    await tester.pumpAndSettle();
    final shop = tester.widget<ShopPage>(find.byType(ShopPage));
    expect(
      (shop.platform, shop.shopId, shop.shopName, shop.listingShopId),
      ('1688', 'shop-open', 'Open shop', 'alternate'),
    );
    f.router.pop();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Product favorites'));
    await tester.tap(find.text('Product favorites'));
    await tester.pumpAndSettle();
    expect(find.text('Saved item'), findsOneWidget);
    expect(f.pages(favoritesPath), [1]);
    expect(f.pages(shopsPath), [1]);
  });

  testWidgets('product deletion confirms, handles an error and reloads', (
    tester,
  ) async {
    final f = ActivityFixture();
    f.http
      ..enqueue(
        activityPage([
          savedProduct('item-1', title: 'Saved item'),
        ], pageSize: 10),
      )
      ..enqueue(activityError('Cannot remove the favorite'))
      ..enqueue(_ok())
      ..enqueue(activityPage([], pageSize: 10));
    await f.open(tester, const FavoritesRoute().location);
    await tester.pumpAndSettle();

    final delete = find.descendant(
      of: find.byType(FavoriteProductCard),
      matching: find.byTooltip('Delete'),
    );
    await tester.tap(delete);
    await tester.pumpAndSettle();
    expect(find.text('Confirm deletion'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(f.requests('$favoritesPath/saved-item-1'), isEmpty);

    for (var i = 0; i < 2; i++) {
      await tester.tap(delete);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      if (i == 0) {
        expect(find.text('Saved item'), findsOneWidget);
        expect(f.app.toaster.messages, ['error: $serviceUnavailableKey']);
      }
    }

    expect(f.requests('$favoritesPath/saved-item-1').map((r) => r.method), [
      'DELETE',
      'DELETE',
    ]);
    expect(f.pages(favoritesPath), [1, 1]);
    expect(find.text('No favorite products'), findsOneWidget);
    expect(f.app.toaster.messages.last, 'success: Deleted successfully');
  });

  testWidgets(
    'unsubscribe keeps confirmation open on failure and reloads on success',
    (tester) async {
      final f = ActivityFixture();
      f.http
        ..enqueue(activityPage([_shop('store')], pageSize: 10))
        ..enqueue(
          activityError(
            'Cannot unsubscribe',
            delay: const Duration(seconds: 1),
          ),
        )
        ..enqueue(_ok())
        ..enqueue(activityPage([], pageSize: 10));
      await f.open(tester, const FavoritesRoute(tab: 'shops').location);
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm deletion'), findsOneWidget);
      expect(find.text('store'), findsNWidgets(2));

      await tester.tap(find.text('Confirm'));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(f.requests('$shopsPath/saved-store'), hasLength(1));
      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Confirm deletion'), findsOneWidget);
      expect(f.app.toaster.messages, ['error: $serviceUnavailableKey']);

      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm deletion'), findsNothing);
      expect(find.text('No favorite shops'), findsOneWidget);
      expect(f.requests('$shopsPath/saved-store').map((r) => r.method), [
        'DELETE',
        'DELETE',
      ]);
      expect(f.pages(shopsPath), [1, 1]);
      expect(f.app.toaster.messages.last, 'success: Deleted successfully');
    },
  );
}
