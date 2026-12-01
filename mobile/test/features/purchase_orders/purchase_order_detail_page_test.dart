import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:jiyun_app_client/features/forwarding/forwarding_page.dart';
import 'package:jiyun_app_client/features/product/product_page.dart';
import 'package:jiyun_app_client/features/purchase_orders/purchase_order_detail_page.dart';
import 'package:jiyun_app_client/features/purchase_orders/purchase_orders_page.dart';
import 'package:jiyun_app_client/features/purchase_orders/widgets/order_actions.dart';
import 'package:jiyun_app_client/features/purchase_orders/widgets/order_sheets.dart';
import 'package:jiyun_app_client/shared/widgets/skeleton_box.dart';

import '../../support/fake_adapter.dart';
import '../forwarding/forwarding_test_support.dart' show pageReply;
import '../home/home_test_support.dart';
import 'purchase_order_test_support.dart';

const _detail = '/member-center/purchase-orders/order-1';
const _png =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==';

Map<String, Object?> _paid({
  String stage = 'buying',
  String method = 'wallet',
  List<Map<String, Object?>>? items,
  List<Map<String, Object?>> parcels = const [],
  List<Map<String, Object?>> shipments = const [],
}) => orderJson(
  stage: stage,
  items: items,
  bills: [
    billJson(status: 'paid', method: method, paidAt: orderCreatedAt + 180000),
  ],
  domesticParcels: parcels,
  shipments: shipments,
);

Future<OrdersFixture> _open(
  WidgetTester tester,
  Map<String, Object?> order,
) async {
  final f = OrdersFixture();
  f.http.enqueue(orderReply(order));
  await f.open(tester, _detail);
  await tester.pumpAndSettle();
  return f;
}

Finder get _progress => find.text('Purchasing');

void main() {
  homeTestSetUp();

  testWidgets('skeleton, then a failure with Try again, then the order', (
    tester,
  ) async {
    final f = OrdersFixture();
    f.http
      ..enqueue(orderFailure('Detail down', delay: const Duration(seconds: 1)))
      ..enqueue(orderReply(orderJson()));
    await f.open(tester, _detail);
    expect(find.byType(PurchaseOrderDetailPage), findsOneWidget);
    expect(find.text('Order details'), findsOneWidget);
    expect(find.byType(SkeletonBox), findsWidgets);

    await tester.pumpAndSettle();
    expect(find.text('The order does not exist or failed to load'), findsOne);
    expect(find.text('PO-20261124-0087'), findsNothing);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('PO-20261124-0087'), findsNWidgets(2));
    expect([
      for (final r in f.http.requests) r.path,
    ], everyElement('/api/purchase-orders/order-1'));
  });

  testWidgets('awaiting payment: items, status pill, summary quirks', (
    tester,
  ) async {
    final f = await _open(
      tester,
      orderJson(
        items: [
          orderItemJson(name: 'Shoes', variant: 'Orange, EU 42', quantity: 2),
          orderItemJson(id: 'item-2', name: 'Bag', variant: null, quantity: 1),
        ],
      ),
    );
    expect(f.http.requests.single.path, '/api/purchase-orders/order-1');
    expect(find.text('Shoes'), findsOneWidget);
    expect(find.text('Orange, EU 42'), findsOneWidget);
    expect(find.text('x2'), findsOneWidget);
    expect(find.text('Bag'), findsOneWidget);
    // The line price is never set on the website.
    expect(find.text('-'), findsNWidgets(2 + 2)); // 2 prices, pay time, method
    expect(find.text('Pending Payment'), findsNWidgets(2));
    // No progress before payment.
    expect(_progress, findsNothing);
    expect(find.text('Remark'), findsNothing);
    expect(find.text(formatOrderTime(orderCreatedAt)), findsOneWidget);
    expect(find.text('Payment time'), findsOneWidget);
    expect(find.text('USD 106.36'), findsOneWidget);
    // No payment action on the detail.
    expect(find.text('Pay now'), findsNothing);
  });

  testWidgets('Order Total expands; the value-added fee stays a dash', (
    tester,
  ) async {
    await _open(tester, _paid());
    expect(find.text('Total price'), findsNothing);
    await tester.ensureVisible(find.text('Order Total'));
    await tester.tap(find.text('Order Total'));
    await tester.pumpAndSettle();
    expect(find.text('Total price'), findsOneWidget);
    expect(find.text('USD 91.20'), findsOneWidget);
    expect(find.text('Freight'), findsOneWidget);
    expect(find.text('USD 8.00'), findsOneWidget);
    expect(find.text('Shopping Service Fee'), findsOneWidget);
    expect(find.text('USD 7.16'), findsOneWidget);
    expect(find.text('Value-added Service Fee'), findsOneWidget);
    expect(find.text('-'), findsNWidgets(2));
    await tester.tap(find.text('Order Total'));
    await tester.pumpAndSettle();
    expect(find.text('Total price'), findsNothing);
  });

  testWidgets('buying: first step, message and the payment time and method', (
    tester,
  ) async {
    await _open(tester, _paid());
    expect(find.text('Purchasing'), findsNWidgets(2)); // step + status pill
    expect(find.text('Warehouse'), findsOneWidget);
    expect(find.text('Dispatch'), findsOneWidget);
    expect(find.text('Transport'), findsOneWidget);
    expect(find.text('The order is being processed'), findsOneWidget);
    expect(find.text('go to packing'), findsNothing);
    expect(find.text('Tracking'), findsNothing);
    expect(find.text('Balance'), findsOneWidget);
    expect(find.text(formatOrderTime(orderCreatedAt + 180000)), findsOneWidget);
  });

  testWidgets('in transit: domestic parcels, no message', (tester) async {
    await _open(
      tester,
      _paid(
        stage: 'transit',
        method: 'stripe',
        parcels: [
          parcelJson(trackingNumber: 'SF1429083766102', packageId: 'p'),
        ],
      ),
    );
    expect(find.text('Pending Storage'), findsOneWidget);
    expect(find.text('Parcel No.'), findsOneWidget);
    expect(find.text('SF1429083766102'), findsOneWidget);
    expect(find.text('Stripe'), findsOneWidget);
    expect(find.text('The order is being processed'), findsNothing);
  });

  testWidgets('stored: go to packing opens Forwarding on the Warehouse tab', (
    tester,
  ) async {
    final f = await _open(tester, _paid(stage: 'stocked', method: 'mixed'));
    expect(find.text('Stored'), findsOneWidget);
    expect(find.text('Balance + Stripe'), findsOneWidget);
    expect(
      find.text(
        'The goods have been warehoused. Please apply for consolidation in a timely manner',
      ),
      findsOneWidget,
    );
    f.http.enqueue(pageReply([]));
    await tester.ensureVisible(find.text('go to packing'));
    await tester.tap(find.text('go to packing'));
    await tester.pumpAndSettle();
    expect(find.byType(ForwardingPage), findsOneWidget);
    expect(f.http.last.path, '/api/packages');
    expect(f.http.last.queryParameters['status'], 'received');
    expect(f.app.toaster.messages, isEmpty);
  });

  testWidgets('packed: the warehouse is packing; no action', (tester) async {
    await _open(tester, _paid(stage: 'packed'));
    expect(find.text('Packaged'), findsOneWidget);
    expect(find.text('The warehouse is packing your goods'), findsOneWidget);
    expect(find.text('go to packing'), findsNothing);
    expect(find.text('Tracking'), findsNothing);
    expect(find.text('Check Parcel'), findsNothing);
  });

  group('shipped', () {
    final events = [
      {
        'at': '2026-11-21T02:40:18Z',
        'title': 'Departed origin facility',
        'location': 'Guangzhou, CN',
      },
      {
        'at': '2026-11-25T09:30:41Z',
        'title': 'Customs clearance completed',
        'location': 'Los Angeles, US',
      },
      {
        'at': '2026-11-20T10:12:05Z',
        'title': 'Shipment picked up',
        'location': '',
      },
    ];

    testWidgets('Tracking opens the carrier events, newest first', (
      tester,
    ) async {
      final copied = recordClipboard(tester);
      final f = await _open(
        tester,
        _paid(
          stage: 'shipped',
          shipments: [shipmentJson(events: events)],
        ),
      );
      expect(find.text('Shipped'), findsOneWidget);
      expect(find.text('Parcel No.'), findsOneWidget);
      expect(find.text('SHP-20261124-0042'), findsOneWidget);
      expect(
        find.textContaining('Your package has been dispatched from the'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Tracking'));
      await tester.tap(find.text('Tracking'));
      await tester.pumpAndSettle();

      expect(find.text('International tracking no:'), findsNothing);
      expect(find.text('International tracking no.:'), findsOneWidget);
      expect(find.text('YT2611240098765'), findsOneWidget);
      final texts = [
        'Customs clearance completed · Los Angeles, US',
        'Departed origin facility · Guangzhou, CN',
        'Shipment picked up',
      ];
      final tops = [
        for (final text in texts) tester.getTopLeft(find.text(text)).dy,
      ];
      expect(tops, [...tops]..sort());
      final time = DateFormat('MM/dd/yyyy, HH:mm:ss', 'en');
      expect(
        find.text(
          time.format(DateTime.parse('2026-11-25T09:30:41Z').toLocal()),
        ),
        findsOneWidget,
      );
      // Newest event highlighted.
      expect(
        tester.widget<Text>(find.text(texts.first)).style!.color,
        const Color(0xFFCF0C02),
      );

      await tester.tap(find.bySemanticsLabel('Copy tracking number'));
      await tester.pump();
      expect(copied, ['YT2611240098765']);
      expect(f.app.toaster.messages, [
        'success: Successfully copied to clipboard',
      ]);

      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(OrderTrackingSheet), findsNothing);
      // The events arrive with the order: no second request.
      expect(f.http.requests, hasLength(1));
    });

    testWidgets('a shipment without events says there is no information', (
      tester,
    ) async {
      await _open(
        tester,
        _paid(
          stage: 'shipped',
          shipments: [shipmentJson(trackingNumber: null)],
        ),
      );
      await tester.ensureVisible(find.text('Tracking'));
      await tester.tap(find.text('Tracking'));
      await tester.pumpAndSettle();
      // Falls back to the display number; nothing to show.
      expect(find.text('SHP-20261124-0042'), findsNWidgets(2));
      expect(
        find.text('No logistics information available at the moment'),
        findsOneWidget,
      );
    });

    testWidgets('without a shipment, Check Parcel opens the parcel list', (
      tester,
    ) async {
      final f = await _open(
        tester,
        _paid(
          stage: 'shipped',
          parcels: [parcelJson(trackingNumber: 'SF1', packageId: 'p')],
        ),
      );
      expect(find.text('Package No.'), findsOneWidget);
      expect(find.text('Tracking'), findsNothing);
      f.http.enqueue(pageReply([]));
      await tester.ensureVisible(find.text('Check Parcel'));
      await tester.tap(find.text('Check Parcel'));
      await tester.pumpAndSettle();
      // The website's shipments page; the app has no ALL tab: Processing.
      expect(find.byType(ForwardingPage), findsOneWidget);
      expect(f.http.last.path, '/api/shipments');
      expect(f.http.last.queryParameters['status'], 'consolidating');
      expect(f.app.toaster.messages, isEmpty);
    });
  });

  testWidgets('after-sales and cancelled orders have no progress or amounts', (
    tester,
  ) async {
    await _open(
      tester,
      orderJson(stage: 'cancelled', status: 'cancelled', bills: []),
    );
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('Warehouse'), findsNothing);
    // Order Total, payment time and method are dashes.
    expect(find.text('-'), findsNWidgets(4));
  });

  testWidgets('an unmapped stage shows the server status', (tester) async {
    await _open(
      tester,
      _paid(stage: 'after')
          .map((k, v) => MapEntry(k, k == 'status' ? 'refunding' : v)),
    );
    expect(find.text('refunding'), findsOneWidget);
    expect(find.text('Warehouse'), findsNothing);
  });

  group('remark', () {
    testWidgets('the chip opens the text and the photos of the order', (
      tester,
    ) async {
      final f = OrdersFixture();
      f.http
        ..enqueue(
          orderReply(
            _paid(
              items: [
                orderItemJson(
                  remark: 'Check the stitching',
                  attachments: ['a1', 'a2'],
                ),
                orderItemJson(id: 'item-2', name: 'Bag'),
              ],
            ),
          ),
        )
        ..enqueue(
          FakeReply.text(utf8.decode(base64Decode(_png), allowMalformed: true)),
        )
        ..enqueue(
          FakeReply.text(utf8.decode(base64Decode(_png), allowMalformed: true)),
        );
      await f.open(tester, _detail);
      await tester.pumpAndSettle();
      // Only the item with a remark has the chip.
      expect(find.text('Remark'), findsOneWidget);

      await tester.tap(find.text('Remark'));
      await tester.pumpAndSettle();
      expect(find.byType(OrderRemarkSheet), findsOneWidget);
      expect(find.text('Product Remark'), findsOneWidget);
      expect(find.text('Check the stitching'), findsOneWidget);
      expect(find.byType(OrderAttachmentImage), findsNWidgets(2));
      expect([for (final r in f.http.requests.skip(1)) r.path]..sort(), [
        '/api/purchase-orders/order-1/attachments/a1',
        '/api/purchase-orders/order-1/attachments/a2',
      ]);
      // Photos are read with the session, never from a public URL.
      expect(f.http.requests.skip(1).first.headers['Accept'], 'image/*');

      await tester.tap(find.bySemanticsLabel('Close').last);
      await tester.pumpAndSettle();
      expect(find.byType(OrderRemarkSheet), findsNothing);
    });

    testWidgets('photos alone also give the chip', (tester) async {
      await _open(
        tester,
        _paid(
          items: [
            orderItemJson(attachments: ['a1']),
          ],
        ),
      );
      expect(find.text('Remark'), findsOneWidget);
    });
  });

  testWidgets('both copy buttons copy the PO number', (tester) async {
    final copied = recordClipboard(tester);
    final f = await _open(tester, _paid());
    final buttons = find.bySemanticsLabel('Copy order number');
    await tester.tap(buttons);
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(buttons.last);
    await tester.pump();
    expect(copied, ['PO-20261124-0087', 'PO-20261124-0087']);
    expect(f.app.toaster.messages, hasLength(2));
  });

  testWidgets('an item with a marketplace link opens its product', (
    tester,
  ) async {
    await _open(
      tester,
      _paid(
        items: [
          orderItemJson(
            sourceUrl: 'https://detail.1688.com/offer/764086668614.html',
          ),
        ],
      ),
    );
    await tester.tap(find.text('Men Lightweight Running Shoes'));
    await tester.pumpAndSettle();
    expect(find.byType(ProductPage), findsOneWidget);
  });

  testWidgets('Back with no history returns to the list', (tester) async {
    final f = OrdersFixture();
    f.http
      ..enqueue(orderReply(orderJson()))
      ..enqueue(ordersPage([]));
    await f.open(tester, _detail);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(PurchaseOrdersPage), findsOneWidget);
    expect(f.orderRequests, hasLength(1));
  });
}
