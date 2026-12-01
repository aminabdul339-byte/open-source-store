import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/features/shop/data/shop_repository.dart';
import 'package:jiyun_app_client/gen/api.dart';

import '../../support/fake_adapter.dart';
import 'shop_test_support.dart';

Map<String, Object?> _item(String id, {int? cents = 8900}) => {
  'id': id,
  'channel': '1688',
  'title': {'original': '跑鞋', 'translated': 'Running shoes', 'language': 'en'},
  'sourceUrl': 'https://detail.1688.com/offer/$id.html',
  'images': ['https://img.example/$id.jpg'],
  'variants': <Object?>[],
  'pricing': 'preview_required',
  'price': {
    'currency': 'CNY',
    'displayOnly': true,
    'unitPriceCents': cents,
    'promotionPriceCents': null,
  },
};

Map<String, Object?> _page(List<Map<String, Object?>> items, {num? total}) => {
  'data': {'items': items, 'page': 1, 'pageSize': 20, 'total': total},
  'requestId': 'req_1',
};

void main() {
  late FakeHttpClientAdapter adapter;
  late ShopRepository repository;

  setUp(() {
    adapter = FakeHttpClientAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'http://test'))
      ..httpClientAdapter = adapter;
    repository = ShopRepository(Api(dio));
  });

  Map<String, Object?> sentBody() {
    final data = adapter.last.data;
    return (data is String ? jsonDecode(data) : data) as Map<String, Object?>;
  }

  group('products', () {
    test('1688 sends seller_open_id; no keyword key when empty', () async {
      adapter.enqueue(FakeReply.json(_page([_item('1')], total: 1)));
      final page = await repository.products(
        shopQuery(listingShopId: 'seller-9'),
        2,
      );
      expect(adapter.last.path, '/api/products/seller/search');
      expect(sentBody(), {
        'channel': '1688',
        'seller_open_id': 'seller-9',
        'page': 2,
        'page_size': 20,
        'language': 'en',
      });
      expect(page.items.single.title, 'Running shoes');
      expect(page.items.single.priceCnyCents, 8900);
      expect(page.hasMore, isFalse);
    });

    test('Weidian sends shop_id and the trimmed keyword', () async {
      adapter.enqueue(FakeReply.json(_page([_item('1')], total: 90)));
      final page = await repository.products(
        shopQuery(
          platform: 'weidian',
          listingShopId: 'w1',
        ).withKeyword(' shoes '),
        1,
      );
      expect(sentBody(), {
        'channel': 'weidian',
        'shop_id': 'w1',
        'keyword': 'shoes',
        'page': 1,
        'page_size': 20,
        'language': 'en',
      });
      expect(page.hasMore, isTrue);
    });

    test('a shop that cannot be listed is empty without a request', () async {
      for (final query in [
        shopQuery(platform: 'taobao'),
        shopQuery(platform: 'amazon'),
        shopQuery(listingShopId: ''),
      ]) {
        final page = await repository.products(query, 1);
        expect(page.items, isEmpty);
        expect(page.hasMore, isFalse);
      }
      expect(adapter.requests, isEmpty);
    });

    test('a failure is an ApiFailure', () async {
      adapter.enqueue(
        FakeReply.json({
          'error': {'code': 'UNAUTHORIZED', 'message': 'Sign in'},
        }, status: 401),
      );
      await expectLater(
        repository.products(shopQuery(), 1),
        throwsA(isA<UnauthorizedFailure>()),
      );
    });
  });

  group('subscription', () {
    test('status reads the id for channel and shop id', () async {
      adapter.enqueue(
        FakeReply.json({
          'data': {
            'channel': '1688',
            'shopId': 's1',
            'isSubscribed': true,
            'subscriptionId': 'sub-7',
            'createdAt': 1,
          },
          'requestId': 'r',
        }),
      );
      expect(await repository.subscriptionId('1688', 's1'), 'sub-7');
      expect(adapter.last.path, '/api/shop-subscriptions/status');
      expect(adapter.last.queryParameters, {'channel': '1688', 'shopId': 's1'});
    });

    test('subscribe posts channel, shop id, name and link', () async {
      adapter.enqueue(
        FakeReply.json({
          'data': {
            'id': 'sub-1',
            'channel': 'weidian',
            'shopId': 'w1',
            'name': 'Daily Kicks',
            'url': 'https://x/shop',
            'imageUrl': null,
            'createdAt': 1,
          },
          'requestId': 'r',
        }),
      );
      final id = await repository.subscribe(
        'weidian',
        'w1',
        name: 'Daily Kicks',
        url: 'https://x/shop',
      );
      expect(id, 'sub-1');
      expect(adapter.last.path, '/api/shop-subscriptions');
      expect(sentBody(), {
        'channel': 'weidian',
        'shopId': 'w1',
        'name': 'Daily Kicks',
        'url': 'https://x/shop',
      });
    });

    test('unsubscribe deletes by id', () async {
      adapter.enqueue(
        FakeReply.json({
          'data': {'ok': true},
          'requestId': 'r',
        }),
      );
      await repository.unsubscribe('sub-1');
      expect(adapter.last.method, 'DELETE');
      expect(adapter.last.path, '/api/shop-subscriptions/sub-1');
    });
  });
}
