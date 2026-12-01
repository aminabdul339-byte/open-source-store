import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/purchase_orders/data/purchase_order_models.dart';
import 'package:jiyun_app_client/features/purchase_orders/data/purchase_order_status.dart';
import 'package:jiyun_app_client/features/purchase_orders/data/purchase_orders.dart';
import 'package:jiyun_app_client/gen/api.dart';

import '../../support/test_app.dart';
import 'purchase_order_test_support.dart';

PurchaseOrder _order({
  String stage = 'awaiting_payment',
  String status = 'draft',
  String orderType = 'standard',
  String? fulfillment,
  List<OrderBill>? bills,
  List<DomesticParcel> parcels = const [],
  List<OrderShipment> shipments = const [],
}) => PurchaseOrder(
  id: 'o1',
  number: 'PO-1',
  platform: '1688',
  orderType: orderType,
  status: status,
  stage: stage,
  createdAt: orderCreatedAt,
  items: const [],
  bills: bills ?? [_bill('issued')],
  fulfillmentState: fulfillment,
  domesticParcels: parcels,
  shipments: shipments,
);

OrderBill _bill(String status) => OrderBill(
  id: 'b-$status',
  status: status,
  currency: 'USD',
  goodsCents: 100,
  serviceCents: 10,
  shippingCents: 5,
  totalCents: 115,
);

void main() {
  setUpAll(() => loadL10n('en'));

  group('tabs', () {
    test('carry the website status values', () {
      expect(
        [for (final tab in PurchaseOrderTab.values) tab.status],
        ['', 'awaiting_payment', 'stocked', 'awaiting_receipt', 'after'],
      );
      expect(
        [for (final tab in PurchaseOrderTab.values) tab.label],
        [
          'ALL',
          'Pending Payment',
          'Stored',
          'Awaiting receipt',
          'Returns and Refunds',
        ],
      );
    });

    test('a status query opens its tab, else ALL', () {
      expect(PurchaseOrderTab.fromStatus('stocked'), PurchaseOrderTab.stocked);
      expect(PurchaseOrderTab.fromStatus(null), PurchaseOrderTab.all);
      expect(PurchaseOrderTab.fromStatus('buying'), PurchaseOrderTab.all);
    });

    test('the filter offers twelve statuses', () {
      expect(purchaseOrderFilters(), hasLength(12));
      for (final filter in purchaseOrderFilters()) {
        expect(isPurchaseOrderFilter(filter.status), isTrue);
      }
      expect(isPurchaseOrderFilter(''), isFalse);
    });
  });

  group('list status text', () {
    test('a cancelled order or fulfillment reads Cancelled', () {
      expect(listStatusText(_order(status: 'cancelled')), 'Cancelled');
      expect(listStatusText(_order(fulfillment: 'cancelled')), 'Cancelled');
    });

    test('a manual draft without a bill, or a review state, is pending', () {
      expect(
        listStatusText(
          _order(orderType: 'manual', stage: 'draft', bills: const []),
        ),
        'Pending review',
      );
      for (final state in ['review_required', 'cancel_pending', 'unknown']) {
        expect(listStatusText(_order(fulfillment: state)), 'Pending review');
      }
    });

    test('the bill decides Pending Payment and Paid, whatever the stage', () {
      expect(listStatusText(_order()), 'Pending Payment');
      expect(
        listStatusText(_order(stage: 'shipped', bills: [_bill('paid')])),
        'Paid',
      );
    });

    test('otherwise the server status shows as it is', () {
      expect(listStatusText(_order(status: 'draft', bills: const [])), 'draft');
      expect(
        listStatusText(_order(status: 'refunding', bills: [_bill('void')])),
        'refunding',
      );
    });
  });

  group('Pay now rule', () {
    test('awaiting payment with an issued bill only', () {
      expect(_order().payable, isTrue);
      expect(_order(bills: [_bill('paid')]).payable, isFalse);
      expect(_order(stage: 'buying').payable, isFalse);
      expect(_order(bills: [_bill('void')]).payable, isFalse);
      // A void bill is skipped for the first live one.
      expect(_order(bills: [_bill('void'), _bill('issued')]).payable, isTrue);
    });
  });

  group('detail status', () {
    test('maps the stage as the website does', () {
      const expected = {
        'awaiting_payment': 'Pending Payment',
        'pending': 'Paid',
        'buying': 'Purchasing',
        'transit': 'Pending Storage',
        'partial': 'Pending Storage',
        'stocked': 'Stored',
        'packed': 'Packaged',
        'shipped': 'Shipped',
        'cancelled': 'Cancelled',
      };
      for (final MapEntry(key: stage, value: text) in expected.entries) {
        expect(detailStatusText(_order(stage: stage)), text, reason: stage);
      }
    });

    test('an unmapped stage shows the server status; a draft is pending', () {
      expect(
        detailStatusText(_order(stage: 'after', status: 'refunding')),
        'refunding',
      );
      expect(
        detailStatusText(_order(stage: 'exception', status: 'failed')),
        'failed',
      );
      expect(detailStatusText(_order(stage: 'draft')), 'Pending review');
    });
  });

  group('progress', () {
    test('the website\'s step index', () {
      expect(progressIndex(0, null), 0);
      expect(progressIndex(1, null), 1);
      expect(progressIndex(4, null), 1);
      expect(progressIndex(5, null), 2);
      expect(progressIndex(6, 63), 3);
      expect(progressIndex(6, 65), 4);
      expect(progressIndex(6, 66), 4);
      expect(progressIndex(10, null), 0);
      expect(progressIndex(-1, null), 0);
    });

    test('hidden before payment, after cancellation and for after-sales', () {
      for (final stage in [
        'awaiting_payment',
        'cancelled',
        'after',
        'exception',
      ]) {
        expect(orderProgress(_order(stage: stage)), isNull, reason: stage);
      }
    });

    test('buying shows the message and no action', () {
      final progress = orderProgress(_order(stage: 'buying'))!;
      expect(progress.active, 0);
      expect(progress.message, 'The order is being processed');
      expect(progress.action, ProgressAction.none);
      expect(progress.parcelLabel, isNull);
    });

    test('in transit lists the domestic parcels, with no message', () {
      final progress = orderProgress(
        _order(
          stage: 'transit',
          parcels: const [DomesticParcel(trackingNumber: 'SF1')],
        ),
      )!;
      expect(progress.active, 0);
      expect(progress.message, isNull);
      expect(progress.parcelLabel, 'Parcel No.');
      expect(progress.parcelNumbers, ['SF1']);
    });

    test('stored offers go to packing', () {
      final progress = orderProgress(_order(stage: 'stocked'))!;
      expect(progress.active, 1);
      expect(
        progress.message,
        'The goods have been warehoused. Please apply for consolidation in a timely manner',
      );
      expect(progress.action, ProgressAction.goToPacking);
    });

    test('packed is the third step', () {
      final progress = orderProgress(
        _order(
          stage: 'packed',
          parcels: const [DomesticParcel(trackingNumber: 'SF1')],
        ),
      )!;
      expect(progress.active, 2);
      expect(progress.message, 'The warehouse is packing your goods');
      expect(progress.action, ProgressAction.none);
      expect(progress.parcelLabel, 'Parcel No.');
    });

    test('shipped tracks the first shipment, else checks the parcel', () {
      const shipment = OrderShipment(
        shipmentId: 's1',
        publicId: 'SHP-1',
        trackingNumber: 'YT1',
        events: [],
      );
      final tracked = orderProgress(
        _order(stage: 'shipped', shipments: const [shipment]),
      )!;
      expect(tracked.active, 3);
      expect(tracked.action, ProgressAction.tracking);
      expect(tracked.shipment, shipment);
      expect(tracked.parcelLabel, 'Parcel No.');
      expect(tracked.parcelNumbers, ['SHP-1']);
      expect(tracked.message, startsWith('Your package has been dispatched'));

      final bare = orderProgress(
        _order(
          stage: 'shipped',
          parcels: const [DomesticParcel(trackingNumber: 'SF1')],
        ),
      )!;
      expect(bare.action, ProgressAction.checkParcel);
      expect(bare.parcelLabel, 'Package No.');
    });
  });

  test('payment method text', () {
    expect(paymentMethodText('wallet'), 'Balance');
    expect(paymentMethodText('stripe'), 'Stripe');
    expect(paymentMethodText('mixed'), 'Balance + Stripe');
    expect(paymentMethodText(null), '-');
  });

  group('parsing the generated responses', () {
    test('the detail logistics come from the additional properties', () {
      final data = GetPurchaseOrderResponse200.fromJson({
        'data': orderJson(
          stage: 'shipped',
          items: [
            orderItemJson(remark: 'Check stitching', attachments: ['a1', 'a2']),
          ],
          bills: [billJson(status: 'paid', method: 'mixed', paidAt: 1)],
          domesticParcels: [
            parcelJson(trackingNumber: 'SF1', packageId: 'pk1'),
            parcelJson(trackingNumber: '', packageId: 'pk2'),
          ],
          shipments: [
            shipmentJson(
              events: [
                {
                  'at': '2026-11-21T02:40:18Z',
                  'title': 'Departed',
                  'location': 'Guangzhou, CN',
                },
                {
                  'at': '2026-11-20T10:12:05Z',
                  'title': 'Picked up',
                  'location': '',
                },
              ],
            ),
          ],
        ),
        'requestId': 'r',
      }).data;
      final order = PurchaseOrder.fromDetail(data);
      expect(order.items.single.attachmentIds, ['a1', 'a2']);
      expect(order.items.single.hasRemark, isTrue);
      expect(order.bill!.paymentMethod, 'mixed');
      expect(
        [for (final p in order.domesticParcels) p.trackingNumber],
        ['SF1'],
      );
      final shipment = order.shipments.single;
      expect(shipment.publicId, 'SHP-20261124-0042');
      expect(shipment.trackingNumber, 'YT2611240098765');
      // Oldest first, like the website.
      expect(
        [for (final e in shipment.events) e.text],
        ['Picked up', 'Departed · Guangzhou, CN'],
      );
    });

    test('a line with neither remark text nor photos has no remark', () {
      final order = PurchaseOrder.fromDetail(
        GetPurchaseOrderResponse200.fromJson({
          'data': orderJson(items: [orderItemJson(remark: '  ')]),
          'requestId': 'r',
        }).data,
      );
      expect(order.items.single.hasRemark, isFalse);
    });
  });

  test('query equality', () {
    expect(
      const PurchaseOrderQuery(status: 'a', keyword: 'b'),
      const PurchaseOrderQuery(status: 'a', keyword: 'b'),
    );
    expect(
      const PurchaseOrderQuery(status: 'a'),
      isNot(const PurchaseOrderQuery(status: 'b')),
    );
  });

  test('amounts are the server\'s, with its currency', () {
    expect(formatOrderAmount(10636, 'USD'), 'USD 106.36');
  });
}
