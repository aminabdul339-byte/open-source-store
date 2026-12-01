import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/dio_provider.dart';
import 'package:jiyun_app_client/features/me/data/me_summary.dart';
import 'package:jiyun_app_client/features/payment/data/purchase_payment_repository.dart';

import '../../support/fake_adapter.dart';
import '../home/home_test_support.dart';
import '../payment/payment_test_support.dart';

/// 2026-11-24 18:42:10 UTC.
const orderCreatedAt = 1795545730000;

Map<String, Object?> orderItemJson({
  String id = 'item-1',
  String name = 'Men Lightweight Running Shoes',
  String sku = 'sku-1',
  int quantity = 2,
  String? productId = 'p-1',
  String? imageUrl,
  String? sourceUrl,
  String? variant = 'Orange, EU 42',
  String remark = '',
  List<String> attachments = const [],
}) => {
  'currency': 'USD',
  'unitPriceCents': 4560,
  'subtotalCents': 9120,
  'referencePrice': {
    'currency': 'CNY',
    'unitPriceCents': 30000,
    'subtotalCents': 60000,
  },
  'remark': remark,
  'attachments': [
    for (final attachment in attachments)
      {
        'id': attachment,
        'filename': '$attachment.jpg',
        'contentType': 'image/jpeg',
        'size': 3,
        'createdAt': orderCreatedAt,
        'url': '/api/purchase-orders/o/attachments/$attachment',
      },
  ],
  'id': id,
  'name': name,
  'sku': sku,
  'quantity': quantity,
  'productId': productId,
  'imageUrl': imageUrl,
  'sourceUrl': sourceUrl,
  'variantLabel': variant,
};

Map<String, Object?> billJson({
  String id = 'bill-1',
  String status = 'issued',
  int goods = 9120,
  int service = 716,
  int shipping = 800,
  String? method,
  int? paidAt,
}) => {
  'paymentMethod': method,
  'paymentMethods': [?method],
  'paymentHistory': [],
  'paidCents': status == 'paid' ? goods + service + shipping : 0,
  'dueCents': status == 'paid' ? 0 : goods + service + shipping,
  'overpaidCents': 0,
  'estimated': false,
  'version': 1,
  'id': id,
  'status': status,
  'currency': 'USD',
  'goodsCents': goods,
  'serviceCents': service,
  'shippingCents': shipping,
  'discountCents': 0,
  'totalCents': goods + service + shipping,
  'paidAt': paidAt,
};

/// One order as `GET /api/purchase-orders` and `/{id}` return it.
Map<String, Object?> orderJson({
  String id = 'order-1',
  String number = 'PO-20261124-0087',
  String platform = '1688',
  String orderType = 'standard',
  String status = 'draft',
  String stage = 'awaiting_payment',
  List<Map<String, Object?>>? items,
  List<Map<String, Object?>>? bills,
  Map<String, Object?>? fulfillment,
  List<Map<String, Object?>> domesticParcels = const [],
  List<Map<String, Object?>> shipments = const [],
}) => {
  'logistics': {
    'domesticParcels': domesticParcels,
    'internationalShipments': shipments,
  },
  'remark': '',
  'attachments': [],
  'coupon': null,
  'id': id,
  'number': number,
  'platform': platform,
  'orderType': orderType,
  'status': status,
  'stage': stage,
  'canCancel': false,
  'createdAt': orderCreatedAt,
  'items': items ?? [orderItemJson()],
  'bills': bills ?? [billJson()],
  'fulfillment': fulfillment,
};

/// A domestic parcel in the detail shape the server always sends.
Map<String, Object?> parcelJson({
  required String trackingNumber,
  String? packageId,
}) => {
  'statusLabel': null,
  'events': [],
  'trackingStatus': 'not_loaded',
  'packageId': packageId,
  'publicId': null,
  'trackingNumber': trackingNumber,
  'carrier': null,
  'status': null,
  'items': [],
  'warehouseEvents': [],
  'photos': [],
};

Map<String, Object?> shipmentJson({
  String publicId = 'SHP-20261124-0042',
  String? trackingNumber = 'YT2611240098765',
  List<Map<String, Object?>> events = const [],
}) => {
  'shipmentId': 'shipment-1',
  'publicId': publicId,
  'packageIds': ['pk1'],
  'status': 'shipped',
  'trackingNumber': trackingNumber,
  'carrier': null,
  'trackingStatus': 'available',
  'events': events,
};

FakeReply ordersPage(
  List<Map<String, Object?>> orders, {
  int page = 1,
  int pageSize = 10,
  int? total,
}) => FakeReply.json({
  'data': {
    'items': orders,
    'total': total ?? orders.length,
    'page': page,
    'pageSize': pageSize,
    'counts': {
      for (final key in [
        'all',
        'awaiting_payment',
        'pending',
        'buying',
        'transit',
        'partial',
        'stocked',
        'packed',
        'shipped',
        'exception',
        'after',
        'cancelled',
        'awaiting_receipt',
      ])
        key: 0,
    },
  },
  'requestId': 'req_orders',
});

FakeReply orderReply(Map<String, Object?> order) =>
    FakeReply.json({'data': order, 'requestId': 'req_order'});

FakeReply orderFailure(String message, {int status = 503, Duration? delay}) =>
    FakeReply.json(
      {
        'error': {'code': 'UNAVAILABLE', 'message': message},
      },
      status: status,
      delay: delay ?? Duration.zero,
    );

/// The whole app opened on a purchase order route with a fake network.
class OrdersFixture {
  OrdersFixture({
    this.awaitingPayment = 2,
    this.after = 0,
    this.token = 'stored',
    FakePaymentRepository? payments,
  }) : payments = payments ?? FakePaymentRepository();

  final http = FakeHttpClientAdapter();
  final FakePaymentRepository payments;
  final int awaitingPayment;
  final int after;
  final String? token;
  int countReads = 0;
  late HomeFixture app;

  List<RequestOptions> get orderRequests => [
    for (final request in http.requests)
      if (request.path == '/api/purchase-orders') request,
  ];

  /// The `status` query of every list request, in order.
  List<Object?> get statuses => [
    for (final request in orderRequests) request.queryParameters['status'],
  ];

  Future<void> open(WidgetTester tester, String location) async {
    startAtHome(tester);
    tester.platformDispatcher.defaultRouteNameTestValue = location;
    app = HomeFixture(
      token: token,
      extraOverrides: [
        purchasePaymentRepositoryProvider.overrideWithValue(payments),
        meWalletProvider.overrideWith(
          (ref) async => const MeWallet(balanceMinor: 25840, currency: 'USD'),
        ),
        mePurchaseOrderCountsProvider.overrideWith((ref) async {
          countReads++;
          return (awaitingPayment: awaitingPayment, after: after);
        }),
      ],
    );
    final widget = await app.app();
    app.container.read(dioProvider).httpClientAdapter = http;
    await tester.pumpWidget(widget);
    await tester.pump();
    await tester.pump();
  }
}

/// Records what the app copies to the clipboard.
List<String> recordClipboard(WidgetTester tester) {
  final copied = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return copied;
}
