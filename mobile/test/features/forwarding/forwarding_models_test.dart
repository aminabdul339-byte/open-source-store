import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/forwarding/data/forwarding_models.dart';
import 'package:jiyun_app_client/gen/api.dart';

import '../home/home_test_support.dart';
import 'forwarding_test_support.dart';

Shipment$Response _shipment({
  String status = 'TO_PAY',
  int amountFen = 9245,
  String? currency = 'USD',
}) => Shipment$Response.fromJson(
  shipmentJson(status: status, amountFen: amountFen, currency: currency),
);

void main() {
  homeTestSetUp();

  group('ForwardingTab.fromParam', () {
    test('the route tab values', () {
      expect(ForwardingTab.fromParam(null), ForwardingTab.warehouse);
      expect(ForwardingTab.fromParam('warehouse'), ForwardingTab.warehouse);
      // The ALL tab is gone; old links land on Processing.
      expect(ForwardingTab.fromParam('all'), ForwardingTab.processing);
      expect(ForwardingTab.fromParam('0'), ForwardingTab.processing);
      expect(ForwardingTab.fromParam('1'), ForwardingTab.processing);
      expect(ForwardingTab.fromParam('2'), ForwardingTab.pendingPayment);
      expect(ForwardingTab.fromParam('3'), ForwardingTab.pendingShipment);
      expect(ForwardingTab.fromParam('4'), ForwardingTab.onTheWay);
      expect(ForwardingTab.fromParam('5'), ForwardingTab.received);
    });

    test('the hidden review statuses and junk open the Warehouse', () {
      for (final param in ['11', '12', '6', '-1', 'x', '']) {
        expect(ForwardingTab.fromParam(param), ForwardingTab.warehouse);
      }
    });

    test('shipments tabs map to the API status, Warehouse to none', () {
      expect(
        [for (final tab in ForwardingTab.values) tab.status],
        [
          null,
          'consolidating',
          'to_pay',
          'ready_to_ship',
          'in_transit',
          'completed',
        ],
      );
    });
  });

  group('shipment rules', () {
    test('stage by status, any case', () {
      expect(shipmentStage(_shipment(status: 'CONSOLIDATING')), 1);
      expect(shipmentStage(_shipment(status: 'to_pay')), 2);
      expect(shipmentStage(_shipment(status: 'Ready_To_Ship')), 3);
      expect(shipmentStage(_shipment(status: 'IN_TRANSIT')), 4);
      expect(shipmentStage(_shipment(status: 'COMPLETED')), 5);
      expect(shipmentStage(_shipment(status: 'CANCELLED')), -1);
    });

    test('Total Freight: the server amount, never while Processing', () {
      expect(shipmentFreight(_shipment()), 'USD 92.45');
      expect(shipmentFreight(_shipment(status: 'CONSOLIDATING')), '—');
      expect(shipmentFreight(_shipment(currency: null)), '—');
      expect(shipmentFreight(_shipment(amountFen: 5)), 'USD 0.05');
    });
  });

  group('display formats', () {
    test('weight and sizes keep the website digits', () {
      expect(formatKg(850), '0.850');
      expect(formatKg(null), isNull);
      expect(formatDimensionCm(320, 200, 120), '32.00*20.00*12.00 CM');
      expect(formatDimensionCm(325, 200, null), isNull);
      expect(formatDimensionsLong(320, 200, 125), '32 × 20 × 12.5 cm');
      expect(formatDimensionsLong(null, 1, 1), '—');
      expect(formatWeightLong(1370), '1.370 kg');
      expect(formatWeightLong(null), '—');
    });

    test('photo URLs: only the ones the server gave, spaces escaped', () {
      final photos = [
        for (final url in ['https://x/a b.jpg', null, ''])
          Photo.fromJson({
            'id': 'p',
            'type': 'QC',
            'label': 'l',
            'url': ?url,
            'createdAt': parcelCreatedAt,
          }),
      ];
      expect(photoUrls(photos), ['https://x/a%20b.jpg']);
    });

    test('a carrier event that is not a date stays as it came', () {
      expect(formatEventTime('soon'), 'soon');
    });
  });
}
