import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/features/payment/data/purchase_payment_repository.dart';
import 'package:jiyun_app_client/gen/api.dart';

import '../../support/fake_adapter.dart';
import 'payment_test_support.dart';

Map<String, Object?> _billJson(String id, String status) => {
  'id': id,
  'status': status,
  'currency': 'USD',
  'version': 4,
  'estimated': false,
  'goodsCents': 10100,
  'serviceCents': 416,
  'shippingCents': 120,
  'discountCents': 0,
  'totalCents': 10636,
  'paidCents': status == 'paid' ? 10636 : 0,
  'dueCents': status == 'issued' ? 10636 : 0,
  'overpaidCents': 0,
  'paidAt': status == 'paid' ? 20000 : null,
  'paymentMethod': status == 'paid' ? 'wallet' : null,
  'paymentMethods': <Object?>[],
  'paymentHistory': <Object?>[],
};

Map<String, Object?> _orderJson({
  required String stage,
  required List<Map<String, Object?>> bills,
}) => {
  'id': testOrderId,
  'number': 'PO-1',
  'platform': 'Taobao',
  'orderType': 'standard',
  'status': 'draft',
  'stage': stage,
  'canCancel': true,
  'createdAt': 12000,
  'items': [],
  'bills': bills,
  'fulfillment': null,
  'logistics': {'domesticParcels': [], 'internationalShipments': []},
  'remark': '',
  'attachments': [],
  'coupon': null,
};

Map<String, Object?> _cardJson(String status) => {
  'orderId': testOrderId,
  'paymentId': 'server-stripe-id',
  'sessionId': 'session-1',
  'url': status == 'pending' ? testCheckoutUrl : null,
  'status': status,
  'amountCents': 10636,
  'currency': 'USD',
};

void main() {
  late FakeHttpClientAdapter adapter;
  late PurchasePaymentRepository repository;

  setUp(() {
    adapter = FakeHttpClientAdapter();
    repository = PurchasePaymentRepository(
      Api(
        Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = adapter,
      ),
    );
  });

  void reply(Object? data) =>
      adapter.enqueue(FakeReply.json({'data': data, 'requestId': 'r'}));

  Object? body() {
    final data = adapter.last.data;
    return data is String ? jsonDecode(data) : data;
  }

  test(
    'cashier reads the order and first non-void bill, plus Stripe options',
    () async {
      reply(
        _orderJson(
          stage: 'awaiting_payment',
          bills: [
            _billJson('void-bill', 'void'),
            _billJson('bill-1', 'issued'),
          ],
        ),
      );
      expect(await repository.order(testOrderId), testOrder);
      expect(adapter.last.path, '/api/purchase-orders/$testOrderId');

      reply({
        'currency': 'USD',
        'stripe': false,
        'publishableKey': null,
        'cardTopup': false,
        'bank': false,
        'bankAccounts': [],
        'bankDetails': null,
        'minTopupFen': 100,
        'maxTopupFen': 1000000,
      });
      expect(await repository.stripeEnabled(), isFalse);
      expect(adapter.last.path, '/api/payments/options');
    },
  );

  test(
    'wallet retry uses the same site payload without an invented request id',
    () async {
      adapter.enqueue(FakeReply.fail(DioExceptionType.receiveTimeout));
      await expectLater(
        repository.payWithWallet(testOrderId, testBill.id),
        throwsA(isA<TimeoutFailure>()),
      );
      final firstRequest = body();
      expect(firstRequest, {'confirm': true});
      expect(adapter.last.path, '/api/purchase-orders/$testOrderId/pay');
      expect(
        adapter.last.headers.keys.map((header) => header.toLowerCase()),
        isNot(contains('idempotency-key')),
      );

      reply(
        _orderJson(
          stage: 'awaiting_payment',
          bills: [_billJson('bill-1', 'issued')],
        ),
      );
      expect((await repository.order(testOrderId)).bill!.status, 'issued');
      reply(
        _orderJson(stage: 'purchased', bills: [_billJson('bill-1', 'paid')]),
      );
      expect(await repository.payWithWallet(testOrderId, testBill.id), isTrue);
      expect(body(), firstRequest);
    },
  );

  test(
    'Stripe uses the bill version and due, with server default redirects',
    () async {
      reply(_cardJson('pending'));
      final started = await repository.startStripe(
        testOrderId,
        testBill,
        'request-uuid',
      );
      expect(adapter.last.path, '/api/purchase-orders/$testOrderId/stripe');
      expect(body(), {
        'id': 'request-uuid',
        'confirm': true,
        'billVersion': 4,
        'amountCents': 10636,
      });
      expect(started.id, 'server-stripe-id');

      reply(_cardJson('pending'));
      expect(await repository.latestStripe(testOrderId), started);
      expect(adapter.last.path, '/api/purchase-orders/$testOrderId/stripe');

      reply(_cardJson('paid'));
      expect(
        (await repository.stripeStatus(testOrderId, started.id)).status,
        'paid',
      );
      expect(
        adapter.last.path,
        '/api/purchase-orders/$testOrderId/stripe/server-stripe-id',
      );

      reply(_cardJson('expired'));
      expect(
        (await repository.cancelStripe(testOrderId, started.id)).status,
        'expired',
      );
      expect(
        adapter.last.path,
        '/api/purchase-orders/$testOrderId/stripe/server-stripe-id/cancel',
      );
      expect(body(), {'confirm': true});
    },
  );

  test('payment URLs require HTTPS without credentials', () {
    expect(safePaymentUrl(testCheckoutUrl), Uri.parse(testCheckoutUrl));
    expect(safePaymentUrl('https://user:pwd@example.test'), isNull);
    expect(safePaymentUrl('http://checkout.stripe.com/'), isNull);
    expect(safePaymentUrl('https:/broken'), isNull);
    expect(safePaymentUrl(null), isNull);
  });

  test(
    'wallet shortfall follows the bill currency and never goes below zero',
    () {
      expect(walletShortfall(testBill, 'USD', 5230), 5406);
      expect(walletShortfall(testBill, 'USD', 20000), 0);
      expect(walletShortfall(testBill, 'CNY', 20000), 10636);
      expect(formatPaymentAmount(0, 'EUR'), 'EUR 0.00');
    },
  );
}
