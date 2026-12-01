import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/features/checkout/data/checkout_draft.dart';
import 'package:jiyun_app_client/features/checkout/data/checkout_repository.dart';
import 'package:jiyun_app_client/features/product/data/product_detail.dart';
import 'package:jiyun_app_client/gen/api.dart';

import '../../support/fake_adapter.dart';
import '../cart/cart_test_support.dart';
import 'checkout_test_support.dart';

const _amounts = {
  'goodsCents': 2491,
  'shippingCents': 100,
  'serviceCents': 300,
  'totalCents': 2891,
  'discountCents': 0,
};

const _summary = {
  ..._amounts,
  'currency': 'USD',
  'referencePrice': {..._amounts, 'currency': 'CNY', 'displayOnly': true},
};

const _line = {
  'name': 'Quoted sneakers',
  'sku': 'sku1',
  'goodsCents': 2491,
  'serviceCents': 300,
  'quantity': 2,
};

Map<String, Object?> _order(String id) => {
  'id': id,
  'number': 'PO-1',
  'platform': 'Taobao',
  'orderType': 'standard',
  'status': 'pending',
  'stage': 'pending_payment',
  'canCancel': true,
  'createdAt': 120000,
  'items': [],
  'bills': [],
  'fulfillment': null,
  'logistics': {'domesticParcels': [], 'internationalShipments': []},
  'remark': '',
  'attachments': [],
  'coupon': null,
};

void main() {
  late FakeHttpClientAdapter adapter;
  late CheckoutRepository repository;

  setUp(() {
    adapter = FakeHttpClientAdapter();
    repository = CheckoutRepository(
      Api(
        Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = adapter,
      ),
    );
  });

  void respond(Object? data) =>
      adapter.enqueue(FakeReply.json({'data': data, 'requestId': 'r'}));

  Object? body() {
    final data = adapter.last.data;
    return data is String ? jsonDecode(data) : data;
  }

  test(
    'grouped preview sends both entry types and uses each server group quote',
    () async {
      const standard = {'id': 'standard', 'version': 4, 'type': 'standard'};
      const manual = {'id': 'manual', 'version': 7, 'type': 'manual'};
      respond({
        ..._summary,
        'totalCents': 9000,
        'id': 'quote-1',
        'expiresAt': 10000000,
        'orderCount': 2,
        'groups': [
          {
            'key': 'standard-shop',
            'type': 'standard',
            'platform': 'taobao',
            'shop': {'id': 'shop', 'name': 'Shop', 'url': null},
            'items': [standard],
            'estimated': false,
            'quote': {
              ..._summary,
              'couponCode': null,
              'lines': [_line],
            },
          },
          {
            'key': 'manual-shop',
            'type': 'manual',
            'platform': 'jd',
            'shop': {'id': null, 'name': 'JD seller', 'url': null},
            'items': [manual],
            'estimated': true,
            'quote': {
              ..._summary,
              'couponCode': null,
              'lines': [
                {..._line, 'sku': '0', 'name': 'Speaker 0'},
                {..._line, 'sku': '1', 'name': 'Speaker 1'},
              ],
            },
          },
        ],
      });
      final quote = await repository.previewCart([
        standardEntry('standard', version: 4),
        manualEntry('manual', version: 7, quantities: [2, 3]),
      ]);
      expect(adapter.last.path, '/api/cart/preview');
      expect(body(), {
        'items': [standard, manual],
      });
      expect(quote.totalCents, 9000);
      expect(quote.shops.map((shop) => shop.name), ['Shop', 'JD seller']);
      expect(quote.shops.first.lines.single.item!.sku, 'sku1');
      expect(quote.shops.first.lines.single.cartEntryId, 'standard');
      expect(
        quote.shops.last.lines.every((line) => line.cartEntryId == null),
        isTrue,
      );
      expect(
        quote.shops.last.lines.last.item!.externalUrl,
        'https://item.jd.com/1.html',
      );
    },
  );

  test(
    'grouped checkout sends standard remark items and recovers by checkout id',
    () async {
      final draft = checkoutDraft();
      draft.remarks[draft.quote.shops.single.lines.single] = (
        text: 'Check the stitching',
        photoIds: [photoId(1)],
      );
      final result = {
        'id': draft.id,
        'previewId': draft.quote.id,
        'currency': 'USD',
        'totalCents': 2891,
        'orders': [
          {
            'id': 'order-1',
            'key': 'shop-1',
            'type': 'standard',
            'platform': 'taobao',
          },
          {
            'id': 'order-2',
            'key': 'shop-2',
            'type': 'manual',
            'platform': 'jd',
          },
        ],
      };
      respond(result);
      expect(await repository.submitCart(draft, cartCheckoutRemarks(draft)!), [
        'order-1',
        'order-2',
      ]);
      expect(adapter.last.path, '/api/cart/checkout');
      expect(body(), {
        'id': draft.id,
        'previewId': draft.quote.id,
        'confirm': true,
        'remarks': [
          {
            'id': 'cart-entry-1',
            'type': 'standard',
            'remark': 'Check the stitching',
            'attachmentUploadIds': [photoId(1)],
          },
        ],
      });

      respond(result);
      expect(await repository.recover(draft), ['order-1', 'order-2']);
      expect(adapter.last.path, '/api/cart/checkouts/${draft.id}');
    },
  );

  test(
    'Buy Now uses purchase quote, sends item options, and recovers by order id',
    () async {
      respond({
        ..._summary,
        'id': 'product-quote',
        'expiresAt': 10000000,
        'couponCode': null,
        'lines': [_line],
      });
      final json =
          standardItemJson('entry')['product']! as Map<String, Object?>;
      final product = ProductDetail.fromJson(json, language: 'en');
      final quote = await repository.previewProduct(product, 'sku1', 2);
      expect(adapter.last.path, '/api/purchase-orders/preview');
      expect(body(), {
        'channel': 'taobao',
        'lines': [
          {'id': 'p1', 'spec_id': 'sku1', 'quantity': 2},
        ],
      });
      final draft = checkoutDraft(grouped: false, quote: quote);
      draft.remarks[quote.shops.single.lines.single] = (
        text: 'Check the stitches',
        photoIds: [photoId(1)],
      );
      final items = purchaseOrderRemarkItems(draft)!;

      adapter.enqueue(FakeReply.fail(DioExceptionType.receiveTimeout));
      await expectLater(
        repository.submitProduct(draft, items),
        throwsA(isA<TimeoutFailure>()),
      );
      final first = body();
      expect(adapter.last.path, '/api/purchase-orders');
      expect((first! as Map<String, Object?>)['items'], [
        items.single.toJson(),
      ]);

      adapter.enqueue(
        FakeReply.json({
          'error': {'code': 'NOT_FOUND', 'message': 'Order not found.'},
        }, status: 404),
      );
      expect(await repository.recover(draft), isNull);
      expect(adapter.last.path, '/api/purchase-orders/${draft.id}');

      respond(_order(draft.id));
      expect(await repository.submitProduct(draft, items), draft.id);
      expect(body(), first);
      respond(_order(draft.id));
      expect(await repository.recover(draft), [draft.id]);
      expect(adapter.last.path, '/api/purchase-orders/${draft.id}');
    },
  );

  test('remark photos use the generated multipart temporary upload', () async {
    respond({
      'id': photoId(1),
      'filename': 'remark.jpg',
      'url': '/api/uploads/images/${photoId(1)}',
      'contentType': 'image/jpeg',
      'size': 16,
      'width': 4,
      'height': 4,
      'createdAt': 1000,
      'temporary': true,
      'expiresAt': 2000,
    });
    expect(await repository.uploadPhoto(Uint8List(16)), photoId(1));
    expect(adapter.last.path, '/api/uploads/images');
    final data = body()! as FormData;
    expect(data.files.map((part) => part.key), ['file', 'temporary']);
    expect(data.files.first.value.filename, 'remark.jpg');
    expect(data.files.last.value.filename, isNull);
    final payload = await utf8.decoder.bind(data.clone().finalize()).join();
    expect(payload, contains('name="temporary"'));
    expect(payload, contains('\r\ntrue\r\n'));
  });
}
