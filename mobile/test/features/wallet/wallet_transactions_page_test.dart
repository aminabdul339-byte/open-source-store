import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/router.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/core/api/dio_provider.dart';
import 'package:jiyun_app_client/core/ui/external_actions.dart';
import 'package:jiyun_app_client/shared/widgets/app_spinner.dart';
import 'package:jiyun_app_client/shared/widgets/empty_state.dart';
import 'package:jiyun_app_client/shared/widgets/error_state.dart';
import 'package:jiyun_app_client/shared/widgets/skeleton_box.dart';
import 'package:share_plus/share_plus.dart';

import '../../support/fake_adapter.dart';
import '../home/home_test_support.dart';

const _path = '/api/wallet/transactions';
const _history = WalletTransactionsRoute();

Map<String, Object?> _transaction(
  String id, {
  String type = 'PURCHASE_PAYMENT',
  int amount = -2340,
  String currency = 'USD',
  String? reference,
}) => {
  'id': id,
  'type': type,
  'currency': currency,
  'description': '',
  'amountFen': amount,
  'balanceBefore': 10000,
  'balanceAfter': 7660,
  'referenceType': null,
  'referenceId': reference,
  'createdAt': '2026-11-22T09:15:41Z',
};

FakeReply _page(
  List<Map<String, Object?>> items, {
  int page = 1,
  int pageSize = 20,
  int? total,
}) => FakeReply.json({
  'data': {
    'items': items,
    'page': page,
    'pageSize': pageSize,
    'total': total ?? items.length,
  },
  'requestId': 'req_wallet',
});

FakeReply _failure(String message, {Duration delay = Duration.zero}) =>
    FakeReply.json(
      {
        'error': {'code': 'UNAVAILABLE', 'message': message},
      },
      status: 503,
      delay: delay,
    );

class _Fixture {
  final http = FakeHttpClientAdapter();
  final shares = <({XFile file, String fileName, Rect origin})>[];
  late HomeFixture app;

  List<Object?> get pages => [
    for (final request in http.requests)
      if (request.path == _path) request.queryParameters['page'],
  ];

  Future<void> open(
    WidgetTester tester, {
    WalletTransactionsRoute route = _history,
  }) async {
    startAtHome(tester);
    tester.platformDispatcher.defaultRouteNameTestValue = route.location;
    app = HomeFixture(
      token: 'stored',
      extraOverrides: [
        systemFileShareProvider.overrideWithValue((
          file, {
          required fileName,
          required origin,
        }) async {
          shares.add((file: file, fileName: fileName, origin: origin));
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

void main() {
  homeTestSetUp();

  testWidgets('six skeleton rows, then server error and retry to empty', (
    tester,
  ) async {
    final f = _Fixture();
    f.http
      ..enqueue(
        _failure('History unavailable', delay: const Duration(seconds: 1)),
      )
      ..enqueue(_page([]));
    await f.open(tester);
    expect(find.byType(SkeletonBox), findsNWidgets(24));

    await tester.pumpAndSettle();
    expect(f.pages, [1]);
    expect(find.byType(ErrorState), findsOneWidget);
    expect(find.text(serviceUnavailableKey), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(f.pages, [1, 1]);
    expect(find.text('No wallet transactions'), findsOneWidget);
    expect(
      tester.widget<EmptyState>(find.byType(EmptyState)).illustration,
      EmptyIllustration.wallet,
    );
    expect(find.text('No more'), findsNothing);
  });

  testWidgets('shows server details, signed amounts and eligible receipt', (
    tester,
  ) async {
    final f = _Fixture();
    f.http.enqueue(
      _page([
        _transaction('1', type: 'TOP_UP', amount: 5000, reference: 'TU-0031'),
        _transaction('2', reference: 'PO-0187', currency: 'CAD'),
        _transaction('3', type: 'SHIPMENT_PAYMENT', amount: -3875),
        _transaction('4', type: 'REFUND', amount: 1260),
        _transaction('5', type: 'TOP_UP', amount: 0),
        _transaction('6', type: 'TOP_UP', amount: -500),
      ]),
    );
    await f.open(tester);
    await tester.pumpAndSettle();
    expect(find.text('Transaction History'), findsOneWidget);
    expect(find.text('Purchase Order'), findsOneWidget);
    expect(find.text('Parcel'), findsOneWidget);
    expect(find.text('Refund'), findsOneWidget);
    expect(find.text('Recharge'), findsNWidgets(3));
    expect(find.text('TU-0031'), findsOneWidget);
    expect(find.text('PO-0187'), findsOneWidget);
    expect(find.text('-'), findsNWidgets(4));
    expect(
      find.textContaining(RegExp(r'^2026-11-\d\d \d\d:\d\d:\d\d$')),
      findsNWidgets(6),
    );
    expect(find.text('Payment receipt'), findsOneWidget);
    expect(find.text('Card top-up is awaiting confirmation'), findsNothing);
    expect(find.text('No more'), findsOneWidget);
    for (final (amount, color) in [
      ('+USD 50.00', const Color(0xFF00A046)),
      ('CAD -23.40', const Color(0xFFCF1322)),
      ('USD 0.00', const Color(0xFF00A046)),
    ]) {
      final text = tester.widget<Text>(find.text(amount));
      expect(text.style?.color, color);
      expect(text.textDirection, TextDirection.ltr);
    }
  });

  testWidgets('scroll loads page two, retries its error and reaches the end', (
    tester,
  ) async {
    final f = _Fixture();
    f.http
      ..enqueue(
        _page(
          [
            for (var i = 1; i <= 16; i++)
              _transaction('$i', reference: 'PO-$i'),
          ],
          pageSize: 16,
          total: 17,
        ),
      )
      ..enqueue(
        _failure('Next page unavailable', delay: const Duration(seconds: 2)),
      )
      ..enqueue(
        _page(
          [_transaction('17', reference: 'PO-17')],
          page: 2,
          pageSize: 16,
          total: 17,
        ),
      );
    await f.open(tester);
    await tester.pumpAndSettle();
    expect(f.pages, [1]);

    final scrollable = find.byType(Scrollable);
    await tester.scrollUntilVisible(
      find.text('Loading more…'),
      220,
      scrollable: scrollable,
    );
    expect(f.pages, [1, 2]);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text(serviceUnavailableKey), findsOneWidget);
    expect(find.text('PO-16'), findsOneWidget);

    await tester.ensureVisible(find.text('Try again'));
    await tester.pump();
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('No more'),
      140,
      scrollable: scrollable,
    );
    expect(f.pages, [1, 2, 2]);
    expect(find.text('PO-17'), findsOneWidget);
  });

  testWidgets('pull to refresh replaces page one', (tester) async {
    final f = _Fixture();
    f.http
      ..enqueue(_page([_transaction('1', reference: 'Old reference')]))
      ..enqueue(_page([_transaction('2', reference: 'New reference')]));
    await f.open(tester);
    await tester.pumpAndSettle();
    expect(find.text('Old reference'), findsOneWidget);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, 350));
    await tester.pumpAndSettle();
    expect(f.pages, [1, 1]);
    expect(find.text('Old reference'), findsNothing);
    expect(find.text('New reference'), findsOneWidget);
  });

  testWidgets('the optional Stripe return query displays the pending banner', (
    tester,
  ) async {
    const route = WalletTransactionsRoute(topUpPending: true);
    expect(route.location, '/member-center/wallet?topup=pending');
    final f = _Fixture();
    f.http.enqueue(_page([]));
    await f.open(tester, route: route);
    await tester.pumpAndSettle();
    expect(find.text('Card top-up is awaiting confirmation'), findsOneWidget);
    expect(find.text('No wallet transactions'), findsOneWidget);
  });

  testWidgets('downloads with the session and shares a PDF only once', (
    tester,
  ) async {
    const pdf = '%PDF-1.4';
    final f = _Fixture();
    f.http
      ..enqueue(_page([_transaction('tx-1', type: 'TOP_UP', amount: 5000)]))
      ..enqueue(
        FakeReply.text(pdf, headers: {'content-type': 'application/pdf'}),
      );
    await f.open(tester);
    await tester.pumpAndSettle();
    final link = find.text('Payment receipt');
    final linkCenter = tester.getCenter(link);
    await tester.tapAt(linkCenter);
    await tester.tapAt(linkCenter);
    await tester.pumpAndSettle();

    expect(f.http.requests, hasLength(2));
    expect(f.http.last.path, '$_path/tx-1/receipt');
    expect(f.http.last.headers['Authorization'], 'Bearer stored');
    expect(f.http.last.headers['Accept'], 'application/pdf');
    final share = f.shares.single;
    expect(share.fileName, 'wallet-receipt-tx-1.pdf');
    expect(share.file.mimeType, 'application/pdf');
    expect(await share.file.readAsBytes(), utf8.encode(pdf));
    expect(share.origin.contains(linkCenter), isTrue);
    expect(f.app.toaster.messages, isEmpty);
  });

  testWidgets('receipt shows busy state and toasts the generic service error', (
    tester,
  ) async {
    final f = _Fixture();
    f.http
      ..enqueue(_page([_transaction('tx-1', type: 'TOP_UP', amount: 5000)]))
      ..enqueue(
        _failure('Receipt unavailable', delay: const Duration(seconds: 1)),
      );
    await f.open(tester);
    await tester.pumpAndSettle();
    final linkCenter = tester.getCenter(find.text('Payment receipt'));
    await tester.tapAt(linkCenter);
    await tester.pump();
    expect(find.byType(AppSpinner), findsOneWidget);
    await tester.tapAt(linkCenter);

    await tester.pumpAndSettle();
    expect(f.http.requests, hasLength(2));
    expect(f.app.toaster.messages, ['error: $serviceUnavailableKey']);
    expect(f.shares, isEmpty);
    expect(find.text('Payment receipt'), findsOneWidget);
    expect(find.byType(AppSpinner), findsNothing);
  });
}
