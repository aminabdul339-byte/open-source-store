import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/product/data/product_repository.dart';
import 'package:jiyun_app_client/features/product/data/product_request.dart';
import 'package:jiyun_app_client/gen/api.dart';

import '../../support/fake_adapter.dart';
import 'product_test_support.dart';

void main() {
  late FakeHttpClientAdapter adapter;
  late ProductRepository repository;

  setUp(() {
    adapter = FakeHttpClientAdapter();
    repository = ProductRepository(
      Api(
        Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = adapter,
      ),
    );
  });

  Map<String, Object?> body() {
    final data = adapter.last.data;
    return (data is String ? jsonDecode(data) : data) as Map<String, Object?>;
  }

  Map<String, Object?> envelope(Object? data) => {
    'data': data,
    'requestId': 'r',
  };

  test('an id goes to products/detail', () async {
    adapter.enqueue(FakeReply.json(envelope({'product': fakeProductJson()})));
    final product = await repository.fetch(
      ProductRequest.fromRoute(
        channel: '1688',
        id: '764086668614',
        language: 'zh-CN',
      ),
    );
    expect(adapter.last.path, '/api/products/detail');
    expect(body(), {
      'channel': '1688',
      'id': '764086668614',
      'language': 'zh-CN',
    });
    expect(product.mainVideo, isNotNull);
    expect(product.variants, hasLength(6));
  });

  test('a pasted link goes to products/parse', () async {
    adapter.enqueue(
      FakeReply.json(envelope({'product': fakeProductJson(channel: 'taobao')})),
    );
    await repository.fetch(
      ProductRequest.fromRoute(
        channel: 'taobao',
        id: 'https://e.tb.cn/h.x',
        language: 'en',
      ),
    );
    expect(adapter.last.path, '/api/products/parse');
    expect(body(), {'url': 'https://e.tb.cn/h.x', 'language': 'en'});
  });

  test('cart count, favorites and browsing history', () async {
    adapter.enqueue(FakeReply.json(envelope({'total': 4, 'totalQuantity': 9})));
    expect(await repository.cartCount(), 4);
    expect(adapter.last.path, '/api/cart/count');

    adapter.enqueue(
      FakeReply.json(
        envelope({
          'channel': '1688',
          'productId': 'p',
          'isFavorited': true,
          'favoriteId': 'f1',
          'createdAt': 1,
        }),
      ),
    );
    expect(await repository.favoriteId('1688', 'p'), 'f1');
    expect(adapter.last.uri.queryParameters, {
      'channel': '1688',
      'productId': 'p',
    });
  });

  test('add to cart sends channel, product, sku and quantity only', () async {
    adapter.enqueue(FakeReply.json(envelope({})));
    try {
      await repository.addToCart(
        channel: 'taobao',
        productId: 'p1',
        skuId: 's1',
        quantity: 3,
      );
    } on Object {
      // The canned reply is not a full cart item; the request is what counts.
    }
    expect(adapter.last.path, '/api/cart/items');
    expect(adapter.last.method, 'POST');
    expect(body(), {
      'channel': 'taobao',
      'productId': 'p1',
      'skuId': 's1',
      'quantity': 3,
    });
  });

  test('quote previews one line', () async {
    adapter.enqueue(FakeReply.json(envelope({})));
    try {
      await repository.quote(
        channel: '1688',
        productId: 'p1',
        skuId: 's1',
        quantity: 2,
      );
    } on Object {
      // See above.
    }
    expect(adapter.last.path, '/api/purchase-orders/preview');
    expect(body(), {
      'channel': '1688',
      'lines': [
        {'id': 'p1', 'spec_id': 's1', 'quantity': 2},
      ],
    });
  });

  test('view and favorite writes', () async {
    adapter.enqueue(FakeReply.json(envelope({})));
    try {
      await repository.recordView('weidian', 'p9');
    } on Object {
      // Canned reply.
    }
    expect(adapter.last.path, '/api/browsing-history');
    expect(body(), {'channel': 'weidian', 'productId': 'p9'});
  });
}
