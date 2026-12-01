import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/router.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/features/forwarding/data/forwarding_models.dart';
import 'package:jiyun_app_client/features/forwarding/forwarding_page.dart';
import 'package:jiyun_app_client/features/forwarding/widgets/forwarding_controls.dart';
import 'package:jiyun_app_client/features/me/data/me_summary.dart';
import 'package:jiyun_app_client/features/forwarding/widgets/forwarding_skeletons.dart';
import 'package:jiyun_app_client/shared/widgets/empty_state.dart';
import 'package:jiyun_app_client/shared/widgets/error_state.dart';

import '../home/home_test_support.dart';
import 'forwarding_test_support.dart';

const _warehouse = '/member-center/forwarding';

Map<String, Object?> _parcel(int n, {bool eligible = true, int weight = 850}) =>
    parcelJson(
      id: 'pk$n',
      publicId: 'PKG-$n',
      tracking: 'SF$n',
      eligible: eligible,
      weight: weight,
      goods: [
        {'name': 'Product $n', 'quantity': n, 'imageUrl': null},
      ],
    );

Finder _tab(String param) => find.byKey(ValueKey('forwarding-tab-$param'));

Color _tabColor(WidgetTester tester, String param) => tester
    .widget<Text>(find.descendant(of: _tab(param), matching: find.byType(Text)))
    .style!
    .color!;

Future<void> _pullToRefresh(WidgetTester tester) async {
  await tester.drag(find.byType(CustomScrollView), const Offset(0, 350));
  await tester.pumpAndSettle();
}

void main() {
  homeTestSetUp();

  group('tab counts', () {
    Finder inTab(String param, String text) => find.descendant(
      of: find.byKey(ValueKey('forwarding-tab-$param')),
      matching: find.text(text),
    );

    testWidgets('Warehouse shows received parcels, Pending payment unpaid '
        'shipments; zero shows nothing', (tester) async {
      final f = ForwardingFixture(
        navCounts: (warehouseParcels: 3, unpaidShipments: 2),
      );
      f.http.enqueue(pageReply(const [], pageSize: 50));
      await f.open(tester, _warehouse);
      await settleFrames(tester);
      expect(inTab('warehouse', '3'), findsOneWidget);
      expect(inTab('2', '2'), findsOneWidget);
      for (final param in ['1', '3', '4', '5']) {
        expect(
          find.descendant(
            of: find.byKey(ValueKey('forwarding-tab-$param')),
            matching: find.byType(Text),
          ),
          findsOneWidget,
          reason: 'tab $param has only its label',
        );
      }
    });

    testWidgets('no counts when both are zero', (tester) async {
      final f = ForwardingFixture();
      f.http.enqueue(pageReply(const [], pageSize: 50));
      await f.open(tester, _warehouse);
      await settleFrames(tester);
      for (final param in ['warehouse', '2']) {
        expect(
          find.descendant(
            of: find.byKey(ValueKey('forwarding-tab-$param')),
            matching: find.byType(Text),
          ),
          findsOneWidget,
        );
      }
    });
  });

  group('Warehouse tab', () {
    testWidgets('skeleton, then a server error, retry and the empty state', (
      tester,
    ) async {
      final f = ForwardingFixture();
      f.http
        ..enqueue(
          failureReply(
            'Warehouse unavailable',
            delay: const Duration(seconds: 1),
          ),
        )
        ..enqueue(pageReply([]));
      await f.open(tester, _warehouse);
      expect(find.byType(ForwardingPage), findsOneWidget);
      expect(find.text('Forwarding'), findsOneWidget);
      expect(find.byType(WarehouseSkeleton), findsOneWidget);
      // No bar while the first page loads.
      expect(find.text('submit(0)'), findsNothing);

      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text(serviceUnavailableKey), findsOneWidget);
      expect(find.text('submit(0)'), findsNothing);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(f.parcelRequests, hasLength(2));
      expect(find.text('No parcels'), findsOneWidget);
      expect(
        find.textContaining('After the order is placed successfully'),
        findsOneWidget,
      );
      // An empty warehouse has nothing to submit: no selection bar.
      expect(find.text('submit(0)'), findsNothing);
      expect(
        find.textContaining('Total weight:', findRichText: true),
        findsNothing,
      );
    });

    testWidgets('asks received parcels, 50 a page, and draws the cards', (
      tester,
    ) async {
      final f = ForwardingFixture();
      f.http.enqueue(
        pageReply([
          parcelJson(
            id: 'pk1',
            publicId: 'PKG-1',
            tracking: 'SF1423987650123',
            goods: [
              {'name': 'Running shoes', 'quantity': 1, 'imageUrl': null},
              {'name': 'Headphones', 'quantity': 2, 'imageUrl': null},
            ],
            attributes: ['Battery', 'Magnetic'],
            photos: [
              'https://img.example/1.jpg',
              'https://img.example/2.jpg',
              'https://img.example/3.jpg',
            ],
          ),
          parcelJson(
            id: 'pk2',
            publicId: 'PKG-2',
            tracking: '',
            eligible: false,
            weight: null,
            length: null,
            attributes: [],
            freeDays: null,
            goods: [],
            productName: null,
          ),
        ]),
      );
      await f.open(tester, _warehouse);
      await settleFrames(tester);

      final query = f.parcelRequests.single.queryParameters;
      expect(query['page'], 1);
      expect(query['pageSize'], 50);
      expect(query['status'], 'received');

      expect(find.text('SF1423987650123'), findsOneWidget);
      expect(
        find.text(formatListTime(DateTime.parse(parcelCreatedAt))),
        findsNWidgets(2),
      );
      expect(find.text('Running shoes'), findsOneWidget);
      expect(find.text('x1'), findsOneWidget);
      // One item until "Multiple items" expands the rest.
      expect(find.text('Headphones'), findsNothing);
      expect(find.text('Multiple items'), findsOneWidget);
      await tester.tap(find.text('Multiple items'));
      await tester.pump();
      expect(find.text('Headphones'), findsOneWidget);
      expect(find.text('x2'), findsOneWidget);
      expect(find.text('Collapse'), findsOneWidget);

      expect(find.textContaining('0.850', findRichText: true), findsWidgets);
      expect(
        find.textContaining('32.00*20.00*12.00 CM', findRichText: true),
        findsWidgets,
      );
      expect(find.text('Battery'), findsOneWidget);
      expect(find.text('Magnetic'), findsOneWidget);
      expect(find.text('Remaining Storage 24 days'), findsOneWidget);
      expect(find.text('Standard QC'), findsOneWidget);
      expect(find.text('+1'), findsOneWidget);

      // The second parcel has no tracking number (its PKG number shows), no
      // weight or size (dashes), no attributes, no goods (its name falls back
      // to "Parcel") and, being ineligible, no check.
      expect(find.text('PKG-2'), findsOneWidget);
      expect(find.text('Parcel'), findsOneWidget);
      expect(find.byType(RoundCheck), findsNWidgets(2)); // card 1 + ALL
    });

    testWidgets('selection: round checks, ALL, total weight and submit', (
      tester,
    ) async {
      final f = ForwardingFixture();
      f.http.enqueue(
        pageReply([
          _parcel(1),
          _parcel(2, weight: 420),
          _parcel(3, eligible: false, weight: 5000),
        ]),
      );
      await f.open(tester, _warehouse);
      await tester.pumpAndSettle();
      expect(find.text('submit(0)'), findsOneWidget);
      expect(find.textContaining('0.000', findRichText: true), findsOneWidget);

      final checks = find.byType(RoundCheck);
      // Cards 1 and 2 + ALL: the ineligible card has none.
      expect(checks, findsNWidgets(3));
      await tester.tap(checks.at(0));
      await tester.pump();
      expect(find.text('submit(1)'), findsOneWidget);
      expect(find.textContaining('0.850', findRichText: true), findsWidgets);

      // ALL selects every eligible parcel (never the ineligible one) ...
      await tester.tap(find.text('ALL').last);
      await tester.pump();
      expect(find.text('submit(2)'), findsOneWidget);
      expect(find.textContaining('1.270', findRichText: true), findsOneWidget);
      // ... and clears them when all are on.
      await tester.tap(find.text('ALL').last);
      await tester.pump();
      expect(find.text('submit(0)'), findsOneWidget);

      await tester.tap(find.text('ALL').last);
      await tester.pump();
      await tester.tap(find.text('submit(2)'));
      await tester.pump();
      final uri = Uri.parse(f.location);
      expect(uri.path, '/member-center/shipments/new');
      expect(uri.queryParameters['ids'], 'pk1,pk2');
      expect(f.app.toaster.messages, isEmpty);
      await settleFrames(tester);
    });

    testWidgets('submit with nothing selected says to select a parcel', (
      tester,
    ) async {
      final f = ForwardingFixture();
      f.http.enqueue(pageReply([_parcel(1)]));
      await f.open(tester, _warehouse);
      await tester.pumpAndSettle();
      await tester.tap(find.text('submit(0)'));
      await tester.pump();
      expect(f.app.toaster.messages, [
        'info: Please select at least one parcel',
      ]);
      expect(Uri.parse(f.location).path, _warehouse);
    });

    testWidgets('a card opens the parcel details (app-only)', (tester) async {
      final f = ForwardingFixture();
      f.http.enqueue(pageReply([_parcel(1)]));
      await f.open(tester, _warehouse);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Product 1'));
      await tester.pump();
      expect(Uri.parse(f.location).path, '/member-center/warehouse/pk1');
      await settleFrames(tester);
    });

    testWidgets('infinite scroll loads page 2 then says No more', (
      tester,
    ) async {
      final f = ForwardingFixture();
      f.http
        ..enqueue(pageReply([_parcel(1)], total: 51))
        ..enqueue(pageReply([_parcel(2)], page: 2, total: 51));
      await f.open(tester, _warehouse, height: 1000);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('No more'),
        400,
        scrollable: find.byType(Scrollable).last,
      );
      expect(f.parcelRequests.map((r) => r.queryParameters['page']), [1, 2]);
      expect(find.text('SF2'), findsOneWidget);
    });

    testWidgets('pull to refresh reads page 1 again', (tester) async {
      final f = ForwardingFixture();
      f.http
        ..enqueue(pageReply([_parcel(1)]))
        ..enqueue(pageReply([_parcel(1), _parcel(4)]));
      await f.open(tester, _warehouse);
      await tester.pumpAndSettle();
      expect(find.text('SF4'), findsNothing);
      await _pullToRefresh(tester);
      expect(f.parcelRequests, hasLength(2));
      expect(find.text('SF4'), findsOneWidget);
    });

    testWidgets('selecting survives a refresh; a gone parcel drops out', (
      tester,
    ) async {
      final f = ForwardingFixture();
      f.http
        ..enqueue(pageReply([_parcel(1), _parcel(2)]))
        ..enqueue(pageReply([_parcel(2)]));
      await f.open(tester, _warehouse);
      await tester.pumpAndSettle();
      await tester.tap(find.text('ALL').last);
      await tester.pump();
      expect(find.text('submit(2)'), findsOneWidget);
      await _pullToRefresh(tester);
      expect(find.text('submit(1)'), findsOneWidget);
    });
  });

  group('tabs', () {
    testWidgets('lists the website tabs, without the hidden ones', (
      tester,
    ) async {
      final f = ForwardingFixture();
      f.http.enqueue(pageReply([]));
      await f.open(tester, _warehouse);
      await tester.pumpAndSettle();
      for (final label in [
        'Warehouse',
        'Processing',
        'Pending payment',
        'Pending Shipment',
        'On the Way',
        'Received',
      ]) {
        expect(
          find.descendant(
            of: find.byType(SingleChildScrollView).first,
            matching: find.text(label),
          ),
          findsOneWidget,
          reason: label,
        );
      }
      expect(find.text('Under Review'), findsNothing);
      expect(find.text('Review Rejected'), findsNothing);
      expect(_tabColor(tester, 'warehouse'), const Color(0xFFCF0C02));
    });

    testWidgets('every tab asks its own status, 10 a page', (tester) async {
      final f = ForwardingFixture();
      f.http.enqueue(pageReply([]));
      await f.open(tester, _warehouse);
      await tester.pumpAndSettle();
      for (final param in ['1', '2', '3', '4', '5']) {
        f.http.enqueue(pageReply([]));
        await tester.ensureVisible(_tab(param));
        await tester.tap(_tab(param));
        await tester.pumpAndSettle();
        expect(
          _tabColor(tester, param),
          const Color(0xFFCF0C02),
          reason: param,
        );
        expect(find.text('No shipments'), findsOneWidget, reason: param);
        // Only the Warehouse tab has the selection bar.
        expect(find.text('submit(0)'), findsNothing);
      }
      expect(f.shipmentRequests.map((r) => r.queryParameters['status']), [
        'consolidating',
        'to_pay',
        'ready_to_ship',
        'in_transit',
        'completed',
      ]);
      expect(f.shipmentRequests.first.queryParameters['pageSize'], 10);
      expect(f.shipmentRequests.first.queryParameters['page'], 1);
      expect(
        tester.widget<EmptyState>(find.byType(EmptyState)).illustration,
        EmptyIllustration.shipments,
      );
    });

    testWidgets('the tab query opens its tab', (tester) async {
      for (final (param, status) in [
        // The removed ALL tab: old links open Processing.
        ('all', 'consolidating'),
        ('0', 'consolidating'),
        ('3', 'ready_to_ship'),
      ]) {
        final f = ForwardingFixture();
        f.http.enqueue(pageReply([]));
        await f.open(tester, '$_warehouse?tab=$param');
        await tester.pumpAndSettle();
        expect(f.shipmentRequests.single.queryParameters['status'], status);
        expect(f.parcelRequests, isEmpty);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('an unknown tab opens the Warehouse', (tester) async {
      final f = ForwardingFixture();
      f.http.enqueue(pageReply([]));
      await f.open(tester, '$_warehouse?tab=nope');
      await tester.pumpAndSettle();
      expect(f.parcelRequests, hasLength(1));
      expect(const ForwardingRoute(tab: '4').location, '$_warehouse?tab=4');
    });

    testWidgets('a shipments tab shows its skeleton, error and retry', (
      tester,
    ) async {
      final f = ForwardingFixture();
      f.http
        ..enqueue(
          failureReply('Shipments down', delay: const Duration(seconds: 1)),
        )
        ..enqueue(pageReply([shipmentJson()]));
      await f.open(tester, '$_warehouse?tab=1');
      expect(find.byType(ShipmentsSkeleton), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text(serviceUnavailableKey), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('SHP-20261124-0102'), findsOneWidget);
    });

    testWidgets('shipments page two, then No more', (tester) async {
      final f = ForwardingFixture();
      f.http
        ..enqueue(pageReply([shipmentJson(id: 's1')], pageSize: 10, total: 11))
        ..enqueue(
          pageReply(
            [shipmentJson(id: 's2', publicId: 'SHP-2')],
            page: 2,
            pageSize: 10,
            total: 11,
          ),
        );
      await f.open(tester, '$_warehouse?tab=all', height: 1000);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('No more'),
        400,
        scrollable: find.byType(Scrollable).last,
      );
      expect(f.shipmentRequests.map((r) => r.queryParameters['page']), [1, 2]);
      expect(find.text('SHP-2'), findsOneWidget);
    });
  });

  group('shipment cards', () {
    Future<ForwardingFixture> openAll(
      WidgetTester tester,
      List<Map<String, Object?>> shipments,
    ) async {
      final f = ForwardingFixture();
      f.http.enqueue(pageReply(shipments, pageSize: 10));
      await f.open(tester, '$_warehouse?tab=all');
      await settleFrames(tester);
      return f;
    }

    testWidgets('Processing: status, no weight, no Total Freight, no Pay', (
      tester,
    ) async {
      await openAll(tester, [shipmentJson(amountFen: 9999)]);
      expect(find.text('SHP-20261124-0102'), findsOneWidget);
      // The tab label of its stage, not the server's.
      expect(find.text('Processing'), findsNWidgets(2)); // tab + badge
      expect(find.text('Shipping Type:'), findsOneWidget);
      expect(find.text('DHL Express (Air)'), findsOneWidget);
      expect(find.text('Weight: -'), findsOneWidget);
      expect(find.text('Dimension: -'), findsOneWidget);
      expect(find.text('Packing Photos'), findsOneWidget);
      expect(find.text('Total Freight:'), findsNothing);
      expect(find.text('Pay'), findsNothing);
      expect(find.text('In Transit'), findsNothing);
      expect(find.text('Details'), findsNothing);
    });

    testWidgets('Pending payment: freight from the server and Pay', (
      tester,
    ) async {
      await openAll(tester, [
        shipmentJson(
          id: 's2',
          status: 'TO_PAY',
          weight: 3520,
          length: 450,
          width: 350,
          height: 280,
          amountFen: 9245,
          photos: ['https://img.example/p1.jpg'],
        ),
      ]);
      expect(find.text('Weight: 3.520 KG'), findsOneWidget);
      expect(find.text('Dimension: 45.00*35.00*28.00 CM'), findsOneWidget);
      expect(find.text('Total Freight:'), findsOneWidget);
      expect(find.text('USD 92.45'), findsOneWidget);
      expect(find.text('Pay'), findsOneWidget);
      expect(find.text('-'), findsNothing); // the photo is there
    });

    testWidgets('Pay creates the checkout and opens its page', (tester) async {
      final f = await openAll(tester, [
        shipmentJson(id: 's2', status: 'TO_PAY', amountFen: 9245),
      ]);
      f.http.enqueue(
        dataReply({
          'id': 'co9',
          'status': 'open',
          'currency': 'USD',
          'totalFen': 9245,
          'walletBalanceFen': 0,
          'amountNeededFen': 9245,
          'createdAt': parcelCreatedAt,
          'expiresAt': parcelCreatedAt,
          'paidAt': null,
          'items': [],
        }),
      );
      await tester.tap(find.text('Pay'));
      await settleFrames(tester);
      final post = f.http.requests.firstWhere((r) => r.path == '/api/checkout');
      expect(post.method, 'POST');
      expect(jsonDecode(jsonEncode(post.data)), {
        'shipmentIds': ['s2'],
      });
      expect(
        Uri.parse(f.location).path,
        '/member-center/shipments/checkout/co9',
      );
      await settleFrames(tester);
    });

    testWidgets('a failed checkout shows the server message, no page', (
      tester,
    ) async {
      final f = await openAll(tester, [
        shipmentJson(id: 's2', status: 'TO_PAY', amountFen: 9245),
      ]);
      f.http.enqueue(failureReply('Already paid', status: 409));
      await tester.tap(find.text('Pay'));
      await tester.pumpAndSettle();
      expect(f.app.toaster.messages, ['error: Already paid']);
      expect(Uri.parse(f.location).path, _warehouse);
      // Pay is usable again.
      expect(find.text('Pay'), findsOneWidget);
    });

    testWidgets('Pending Shipment shows freight but no Pay and no banner', (
      tester,
    ) async {
      await openAll(tester, [
        shipmentJson(
          id: 's3',
          status: 'READY_TO_SHIP',
          weight: 960,
          amountFen: 3120,
        ),
      ]);
      expect(find.text('USD 31.20'), findsOneWidget);
      expect(find.text('Pay'), findsNothing);
      expect(find.text('In Transit'), findsNothing);
    });

    testWidgets('an unknown status shows the server label', (tester) async {
      await openAll(tester, [shipmentJson(status: 'CANCELLED')]);
      expect(find.text('Server CANCELLED'), findsOneWidget);
    });

    testWidgets('In Transit opens the tracking sheet, newest event first', (
      tester,
    ) async {
      final f = await openAll(tester, [
        shipmentJson(
          id: 's4',
          status: 'IN_TRANSIT',
          trackingNumber: '1Z999AA1',
          weight: 1370,
          amountFen: 4860,
        ),
      ]);
      expect(find.text('In Transit'), findsOneWidget);
      expect(find.text('On the Way'), findsNWidgets(2)); // tab + badge
      f.http.enqueue(
        dataReply({
          'available': true,
          'trackingNumber': '1Z999AA1',
          'carrier': 'DHL',
          'events': [
            {
              'at': '2026-11-23T10:05:31Z',
              'title': 'Handed over',
              'location': 'Shenzhen, CN',
            },
            {'at': '2026-11-24T09:12:40Z', 'title': 'Departed', 'location': ''},
          ],
        }),
      );
      await tester.tap(find.text('In Transit'));
      await settleFrames(tester);
      expect(f.http.last.path, '/api/shipments/s4/tracking');
      expect(find.text('Tracking'), findsWidgets);
      expect(find.text('International tracking no.:'), findsOneWidget);
      expect(find.text('1Z999AA1'), findsOneWidget);
      final departed = tester.getTopLeft(find.text('Departed')).dy;
      final handed = tester
          .getTopLeft(find.text('Handed over · Shenzhen, CN'))
          .dy;
      expect(departed, lessThan(handed));

      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();
      expect(find.text('International tracking no.:'), findsNothing);
    });

    testWidgets('the tracking sheet: empty and failed answers', (tester) async {
      final f = await openAll(tester, [
        shipmentJson(id: 's4', status: 'IN_TRANSIT', trackingNumber: 'T1'),
      ]);
      f.http
        ..enqueue(failureReply('No carrier data'))
        ..enqueue(
          dataReply({
            'available': false,
            'trackingNumber': null,
            'carrier': null,
            'events': [],
          }),
        );
      await tester.tap(find.text('In Transit'));
      await settleFrames(tester);
      expect(find.text(serviceUnavailableKey), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Try again'),
        ),
      );
      await tester.pumpAndSettle();
      // The list row's number stands in until the answer has one.
      expect(find.text('T1'), findsOneWidget);
      expect(
        find.text('No logistics information available at the moment'),
        findsOneWidget,
      );
    });

    testWidgets(
      'tapping the card opens the shipment and coming back reads it again',
      (tester) async {
        final f = await openAll(tester, [
          shipmentJson(id: 's2', status: 'TO_PAY', amountFen: 100),
        ]);
        // The Me tab is not open: watch the counts so a refresh shows.
        f.app.container.listen(meNavCountsProvider, (_, _) {});
        await settleFrames(tester);
        final reads = f.navReads;
        await tester.tap(find.text('Shipping Type:'));
        await settleFrames(tester);
        expect(Uri.parse(f.location).path, '/member-center/shipments/s2');
        f.http.enqueue(
          pageReply([
            shipmentJson(id: 's2', status: 'READY_TO_SHIP', amountFen: 100),
          ], pageSize: 10),
        );
        f.app.container.read(routerProvider).pop();
        await settleFrames(tester);
        expect(f.shipmentRequests, hasLength(2));
        expect(f.navReads, greaterThan(reads));
        expect(find.text('Pending Shipment'), findsNWidgets(2));
        expect(find.text('Pay'), findsNothing);
      },
    );

    testWidgets('copying the number toasts', (tester) async {
      final f = await openAll(tester, [shipmentJson()]);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async => null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tester.tap(find.bySemanticsLabel('Copy order number'));
      await tester.pump();
      expect(f.app.toaster.messages, ['success: Copied to clipboard']);
    });
  });
}
