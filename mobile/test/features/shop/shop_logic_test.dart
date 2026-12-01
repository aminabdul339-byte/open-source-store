import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/search/data/search_product.dart';
import 'package:jiyun_app_client/features/shop/data/shop_query.dart';

import 'shop_test_support.dart';

void main() {
  group('ShopQuery', () {
    test('only 1688 and Weidian shops with an id can be listed', () {
      expect(shopQuery().browsable, isTrue);
      expect(shopQuery(platform: 'Weidian').browsable, isTrue);
      expect(shopQuery(platform: ' 1688 ').channel, '1688');
      expect(shopQuery(platform: 'taobao').browsable, isFalse);
      expect(shopQuery(platform: 'amazon').browsable, isFalse);
      expect(shopQuery(platform: 'amazon').channel, isNull);
      expect(shopQuery(listingShopId: '').browsable, isFalse);
    });

    test('the keyword is trimmed and part of the identity', () {
      final base = shopQuery();
      expect(base.withKeyword('  shoes ').keyword, 'shoes');
      expect(base.withKeyword('shoes'), base.withKeyword(' shoes '));
      expect(base.withKeyword('shoes'), isNot(base));
      expect(base.withKeyword(''), base);
    });
  });

  group('ShopKey', () {
    test('saved name is trimmed, capped at 200, null when blank', () {
      expect(const ShopKey(platform: '1688', shopId: 's').savedName, isNull);
      expect(
        const ShopKey(platform: '1688', shopId: 's', name: '  ').savedName,
        isNull,
      );
      expect(
        const ShopKey(platform: '1688', shopId: 's', name: ' Shop ').savedName,
        'Shop',
      );
      expect(
        ShopKey(platform: '1688', shopId: 's', name: 'x' * 250).savedName,
        hasLength(200),
      );
    });

    test('the saved link is the website shop path', () {
      final link = const ShopKey(
        platform: '1688',
        shopId: 'a b',
        listingShopId: 'a b',
      ).link('https://store.example.com');
      expect(link.path, '/shop');
      expect(link.queryParameters, {'platform': '1688', 'shop_id': 'a b'});
      final other = const ShopKey(
        platform: 'Weidian',
        shopId: 's1',
        listingShopId: 'l9',
      ).link('https://store.example.com');
      expect(other.origin, 'https://store.example.com');
      expect(other.queryParameters, {
        'platform': 'weidian',
        'shop_id': 's1',
        'listing_shop_id': 'l9',
      });
    });
  });

  group('has-more rule (shared with search)', () {
    ProductSearchPage page(int items, {int number = 1, num? total}) =>
        ProductSearchPage.fromResponse(
          items: [for (var i = 0; i < items; i++) shopProduct(i)],
          page: number,
          pageSize: 20,
          total: total,
        );

    test('with total: until page * size reaches it', () {
      expect(page(20, total: 45).hasMore, isTrue);
      expect(page(5, number: 3, total: 45).hasMore, isFalse);
    });

    test('without total: a full page means more; empty means none', () {
      expect(page(20).hasMore, isTrue);
      expect(page(7).hasMore, isFalse);
      expect(page(0).hasMore, isFalse);
    });

    test('never past page 400', () {
      expect(page(20, number: 400, total: 99999).hasMore, isFalse);
    });
  });
}
