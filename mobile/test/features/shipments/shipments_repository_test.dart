import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/features/shipments/data/shipments_repository.dart';
import 'package:jiyun_app_client/gen/api.dart';

import '../../support/fake_adapter.dart';

Map<String, Object?> _checkoutJson({String status = 'READY'}) => {
  'id': 'checkout-1',
  'status': status,
  'currency': 'USD',
  'totalFen': 4860,
  'walletBalanceFen': 3000,
  'amountNeededFen': 1860,
  'createdAt': '2026-11-22T15:40:31.000Z',
  'expiresAt': '2026-11-22T16:40:31.000Z',
  'paidAt': null,
  'items': [
    {'id': 'shipment-1', 'label': 'SHP-20261122-0087', 'amountFen': 4860},
  ],
};

Map<String, Object?> _detailJson() => {
  'id': 'shipment-1',
  'publicId': 'SHP-20261122-0087',
  'status': 'TO_PAY',
  'displayStatus': {'key': 'to_pay', 'label': 'To pay', 'tone': 'warning'},
  'createdAt': '2026-11-22T15:40:31.000Z',
  'trackingNumber': null,
  'canCancel': true,
  'packingInstruction': null,
  'packingNote': null,
  'packageCount': 1,
  'packages': [
    {
      'id': 'pkg-1',
      'publicId': 'PKG-1',
      'domesticTrackingNumber': null,
      'courier': null,
      'weightGrams': 850,
      'lengthMm': 320,
      'widthMm': 200,
      'heightMm': 120,
      'volumetricWeightGrams': null,
      'cargoAttributes': ['General Cargo'],
      'packageStatus': 'received',
      'receivedAt': null,
      'goodsItems': [
        {'name': 'Legacy goods', 'quantity': 3, 'imageUrl': null},
      ],
      'photos': [
        {
          'id': 'ph1',
          'type': 'QC',
          'label': 'QC',
          'url': 'https://img.example/qc.jpg',
          'createdAt': '2026-11-22T10:00:00.000Z',
        },
      ],
      'itemSource': 'purchase',
      'items': [
        {
          'itemId': 'i1',
          'orderId': null,
          'orderNumber': null,
          'sku': null,
          'variantLabel': 'EU 42',
          'imageUrl': null,
          'currency': null,
          'name': 'Sneakers',
          'quantity': 1,
          'receivedQuantity': null,
          'unitPriceCents': null,
        },
      ],
    },
  ],
  'destination': {
    'name': 'Emily Carter',
    'phone': '+15550142288',
    'countryCode': 'US',
    'state': 'TX',
    'city': 'Austin',
    'postalCode': '78701',
    'addressLine1': '1250 Maple Avenue',
    'countryName': 'United States',
    'addressLine2': 'Apt 4B',
  },
  'shippingMethod': {
    'routeCode': 'SEA',
    'routeName': 'Sea-Air Saver',
    'currency': 'USD',
    'description': '',
    'estimatedDaysMin': 18,
    'estimatedDaysMax': 30,
    'estimatedMinFen': 2280,
    'estimatedMaxFen': 2510,
  },
  'finalWeightGrams': 3520,
  'amountFen': 9245,
  'photos': <Object?>[],
  'cartons': <Object?>[],
};

void main() {
  late FakeHttpClientAdapter adapter;
  late ShipmentsRepository repository;

  setUp(() {
    adapter = FakeHttpClientAdapter();
    repository = ShipmentsRepository(
      Api(
        Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = adapter,
      ),
    );
  });

  void reply(Object? data) =>
      adapter.enqueue(FakeReply.json({'data': data, 'requestId': 'r'}));

  Map<String, Object?> body() {
    final data = adapter.last.data;
    return (data is String ? jsonDecode(data) : data)! as Map<String, Object?>;
  }

  test('a quote sends the parcels and address and keeps the routes', () async {
    reply({
      'quoteId': 'quote-1',
      'expiresAt': '2026-11-22T16:40:31.000Z',
      'routes': [
        {
          'routeCode': 'DHL',
          'routeName': 'DHL Express (Air)',
          'currency': 'USD',
          'estimatedMinFen': 4860,
          'estimatedMaxFen': 5240,
          'daysMin': 5,
          'daysMax': 8,
        },
      ],
      'failure': null,
    });
    final quote = await repository.quote(['pkg-1', 'pkg-2'], 'address-1');
    expect(adapter.last.path, '/api/shipping/quotes');
    expect(body(), {
      'packageIds': ['pkg-1', 'pkg-2'],
      'addressId': 'address-1',
    });
    expect(quote.quoteId, 'quote-1');
    expect(quote.routes.single.code, 'DHL');
    expect(quote.routes.single.minFen, 4860);
    expect(quote.routes.single.maxFen, 5240);
    expect(quote.failureMessage, isNull);
  });

  test('a quote failure keeps the server message', () async {
    reply({
      'routes': <Object?>[],
      'failure': {
        'message': 'No route',
        'detail': 'x',
        'packages': <Object?>[],
      },
    });
    final quote = await repository.quote(['pkg-1'], 'address-1');
    expect(quote.quoteId, isNull);
    expect(quote.failureMessage, 'No route');
  });

  test(
    'creating a shipment sends the quote, route and the idempotency key',
    () async {
      reply({
        ..._detailJson(),
        'packages': [
          {
            'id': 'pkg-1',
            'publicId': 'PKG-1',
            'domesticTrackingNumber': 'SF1',
            'courier': null,
            'weightGrams': 850,
            'lengthMm': 320,
            'widthMm': 200,
            'heightMm': 120,
            'cargoAttributes': <Object?>[],
          },
        ],
      });
      final id = await repository.createShipment(
        addressId: 'address-1',
        packageIds: ['pkg-1', 'pkg-2'],
        quoteId: 'quote-1',
        routeCode: 'DHL',
        key: 'key-123',
      );
      expect(id, 'shipment-1');
      expect(adapter.last.path, '/api/shipments');
      expect(adapter.last.headers['Idempotency-Key'], 'key-123');
      expect(body(), {
        'packageIds': ['pkg-1', 'pkg-2'],
        'addressId': 'address-1',
        'quoteId': 'quote-1',
        'routeCode': 'DHL',
        'packingInstruction': 'Keep original seller packaging',
      });
    },
  );

  test(
    'the checkout is read, created and paid with the server amounts',
    () async {
      reply(_checkoutJson());
      final created = await repository.createCheckout('shipment-1');
      expect(adapter.last.path, '/api/checkout');
      expect(body(), {
        'shipmentIds': ['shipment-1'],
      });
      expect(created.totalFen, 4860);
      expect(created.amountNeededFen, 1860);
      expect(created.items.single.id, 'shipment-1');
      expect(created.isPayable, isTrue);

      reply(_checkoutJson(status: 'PAID'));
      final paid = await repository.payCheckout('checkout-1', 'key-9');
      expect(adapter.last.path, '/api/checkout/checkout-1/pay');
      expect(adapter.last.headers['Idempotency-Key'], 'key-9');
      expect(paid.isPaid, isTrue);
      expect(paid.isPayable, isFalse);
    },
  );

  test('Stripe is started without return links and returns the URL', () async {
    reply({'url': 'https://checkout.stripe.com/c/pay/x'});
    final url = await repository.startStripe('checkout-1');
    expect(adapter.last.path, '/api/checkout/checkout-1/stripe');
    expect(adapter.last.data, isNull);
    expect(url, 'https://checkout.stripe.com/c/pay/x');
  });

  test('a shipment shows its lines first, then the legacy goods', () async {
    reply(_detailJson());
    final detail = await repository.shipment('shipment-1');
    expect(detail.number, 'SHP-20261122-0087');
    expect(detail.payable, isTrue);
    expect(detail.currency, 'USD');
    expect(detail.methodName, 'Sea-Air Saver');
    expect(detail.destination!.phone, '15550142288');
    expect(detail.destination!.lines.first, '1250 Maple Avenue');
    // No domestic tracking number: the PKG- number.
    expect(detail.parcels.single.number, 'PKG-1');
    expect(detail.parcels.single.weightGrams, 850);
    expect(detail.parcels.single.lengthMm, 320);
    expect(detail.parcels.single.attributes, ['General Cargo']);
    expect(detail.parcels.single.goods.single.name, 'Sneakers');
    expect(detail.parcels.single.goods.single.spec, 'EU 42');
    expect(detail.parcels.single.photoUrls, ['https://img.example/qc.jpg']);
  });

  test(
    'a parcel that does not exist is null, other failures propagate',
    () async {
      adapter.enqueue(
        FakeReply.json({
          'error': {'code': 'NOT_FOUND', 'message': 'Package not found'},
          'requestId': 'r',
        }, status: 404),
      );
      expect(await repository.parcel('missing'), isNull);

      adapter.enqueue(
        FakeReply.json({
          'error': {'code': 'UNAVAILABLE', 'message': 'Try later'},
          'requestId': 'r',
        }, status: 503),
      );
      expect(repository.parcel('pkg-1'), throwsA(isA<ServerFailure>()));
    },
  );
}
