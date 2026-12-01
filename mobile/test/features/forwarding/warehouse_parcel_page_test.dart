import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/core/theme/app_colors.dart';
import 'package:jiyun_app_client/core/ui/external_actions.dart';
import 'package:jiyun_app_client/features/forwarding/data/forwarding_models.dart';
import 'package:jiyun_app_client/features/forwarding/forwarding_page.dart';
import 'package:jiyun_app_client/features/forwarding/warehouse_parcel_page.dart';
import 'package:jiyun_app_client/shared/widgets/error_state.dart';
import 'package:jiyun_app_client/shared/widgets/skeleton_box.dart';
import 'package:jiyun_app_client/shared/widgets/tracking_timeline_event.dart';

import '../../support/fake_adapter.dart';
import '../home/home_test_support.dart';
import 'forwarding_test_support.dart';

const _detail = '/member-center/warehouse/pk1';

Map<String, Object?> _exception() => {
  'id': 'ex1',
  'type': 'DAMAGED',
  'description': 'Package damaged on arrival',
  'message': 'The outer carton was crushed in transit.',
  'actions': [
    {'code': 'ACCEPT', 'label': 'Accept as is'},
    {'code': 'SUPPORT', 'label': 'Contact support'},
  ],
};

void main() {
  homeTestSetUp();

  testWidgets('loading skeleton, then the stored parcel', (tester) async {
    final f = ForwardingFixture();
    f.http.enqueue(
      dataReply(
        delay: const Duration(seconds: 1),
        parcelJson(
          notes: 'Handle with care',
          photos: ['https://img.example/1.jpg'],
          vas: [
            {
              'id': 'v1',
              'name': 'Photo inspection',
              'code': 'PHOTO',
              'status': 'Completed',
              'paymentState': 'PAID',
              'estimatedFen': 100,
              'finalFen': 100,
              'note': '3 photos added',
            },
          ],
          timeline: [
            {
              'at': parcelCreatedAt,
              'title': 'Received at warehouse',
              'detail': 'Weighed and measured',
            },
            {'at': parcelCreatedAt, 'title': 'Shelf A-12', 'detail': ''},
          ],
        ),
      ),
    );
    await f.open(tester, _detail);
    expect(find.byType(WarehouseParcelPage), findsOneWidget);
    expect(find.text('Parcel details'), findsOneWidget);
    expect(find.byType(SkeletonBox), findsWidgets);

    await settleFrames(tester, 12);
    expect(f.http.requests.first.path, '/api/packages/pk1');
    expect(find.text('Sneakers'), findsOneWidget);
    expect(find.text('PKG-20261120-0318'), findsOneWidget);
    expect(find.text('Stored'), findsOneWidget);
    for (final entry in {
      'Tracking Number': 'SF1423987650123',
      'Courier': 'SF Express',
      'Platform': 'Taobao',
      'Weight (kg)': '0.850 kg',
      'Dimensions (cm)': '32 × 20 × 12 cm',
      'Attributes': 'General Cargo',
      'Parcel Value': 'USD 24.90',
      'Notes': 'Handle with care',
    }.entries) {
      expect(find.text(entry.key), findsOneWidget, reason: entry.key);
      expect(find.text(entry.value), findsOneWidget, reason: entry.value);
    }
    expect(
      find.text(formatDetailTime(DateTime.parse(parcelCreatedAt))),
      findsNWidgets(3), // the date line and the two events
    );
    expect(find.text('Storage Service'), findsOneWidget);
    expect(find.text('24 days of free storage remaining'), findsOneWidget);
    expect(
      find.textContaining('Storage fee', findRichText: true),
      findsNothing,
    );
    expect(find.text('Parcel Photo'), findsOneWidget);
    expect(find.text('No photos'), findsNothing);
    expect(find.text('Exceptions'), findsNothing);
    expect(find.text('Parcel Value-Added Services'), findsOneWidget);
    expect(
      find.text('Photo inspection · Completed', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('3 photos added'), findsOneWidget);
    expect(find.text('Tracking'), findsOneWidget);
    expect(find.text('Received at warehouse'), findsOneWidget);
    expect(find.text('Weighed and measured'), findsOneWidget);
    expect(find.text('Combine packages'), findsNothing);
    expect(find.text('Delete'), findsNothing);
  });

  for (final count in [1, 3]) {
    testWidgets('tracking lays out $count events with bounded connectors', (
      tester,
    ) async {
      final f = ForwardingFixture();
      const latestAt = '2026-11-25T13:00:00Z';
      f.http.enqueue(
        dataReply(
          parcelJson(
            timeline: [
              {
                'at': latestAt,
                'title': 'Received at warehouse',
                'detail': 'Weighed and measured',
              },
              if (count > 1) ...[
                {
                  'at': '2026-11-24T13:00:00Z',
                  'title': 'Arrived in the city',
                  'detail': '',
                },
                {
                  'at': '2026-11-23T13:00:00Z',
                  'title': 'Dispatched',
                  'detail': '',
                },
              ],
            ],
          ),
        ),
      );
      await f.open(tester, _detail);
      await tester.pumpAndSettle();

      final events = find.byType(TrackingTimelineEvent);
      final nodes = find.descendant(
        of: events,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).shape == BoxShape.circle,
        ),
      );
      final connectors = find.byWidgetPredicate(
        (widget) => widget is ColoredBox && widget.color == AppColors.divider,
      );
      expect(events, findsNWidgets(count));
      expect(nodes, findsNWidgets(count));
      expect(connectors, findsNWidgets(count - 1));
      for (var i = 0; i < count; i++) {
        final node = nodes.at(i);
        final decoration =
            tester.widget<DecoratedBox>(node).decoration as BoxDecoration;
        expect(tester.getSize(node), const Size.square(12));
        expect(
          decoration.color,
          i == 0 ? AppColors.primary : AppColors.background,
        );
        if (i < count - 1) {
          final connector = tester.getRect(connectors.at(i));
          expect(connector.width, 2);
          expect(connector.center.dx, tester.getCenter(node).dx);
          expect(connector.top, tester.getCenter(node).dy);
          expect(connector.bottom, tester.getCenter(nodes.at(i + 1)).dy);
        }
      }

      final title = find.text('Received at warehouse');
      final detail = find.text('Weighed and measured');
      final time = find.text(formatDetailTime(DateTime.parse(latestAt)));
      expect(
        tester.getTopLeft(detail).dy,
        greaterThan(tester.getBottomLeft(title).dy),
      );
      expect(
        tester.getTopLeft(time).dy,
        greaterThan(tester.getBottomLeft(detail).dy),
      );
      expect(tester.widget<Text>(time).textDirection, TextDirection.ltr);
      expect(
        tester.getCenter(nodes.first).dy,
        inInclusiveRange(
          tester.getTopLeft(title).dy,
          tester.getBottomLeft(title).dy,
        ),
      );
      if (count > 1) {
        final second = find.text('Arrived in the city');
        expect(
          tester.getTopLeft(second).dy,
          greaterThan(tester.getBottomLeft(time).dy),
        );
        expect(
          tester.getTopLeft(find.text('Dispatched')).dy,
          greaterThan(tester.getTopLeft(second).dy),
        );
      }
    });
  }

  testWidgets('a parcel that cannot be combined says why', (tester) async {
    final f = ForwardingFixture();
    f.http.enqueue(
      dataReply(
        parcelJson(
          eligible: false,
          ineligibleReason: 'Resolve the exception first.',
          freeDays: 3,
          storageWarning: true,
          storageFeeFen: 250,
        ),
      ),
    );
    await f.open(tester, _detail);
    await tester.pumpAndSettle();
    expect(find.text('Combine packages'), findsNothing);
    expect(find.text('Resolve the exception first.'), findsOneWidget);
    expect(find.text('3 days of free storage remaining'), findsOneWidget);
    // The storage fee is in the settlement currency of the exchange rates.
    expect(
      find.text('Storage fee USD 2.50', findRichText: true),
      findsOneWidget,
    );
    expect(
      tester
          .widget<Text>(find.text('3 days of free storage remaining'))
          .style!
          .color,
      const Color(0xFFB91C1C),
    );
  });

  testWidgets('no storage date yet: Pending Storage; no photos', (
    tester,
  ) async {
    final f = ForwardingFixture();
    f.http.enqueue(
      dataReply(
        parcelJson(
          packageStatus: 'PENDING',
          eligible: false,
          freeDays: null,
          weight: null,
          length: null,
          productName: null,
          status: {'key': 'pending', 'label': 'Pending', 'tone': 'info'},
        ),
      ),
    );
    await f.open(tester, _detail);
    await tester.pumpAndSettle();
    expect(find.text('Pending Storage'), findsOneWidget);
    expect(find.text('No photos'), findsOneWidget);
    // Without a name the number is the title; weight and size are dashes.
    expect(find.text('PKG-20261120-0318'), findsNWidgets(2));
    expect(find.text('—'), findsNWidgets(2));
    expect(find.text('Delete'), findsOneWidget);
    expect(find.text('Combine packages'), findsNothing);
  });

  group('exception', () {
    testWidgets('an action asks first; confirming posts it and reloads', (
      tester,
    ) async {
      final f = ForwardingFixture();
      f.http
        ..enqueue(
          dataReply(
            parcelJson(
              eligible: false,
              exception: _exception(),
              status: {
                'key': 'exception',
                'label': 'Exception',
                'tone': 'danger',
              },
            ),
          ),
        )
        ..enqueue(dataReply(parcelJson()))
        ..enqueue(dataReply(parcelJson()));
      await f.open(tester, _detail);
      await tester.pumpAndSettle();
      expect(find.text('Exceptions'), findsOneWidget);
      expect(find.text('Package damaged on arrival'), findsOneWidget);
      expect(
        find.text('The outer carton was crushed in transit.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Accept as is'));
      await tester.pumpAndSettle();
      // The dialog: the action, the parcel number, Cancel and Confirm.
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Confirm'), findsOneWidget);
      expect(f.http.requests, hasLength(1));

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(f.http.requests, hasLength(1));

      await tester.tap(find.text('Accept as is'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      final post = f.http.requests[1];
      expect(post.method, 'POST');
      expect(post.path, '/api/packages/pk1/exceptions');
      expect(jsonDecode(jsonEncode(post.data)), {'action': 'ACCEPT'});
      expect(f.app.toaster.messages, ['success: Submitted successfully']);
      // The parcel is read again and the exception is gone.
      expect(f.http.requests.last.path, '/api/packages/pk1');
      expect(find.text('Exceptions'), findsNothing);
    });

    testWidgets('contact support shows the address to write to', (
      tester,
    ) async {
      final opened = <Uri>[];
      final f = ForwardingFixture(
        overrides: [
          externalUrlOpenerProvider.overrideWithValue((uri) async {
            opened.add(uri);
            return true;
          }),
        ],
      );
      f.http
        ..enqueue(
          dataReply(parcelJson(eligible: false, exception: _exception())),
        )
        ..enqueue(
          dataReply({
            'supportEmail': 'support@example.com',
            'context': 'Package PKG-1 damaged',
          }),
        );
      await f.open(tester, _detail);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Contact support'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(jsonDecode(jsonEncode(f.http.requests[1].data)), {
        'action': 'SUPPORT',
      });
      // Not a success toast: no parcel was updated, nothing was reloaded.
      expect(f.app.toaster.messages, isEmpty);
      expect(f.http.requests, hasLength(2));

      await tester.tap(find.text('support@example.com'));
      await tester.pump();
      expect(opened.single.scheme, 'mailto');
      expect(opened.single.path, 'support@example.com');
      expect(opened.single.queryParameters['body'], 'Package PKG-1 damaged');
    });

    testWidgets('a failed action keeps the dialog open with the message', (
      tester,
    ) async {
      final f = ForwardingFixture();
      f.http
        ..enqueue(
          dataReply(parcelJson(eligible: false, exception: _exception())),
        )
        ..enqueue(failureReply('Already handled', status: 409));
      await f.open(tester, _detail);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accept as is'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(f.app.toaster.messages, ['error: Already handled']);
      expect(find.text('Confirm'), findsOneWidget);
    });
  });

  group('delete a pending package', () {
    Map<String, Object?> pending() => parcelJson(
      packageStatus: 'PENDING',
      eligible: false,
      freeDays: null,
      status: {'key': 'pending', 'label': 'Pending', 'tone': 'info'},
    );

    testWidgets('confirm, delete, go back to the refreshed list', (
      tester,
    ) async {
      final f = ForwardingFixture();
      f.http
        // The warehouse list, the parcel, the delete, the list again.
        ..enqueue(pageReply([pending()]))
        ..enqueue(dataReply(pending()))
        ..enqueue(dataReply({'id': 'pk1', 'publicId': 'PKG-20261120-0318'}))
        ..enqueue(pageReply([]));
      await f.open(tester, '/member-center/forwarding');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Running shoes'));
      await tester.pumpAndSettle();
      expect(find.byType(WarehouseParcelPage), findsOneWidget);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm deletion'), findsOneWidget);
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      final delete = f.http.requests.firstWhere((r) => r.method == 'DELETE');
      expect(delete.path, '/api/packages/pk1');
      expect(f.app.toaster.messages, ['success: Deleted successfully']);
      expect(find.byType(WarehouseParcelPage), findsNothing);
      expect(find.byType(ForwardingPage), findsOneWidget);
      // The list was read again and the parcel is gone.
      expect(f.parcelRequests, hasLength(2));
      expect(find.text('No parcels'), findsOneWidget);
    });

    testWidgets('a failed delete says why and reloads the parcel', (
      tester,
    ) async {
      final f = ForwardingFixture();
      f.http
        ..enqueue(dataReply(pending()))
        ..enqueue(failureReply('Parcel already received', status: 409))
        ..enqueue(dataReply(parcelJson()));
      await f.open(tester, _detail);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(f.app.toaster.messages, ['error: Parcel already received']);
      expect(find.text('Confirm deletion'), findsNothing);
      expect(find.byType(WarehouseParcelPage), findsOneWidget);
      expect(find.text('Delete'), findsNothing);
    });
  });

  testWidgets('a photo kept by this API is read with the session', (
    tester,
  ) async {
    final f = ForwardingFixture();
    f.http
      ..enqueue(dataReply(parcelJson(photos: ['/api/photos/ph9'])))
      ..enqueue(FakeReply.text('not an image'));
    await f.open(tester, _detail);
    await settleFrames(tester);
    expect(f.http.requests.map((r) => r.path), [
      '/api/packages/pk1',
      '/api/photos/ph9',
    ]);
    expect(find.text('No photos'), findsNothing);
  });

  testWidgets('not found: Page not found', (tester) async {
    final f = ForwardingFixture();
    f.http.enqueue(failureReply('No such package', status: 404));
    await f.open(tester, _detail);
    await tester.pumpAndSettle();
    expect(find.text('Page not found'), findsOneWidget);
    expect(find.byType(ErrorState), findsNothing);
  });

  testWidgets('a server error shows generic copy and retries', (tester) async {
    final f = ForwardingFixture();
    f.http
      ..enqueue(failureReply('Parcel service down'))
      ..enqueue(dataReply(parcelJson()));
    await f.open(tester, _detail);
    await tester.pumpAndSettle();
    expect(find.text(serviceUnavailableKey), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Sneakers'), findsOneWidget);
    expect(f.http.requests, hasLength(2));
  });
}
