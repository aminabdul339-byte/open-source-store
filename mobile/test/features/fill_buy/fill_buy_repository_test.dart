import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/env.dart';
import 'package:jiyun_app_client/features/checkout/data/checkout_draft.dart';
import 'package:jiyun_app_client/features/checkout/data/checkout_repository.dart';
import 'package:jiyun_app_client/features/fill_buy/data/fill_buy_repository.dart';
import 'package:jiyun_app_client/features/fill_buy/data/manual_order.dart';
import 'package:jiyun_app_client/gen/api.dart';

import '../../support/fake_adapter.dart';

const _form = ManualOrderForm(
  id: '11111111-1111-4111-8111-111111111111',
  sourcePlatform: 'pinduoduo',
  sellerName: 'Seller',
  domesticShippingCents: 800,
  remark: 'note',
  items: [
    ManualOrderItem(
      productUrl: 'https://mobile.yangkeduo.com/goods.html?id=1',
      name: 'Earbuds',
      specification: 'color: white',
      unitPriceCents: 19900,
      quantity: 2,
      imageUrl: 'https://shop.example/api/uploads/images/a.jpg',
    ),
  ],
);

void main() {
  late FakeHttpClientAdapter adapter;
  late Api api;

  setUp(() {
    adapter = FakeHttpClientAdapter();
    api = Api(
      Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = adapter,
    );
  });

  Object? body() {
    final data = adapter.last.data;
    return data is String ? jsonDecode(data) : data;
  }

  Map<String, Object?> expected({required bool order}) => {
    'id': _form.id,
    'sourcePlatform': 'pinduoduo',
    'sellerName': 'Seller',
    'domesticShippingCents': 800,
    'remark': 'note',
    'items': [
      {
        'productUrl': 'https://mobile.yangkeduo.com/goods.html?id=1',
        'name': 'Earbuds',
        'specification': 'color: white',
        'unitPriceCents': 19900,
        'quantity': 2,
        'imageUrl': 'https://shop.example/api/uploads/images/a.jpg',
        'remark': '',
      },
    ],
  };

  test('addToCart posts the form to the manual cart endpoint', () async {
    adapter.enqueue(
      FakeReply.json({
        'data': {
          'type': 'manual',
          'id': 'entry',
          'form': expected(order: false),
          'version': 1,
          'state': 'draft',
          'createdAt': 1,
          'updatedAt': 1,
        },
        'requestId': 'r',
      }),
    );
    await FillBuyRepository(api).addToCart(_form);
    expect(adapter.last.method, 'POST');
    expect(adapter.last.path, '/api/cart/manual-items');
    expect(body(), expected(order: false));
  });

  test('the manual order endpoint receives the draft form', () async {
    adapter.enqueue(
      FakeReply.json({
        'data': {'id': _form.id},
        'requestId': 'r',
      }),
    );
    final id = await CheckoutRepository(api)
        .submitManual(CheckoutDraft.manual(_form));
    expect(id, _form.id);
    expect(adapter.last.path, '/api/purchase-orders/manual');
    expect(body(), expected(order: true));
  });

  test('the product image is a permanent upload', () async {
    adapter.enqueue(
      FakeReply.json({
        'data': {
          'id': 'a.jpg',
          'filename': 'product.jpg',
          'url': '/api/uploads/images/a.jpg',
          'contentType': 'image/jpeg',
          'size': 16,
          'width': 4,
          'height': 4,
          'createdAt': 1000,
          'temporary': false,
          'expiresAt': null,
        },
        'requestId': 'r',
      }),
    );
    expect(await FillBuyRepository(api).uploadImage(Uint8List(16)), 'a.jpg');
    expect(adapter.last.path, '/api/uploads/images');
    final data = body()! as FormData;
    expect(data.files.map((part) => part.key), ['file']);
  });

  test('uploaded image links use the site origin', () {
    const environment = AppEnvironment(
      name: 'test',
      apiBaseUrl: 'https://shop.example',
      siteOrigin: 'https://shop.example',
    );
    expect(
      uploadedImageUrl(environment, 'a b.jpg'),
      'https://shop.example/api/uploads/images/a%20b.jpg',
    );
    expect(
      uploadedImageId('https://shop.example/api/uploads/images/a%20b.jpg'),
      'a b.jpg',
    );
    expect(uploadedImageId('https://img.test/x.jpg'), isNull);
  });
}
