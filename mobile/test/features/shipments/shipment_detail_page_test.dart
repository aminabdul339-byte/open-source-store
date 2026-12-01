import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/features/shipments/data/shipment_models.dart';
import 'package:jiyun_app_client/features/shipments/shipment_checkout_page.dart';
import 'package:jiyun_app_client/features/shipments/shipment_detail_page.dart';
import 'package:jiyun_app_client/shared/widgets/error_state.dart';
import 'package:jiyun_app_client/shared/widgets/skeleton_box.dart';

import '../home/home_test_support.dart';
import 'shipments_test_support.dart';

Future<ShipmentsFixture> _open(
  WidgetTester tester,
  FakeShipmentsRepository repository,
) async {
  final f = ShipmentsFixture(
    repository,
    location: '/member-center/shipments/shipment-1',
  );
  await f.open(tester);
  return f;
}

const _events = [
  TrackingEvent(
    at: '2026-11-24T09:12:40Z',
    title: 'Departed origin facility',
    location: 'Shenzhen, CN',
  ),
  TrackingEvent(
    at: '2026-11-23T18:40:02Z',
    title: 'Export customs cleared',
    location: 'Shenzhen, CN',
  ),
];

Future<ShipmentDetailView> _onTheWay() async =>
    testShipment(status: 'IN_TRANSIT', tracking: '1Z999AA10123456784');

void main() {
  homeTestSetUp();

  testWidgets('loading skeleton, then the order details', (tester) async {
    final pending = Completer<ShipmentDetailView>();
    final repository = FakeShipmentsRepository()
      ..shipmentLoader = () => pending.future;
    await _open(tester, repository);
    expect(find.byType(ShipmentDetailPage), findsOneWidget);
    expect(find.text('Shipping order details'), findsOneWidget);
    expect(find.byType(SkeletonBox), findsWidgets);
    expect(find.text('Parcel NO.:'), findsNothing);

    pending.complete(testShipment());
    await settle(tester);
    expect(find.text('International tracking no.:'), findsOneWidget);
    expect(find.text('Emily Carter'), findsOneWidget);
    expect(find.text('+1 5550142288'), findsOneWidget);
    expect(find.text('1250 Maple Avenue'), findsOneWidget);
    expect(find.text('SF1423987650123'), findsOneWidget);
    expect(find.text('YT8812340056712'), findsOneWidget);
    expect(find.textContaining('0.850 KG', findRichText: true), findsOneWidget);
    expect(
      find.textContaining('32.00*20.00*12.00 CM', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('General Cargo'), findsOneWidget);
    // A parcel without attributes shows a dash.
    expect(find.text('—'), findsWidgets);
    expect(find.text("Men's casual sneakers"), findsOneWidget);
    expect(find.text('EU 42 · White'), findsOneWidget);
    expect(find.text('Zip pouch organizer'), findsNothing);
    expect(find.text('Multiple items'), findsOneWidget);
    expect(find.text('SHP-20261122-0087'), findsOneWidget);
    expect(find.text('Sea-Air Saver'), findsOneWidget);
    expect(find.text('3.52KG'), findsOneWidget);
    expect(find.text('45.00*35.00*28.00 CM'), findsOneWidget);
    // No tracking number: nothing is asked for.
    expect(repository.trackingReads, 0);
  });

  testWidgets('the Payment card and Pay appear only for a shipment to pay', (
    tester,
  ) async {
    final repository = FakeShipmentsRepository();
    await _open(tester, repository);
    expect(find.text('Payment time:'), findsOneWidget);
    expect(find.text('Payment Method:'), findsOneWidget);
    expect(find.text('Total Freight:'), findsOneWidget);
    expect(find.text('USD 92.45'), findsOneWidget);
    expect(find.text('Pay'), findsOneWidget);
    await tester.tap(find.text('Total Freight:'));
    await tester.pump();
    expect(find.text('Freight:'), findsOneWidget);
    expect(find.text('Value-added services:'), findsOneWidget);
  });

  testWidgets('a shipment on its way shows tracking and no payment', (
    tester,
  ) async {
    final repository = FakeShipmentsRepository()
      ..shipmentLoader = _onTheWay
      ..trackingLoader = () async => _events;
    await _open(tester, repository);
    expect(repository.trackingReads, 1);
    expect(find.text('1Z999AA10123456784'), findsOneWidget);
    expect(
      find.text('Departed origin facility · Shenzhen, CN'),
      findsOneWidget,
    );
    expect(find.text('Export customs cleared · Shenzhen, CN'), findsNothing);
    expect(find.text('Payment time:'), findsNothing);
    expect(find.text('Pay'), findsNothing);

    await tester.tap(find.text('View more logistics details'));
    await tester.pump();
    expect(find.text('Export customs cleared · Shenzhen, CN'), findsOneWidget);
    expect(find.text('Fold up'), findsOneWidget);
    await tester.tap(find.text('Fold up'));
    await tester.pump();
    expect(find.text('Export customs cleared · Shenzhen, CN'), findsNothing);
  });

  testWidgets('a failed tracking read leaves the timeline out', (tester) async {
    final repository = FakeShipmentsRepository()
      ..shipmentLoader = _onTheWay
      ..trackingLoader = () async => throw const NetworkFailure();
    await _open(tester, repository);
    expect(find.text('1Z999AA10123456784'), findsOneWidget);
    expect(find.text('View more logistics details'), findsNothing);
    expect(find.byType(ErrorState), findsNothing);
  });

  testWidgets('boxes replace the single dimension line', (tester) async {
    final repository = FakeShipmentsRepository()
      ..shipmentLoader = () async => testShipment(
        status: 'IN_TRANSIT',
        boxes: const [
          ShipmentBox(
            id: 'box-1',
            code: 'BOX-0063-A',
            weightGrams: 850,
            lengthMm: 300,
            widthMm: 220,
            heightMm: 100,
          ),
        ],
      );
    await _open(tester, repository);
    expect(find.text('Dimensional:'), findsNothing);
    expect(find.text('BOX-0063-A:'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Expand box list'));
    await tester.pump();
    expect(find.text('BOX-0063-A:'), findsOneWidget);
    expect(find.textContaining('0.85KG', findRichText: true), findsOneWidget);
    expect(
      find.textContaining('30.00*22.00*10.00 CM', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('Pay creates the checkout once and opens Pay shipping', (
    tester,
  ) async {
    final pending = Completer<ShipmentCheckout>();
    final repository = FakeShipmentsRepository()
      ..checkoutCreator = () => pending.future;
    await _open(tester, repository);
    final pay = tester.getCenter(find.text('Pay'));
    await tester.tapAt(pay);
    await tester.pump();
    await tester.tapAt(pay);
    await settle(tester);
    expect(repository.checkoutCreations, ['shipment-1']);

    pending.complete(testCheckout(id: 'checkout-9'));
    await settle(tester);
    expect(find.byType(ShipmentCheckoutPage), findsOneWidget);
    expect(repository.checkoutReads, ['checkout-9']);

    // Back from the cashier: the shipment is read again.
    final reads = repository.shipmentReads;
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(ShipmentDetailPage), findsOneWidget);
    expect(repository.shipmentReads, greaterThan(reads));
  });

  testWidgets('a refused checkout is a toast', (tester) async {
    final repository = FakeShipmentsRepository()
      ..checkoutCreator = () async => throw const ServerFailure(
        statusCode: 409,
        code: 'CHECKOUT_CHANGED',
        serverMessage: 'Shipment is not waiting for payment',
      );
    final f = await _open(tester, repository);
    await tester.tap(find.text('Pay'));
    await settle(tester);
    expect(f.fixture.toaster.messages, [
      'error: Shipment is not waiting for payment',
    ]);
    expect(find.byType(ShipmentCheckoutPage), findsNothing);
    expect(find.text('Pay'), findsOneWidget);
  });

  testWidgets('a read failure shows Try again; a missing shipment says so', (
    tester,
  ) async {
    final repository = FakeShipmentsRepository()
      ..shipmentLoader = () async => throw const ServerFailure(
        statusCode: 503,
        code: 'UNAVAILABLE',
        serverMessage: 'Request failed',
      );
    await _open(tester, repository);
    expect(find.byType(ErrorState), findsOneWidget);
    expect(find.text(serviceUnavailableKey), findsOneWidget);
    repository.shipmentLoader = null;
    await tester.tap(find.text('Try again'));
    await settle(tester);
    expect(find.text('Parcel NO.:'), findsOneWidget);
  });

  testWidgets('a shipment that does not exist shows No data', (tester) async {
    final repository = FakeShipmentsRepository()
      ..shipmentLoader = () async => throw const ServerFailure(
        statusCode: 404,
        code: 'NOT_FOUND',
        serverMessage: 'Shipment not found.',
      );
    await _open(tester, repository);
    expect(find.text('No data'), findsOneWidget);
    expect(find.byType(ErrorState), findsNothing);
  });
}
