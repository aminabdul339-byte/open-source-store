import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/router.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/core/api/dio_provider.dart';
import 'package:jiyun_app_client/core/ui/in_app_browser.dart';
import 'package:jiyun_app_client/features/home/home_page.dart';
import 'package:jiyun_app_client/features/me/data/me_summary.dart';
import 'package:jiyun_app_client/features/me/widgets/top_up_sheet.dart';
import 'package:jiyun_app_client/features/payment/data/purchase_payment_repository.dart';
import 'package:jiyun_app_client/features/payment/purchase_payment_page.dart';
import 'package:jiyun_app_client/features/payment/purchase_payment_result_page.dart';
import 'package:jiyun_app_client/features/payment/widgets/cashier_controls.dart';
import 'package:jiyun_app_client/features/purchase_orders/data/purchase_orders.dart';
import 'package:jiyun_app_client/features/purchase_orders/purchase_order_detail_page.dart';
import 'package:jiyun_app_client/features/purchase_orders/purchase_orders_page.dart';
import 'package:jiyun_app_client/features/wallet/top_up/top_up_data.dart';
import 'package:jiyun_app_client/features/wallet/top_up/top_up_method_page.dart';
import 'package:jiyun_app_client/gen/payments/models/payment_options.dart';
import 'package:jiyun_app_client/shared/widgets/error_state.dart';
import 'package:jiyun_app_client/shared/widgets/payment_skeleton.dart';

import '../../support/fake_adapter.dart';
import '../home/home_test_support.dart';
import '../purchase_orders/purchase_order_test_support.dart'
    show orderJson, orderReply, ordersPage;
import 'payment_test_support.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

class _PaymentFixture {
  _PaymentFixture(
    this.repository, {
    int balance = 25840,
    String walletCurrency = 'USD',
    this.location = '/payment?id=$testOrderId',
  }) : wallet = MeWallet(balanceMinor: balance, currency: walletCurrency);

  final FakePaymentRepository repository;
  final String location;
  final MeWallet wallet;
  final browserUrls = <Uri>[];
  int walletReads = 0;
  int navReads = 0;
  int countReads = 0;
  late final HomeFixture fixture;

  Future<void> open(WidgetTester tester) async {
    startAtHome(tester);
    tester.platformDispatcher.defaultRouteNameTestValue = location;
    fixture = HomeFixture(
      token: 'token',
      extraOverrides: [
        purchasePaymentRepositoryProvider.overrideWithValue(repository),
        topUpOptionsProvider.overrideWith(
          (ref) async => const PaymentOptions(
            currency: 'USD',
            stripe: true,
            publishableKey: null,
            cardTopup: true,
            bank: false,
            bankAccounts: [],
            bankDetails: null,
            minTopupFen: 100,
            maxTopupFen: 100000,
          ),
        ),
        paymentBrowserProvider.overrideWithValue(
          (url) async => browserUrls.add(url),
        ),
        meWalletProvider.overrideWith((ref) async {
          walletReads++;
          return wallet;
        }),
        meNavCountsProvider.overrideWith((ref) async {
          navReads++;
          return (warehouseParcels: 0, unpaidShipments: 0);
        }),
        mePurchaseOrderCountsProvider.overrideWith((ref) async {
          countReads++;
          return (awaitingPayment: 0, after: 0);
        }),
      ],
    );
    await tester.pumpWidget(await fixture.app());
    await _settle(tester);
  }
}

Future<void> _stripe(WidgetTester tester) async {
  await tester.tap(find.text('Stripe'));
  await tester.pump();
  await tester.tap(find.text('Confirm Payment'));
  await _settle(tester);
}

Future<void> _returnFromBrowser(WidgetTester tester) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await _settle(tester);
}

Future<void> _balance(WidgetTester tester, String amount) async {
  await tester.tap(find.text(amount));
  await tester.pump();
}

void main() {
  homeTestSetUp();

  testWidgets(
    'loading, server message, then retry shows the current bill and options',
    (tester) async {
      final order = Completer<PurchasePaymentOrder>();
      final repository = FakePaymentRepository()
        ..loadOrder = () => order.future;
      final f = _PaymentFixture(repository);
      tester.view.padding = const FakeViewPadding(bottom: 34);
      addTearDown(tester.view.resetPadding);
      await f.open(tester);
      final skeleton = find.byType(PaymentSkeleton);
      expect(skeleton, findsOneWidget);
      expect(find.byType(PaymentFooter), findsNothing);
      expect(find.text('Confirm Payment'), findsNothing);
      expect(
        tester.getBottomLeft(skeleton).dy,
        tester.view.physicalSize.height - 34,
      );
      expect(repository.optionReads, 0);
      expect(f.walletReads, 0);

      order.completeError(
        const ServerFailure(
          statusCode: 503,
          code: 'UNAVAILABLE',
          serverMessage: 'Retry that order',
        ),
      );
      await _settle(tester);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text(serviceUnavailableKey), findsOneWidget);
      expect(find.byType(PaymentFooter), findsNothing);
      expect(find.text('Confirm Payment'), findsNothing);

      repository.loadOrder = null;
      await tester.tap(find.text('Try again'));
      await _settle(tester);
      expect(find.text('Pay with Balance'), findsOneWidget);
      expect(find.text('Online Payment'), findsOneWidget);
      expect(find.text('USD 258.40'), findsOneWidget);
      expect(
        find.textContaining('Actual Payable:', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Payable USD 106.36'), findsOneWidget);
      expect(find.text('Transaction Fee USD 0.00'), findsOneWidget);
      expect(skeleton, findsNothing);
      expect(find.byType(PaymentFooter), findsOneWidget);
      expect(find.text('Confirm Payment'), findsOneWidget);
    },
  );

  testWidgets(
    'Stripe is hidden when disabled and no method shows the selection toast',
    (tester) async {
      final repository = FakePaymentRepository()..stripeAvailable = false;
      final f = _PaymentFixture(repository);
      await f.open(tester);
      expect(find.text('Stripe'), findsNothing);
      expect(find.text('Online Payment'), findsNothing);
      await tester.tap(find.text('Confirm Payment'));
      await _settle(tester);
      expect(f.fixture.toaster.messages, [
        'error: Please select a payment method',
      ]);
      expect(repository.walletPayments, isEmpty);
      expect(repository.stripeAttempts, isEmpty);
    },
  );

  testWidgets(
    'low balance shows the warning, shortfall toast, and prefilled Top Up',
    (tester) async {
      final repository = FakePaymentRepository();
      final f = _PaymentFixture(repository, balance: 5230);
      await f.open(tester);
      final warning = tester.widget<Text>(
        find.text('Not enough to cover this order'),
      );
      expect(warning.style!.color, const Color(0xFFCF0C02));

      await _balance(tester, 'USD 52.30');
      await tester.tap(find.text('Confirm Payment'));
      await _settle(tester);
      expect(f.fixture.toaster.messages, [
        'error: Your wallet balance is USD 54.06 short',
      ]);
      expect(repository.walletPayments, isEmpty);

      await tester.tap(find.text('Top Up'));
      await _settle(tester);
      expect(find.byType(TopUpSheet), findsOneWidget);
      expect(
        find.text('Still needed for this order: USD 54.06'),
        findsOneWidget,
      );
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, '54.06');
      await tester.enterText(find.byType(TextField), '0.00');
      await tester.tap(find.text('Recharge'));
      await _settle(tester);
      expect(
        f.fixture.toaster.messages.last,
        'info: Please enter a recharge amount',
      );
      expect(find.byType(TopUpSheet), findsOneWidget);
      await tester.enterText(find.byType(TextField), '54.06');
      await tester.tap(find.text('Recharge'));
      await _settle(tester);
      expect(find.byType(TopUpSheet), findsNothing);
      final page = tester.widget<TopUpMethodPage>(find.byType(TopUpMethodPage));
      expect(page.amount, '54.06');
      expect(page.purchase, testOrderId);
      expect(
        f.fixture.toaster.messages.last,
        'info: Please enter a recharge amount',
      );
    },
  );

  testWidgets(
    'wallet double tap creates one payment and invalidates Me resources',
    (tester) async {
      final pending = Completer<bool>();
      final repository = FakePaymentRepository()..pay = () => pending.future;
      final f = _PaymentFixture(repository);
      await f.open(tester);
      final container = f.fixture.container;
      final walletSub = container.listen(meWalletProvider, (_, _) {});
      final navSub = container.listen(meNavCountsProvider, (_, _) {});
      final orderSub = container.listen(
        mePurchaseOrderCountsProvider,
        (_, _) {},
      );
      addTearDown(walletSub.close);
      addTearDown(navSub.close);
      addTearDown(orderSub.close);
      await _settle(tester);
      final initialReads = (f.walletReads, f.navReads, f.countReads);

      await _balance(tester, 'USD 258.40');
      final confirm = tester.getCenter(find.text('Confirm Payment'));
      await tester.tapAt(confirm);
      await tester.pump();
      await tester.tapAt(confirm);
      await _settle(tester);
      expect(repository.walletPayments, [(order: testOrderId, bill: 'bill-1')]);

      pending.complete(true);
      await _settle(tester);
      expect(find.text('Your order is successfully placed'), findsOneWidget);
      expect(find.byType(PurchasePaymentPage), findsNothing);
      expect(f.fixture.toaster.messages.single, 'success: Payment successful');
      expect(f.walletReads, greaterThan(initialReads.$1));
      expect(f.navReads, greaterThan(initialReads.$2));
      expect(f.countReads, greaterThan(initialReads.$3));

      await tester.binding.handlePopRoute();
      await _settle(tester);
      expect(find.byType(PurchasePaymentPage), findsNothing);
    },
  );

  testWidgets(
    'wallet timeout reads bill status before another submission is possible',
    (tester) async {
      final repository = FakePaymentRepository()
        ..pay = () async => throw const TimeoutFailure();
      final f = _PaymentFixture(repository);
      await f.open(tester);
      final recovery = Completer<PurchasePaymentOrder>();
      repository.loadOrder = () => recovery.future;
      await _balance(tester, 'USD 258.40');
      await tester.tap(find.text('Confirm Payment'));
      await _settle(tester);
      expect(repository.orderReads, [testOrderId, testOrderId]);
      expect(find.byType(PaymentSkeleton), findsOneWidget);
      expect(find.text('Confirm Payment'), findsNothing);
      expect(repository.walletPayments, hasLength(1));

      recovery.complete(testOrder);
      await _settle(tester);
      repository.pay = null;
      await tester.tap(find.text('Confirm Payment'));
      await _settle(tester);
      expect(
        repository.walletPayments,
        List.filled(2, (order: testOrderId, bill: 'bill-1')),
      );
      expect(find.text('Your order is successfully placed'), findsOneWidget);
    },
  );

  testWidgets(
    'an uncertain wallet debit needs a successful read; a paid bill goes to Result',
    (tester) async {
      final repository = FakePaymentRepository()
        ..pay = () async => throw const NetworkFailure();
      final f = _PaymentFixture(repository);
      await f.open(tester);
      repository.loadOrder = () async => throw const NetworkFailure();
      await _balance(tester, 'USD 258.40');
      await tester.tap(find.text('Confirm Payment'));
      await _settle(tester);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('Confirm Payment'), findsNothing);

      repository.loadOrder = () async => testPaidOrder;
      await tester.tap(find.text('Try again'));
      await _settle(tester);
      expect(find.text('Your order is successfully placed'), findsOneWidget);
      expect(repository.walletPayments, hasLength(1));
      expect(repository.orderReads, hasLength(3));
    },
  );

  testWidgets(
    'an already-paid bill offers View Order without loading payment methods',
    (tester) async {
      final repository = FakePaymentRepository()
        ..loadOrder = () async => testPaidOrder;
      final f = _PaymentFixture(repository);
      await f.open(tester);
      expect(find.text('Payment successful'), findsOneWidget);
      expect(find.byType(PaymentFooter), findsNothing);
      expect(repository.optionReads, 0);
      expect(f.walletReads, 0);
      await tester.tap(find.text('View Order'));
      await _settle(tester);
      expect(find.text('Your order is successfully placed'), findsOneWidget);
    },
  );

  testWidgets('cancelled and missing orders have no payment controls', (
    tester,
  ) async {
    final repository = FakePaymentRepository()
      ..loadOrder = () async => (stage: 'cancelled', bill: null);
    final f = _PaymentFixture(repository);
    await f.open(tester);
    expect(find.text('Order not found.'), findsOneWidget);
    expect(find.text('Pending Payment'), findsOneWidget);
    expect(find.byType(PaymentFooter), findsNothing);
    expect(find.text('Confirm Payment'), findsNothing);

    // Pending Payment opens the list on the pending payment tab; the cashier
    // is gone from the stack.
    final http = FakeHttpClientAdapter()..enqueue(ordersPage([]));
    f.fixture.container.read(dioProvider).httpClientAdapter = http;
    await tester.tap(find.text('Pending Payment'));
    await _settle(tester);
    expect(find.byType(PurchaseOrdersPage), findsOneWidget);
    expect(find.byType(PurchasePaymentPage), findsNothing);
    expect(http.last.queryParameters['status'], 'awaiting_payment');
    expect(f.fixture.toaster.messages, isEmpty);

    final router = f.fixture.container.read(routerProvider);
    repository.loadOrder = () async => throw const ServerFailure(
      statusCode: 404,
      code: 'NOT_FOUND',
      serverMessage: 'Purchase order not found.',
    );
    router.go(const PurchasePaymentRoute(orderId: 'missing').location);
    await _settle(tester);
    expect(find.text('Purchase order not found.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.byType(PaymentFooter), findsNothing);
  });

  testWidgets(
    'Stripe opens the browser and polls the returned payment id on resume until paid',
    (tester) async {
      var checks = 0;
      final repository = FakePaymentRepository()
        ..poll = () async => testCard(++checks == 2 ? 'paid' : 'pending');
      final f = _PaymentFixture(repository);
      await f.open(tester);
      await _stripe(tester);
      expect(f.browserUrls, [Uri.parse(testCheckoutUrl)]);
      expect(repository.stripeAttempts.single.bill, testBill);
      expect(repository.statusReads, isEmpty);
      expect(find.byType(PaymentProcessing), findsOneWidget);

      await _returnFromBrowser(tester);
      expect(repository.statusReads.single, (
        order: testOrderId,
        payment: 'returned-payment-id',
      ));
      expect(find.byType(PaymentProcessing), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await _settle(tester);
      expect(repository.statusReads, hasLength(2));
      expect(find.text('Your order is successfully placed'), findsOneWidget);
    },
  );

  testWidgets('Stripe expired response shows the failed result', (
    tester,
  ) async {
    final repository = FakePaymentRepository()
      ..poll = () async => testCard('expired');
    final f = _PaymentFixture(repository);
    await f.open(tester);
    await _stripe(tester);
    await _returnFromBrowser(tester);
    expect(
      find.text(
        'Payment failed. Please try again or use another payment method.',
      ),
      findsOneWidget,
    );
    expect(
      tester
          .widget<PurchasePaymentResultPage>(
            find.byType(PurchasePaymentResultPage),
          )
          .paid,
      isFalse,
    );
  });

  testWidgets(
    'Stripe review shows the review toast and blocks another payment',
    (tester) async {
      final repository = FakePaymentRepository()
        ..poll = () async => testCard('review');
      final f = _PaymentFixture(repository);
      await f.open(tester);
      await _stripe(tester);
      await _returnFromBrowser(tester);
      expect(f.fixture.toaster.messages, [
        'info: Card payment is under review',
      ]);
      expect(find.byType(PurchasePaymentResultPage), findsNothing);
      await _balance(tester, 'USD 258.40');
      await tester.tapAt(tester.getCenter(find.text('Confirm Payment')));
      await _settle(tester);
      expect(repository.walletPayments, isEmpty);
      expect(repository.stripeAttempts, hasLength(1));
    },
  );

  testWidgets(
    'Stripe stops at 15 pending checks; explicit cancel can unlock the bill',
    (tester) async {
      final repository = FakePaymentRepository();
      final f = _PaymentFixture(repository);
      await f.open(tester);
      await _stripe(tester);
      await _returnFromBrowser(tester);
      for (var i = 0; i < 14; i++) {
        await tester.pump(const Duration(seconds: 2));
      }
      await _settle(tester);
      expect(repository.statusReads, hasLength(15));
      expect(
        find.text('Card payment is awaiting confirmation'),
        findsOneWidget,
      );
      expect(find.byType(PurchasePaymentResultPage), findsNothing);
      await tester.pump(const Duration(seconds: 4));
      expect(repository.statusReads, hasLength(15));

      await tester.tap(find.text('Cancel'));
      await _settle(tester);
      expect(repository.cancellations.single, (
        order: testOrderId,
        payment: 'returned-payment-id',
      ));
      expect(find.text('Confirm Payment'), findsOneWidget);
      expect(find.byType(PurchasePaymentResultPage), findsNothing);
    },
  );

  testWidgets(
    'a status timeout offers another check without recreating Stripe payment',
    (tester) async {
      final repository = FakePaymentRepository()
        ..poll = () async => throw const TimeoutFailure();
      final f = _PaymentFixture(repository);
      await f.open(tester);
      await _stripe(tester);
      await _returnFromBrowser(tester);
      expect(find.textContaining('timed out'), findsOneWidget);
      repository.poll = () async => testCard('paid');
      await tester.tap(find.text('Try again'));
      await _settle(tester);
      expect(repository.stripeAttempts, hasLength(1));
      expect(repository.statusReads, hasLength(2));
      expect(find.text('Your order is successfully placed'), findsOneWidget);
    },
  );

  testWidgets(
    'Stripe creation retries with the original UUID after a lost response',
    (tester) async {
      final repository = FakePaymentRepository()
        ..createCard = () async => throw const NetworkFailure();
      final f = _PaymentFixture(repository);
      await f.open(tester);
      await _stripe(tester);
      final request = repository.stripeAttempts.single;
      expect(f.browserUrls, isEmpty);
      repository.createCard = () async => testCard('paid');
      await tester.tap(find.text('Confirm Payment'));
      await _settle(tester);
      expect(repository.stripeAttempts, [request, request]);
      expect(find.text('Your order is successfully placed'), findsOneWidget);
    },
  );

  testWidgets('a pending Stripe attempt is recovered on cashier entry', (
    tester,
  ) async {
    final repository = FakePaymentRepository();
    repository.latest = testCard('pending');
    repository.poll = () async => testCard('paid');
    final f = _PaymentFixture(repository);
    await f.open(tester);
    expect(repository.statusReads.single.payment, 'returned-payment-id');
    expect(repository.stripeAttempts, isEmpty);
    expect(f.browserUrls, isEmpty);
    expect(find.text('Your order is successfully placed'), findsOneWidget);
  });

  testWidgets(
    'success Result: View Order opens the order, Keep shopping Home',
    (tester) async {
      final f = _PaymentFixture(FakePaymentRepository());
      await f.open(tester);
      final http = FakeHttpClientAdapter()
        ..enqueue(orderReply(orderJson(id: testOrderId)))
        ..enqueue(ordersPage([]));
      f.fixture.container.read(dioProvider).httpClientAdapter = http;
      final router = f.fixture.container.read(routerProvider);
      final result = PurchasePaymentResultRoute(
        orderId: testOrderId,
        $extra: true,
      );
      router.go(result.location, extra: result.$extra);
      await _settle(tester);
      await tester.tap(find.text('View Order'));
      await _settle(tester);
      expect(find.byType(PurchaseOrderDetailPage), findsOneWidget);
      expect(http.requests.first.path, '/api/purchase-orders/$testOrderId');
      expect(f.fixture.toaster.messages, isEmpty);

      // Back never lands in a paid cashier or the result page.
      await tester.tap(find.bySemanticsLabel('Back'));
      await _settle(tester);
      expect(find.byType(PurchasePaymentPage), findsNothing);
      expect(find.byType(PurchasePaymentResultPage), findsNothing);
      expect(find.byType(PurchaseOrdersPage), findsOneWidget);

      router.go(result.location, extra: result.$extra);
      await _settle(tester);
      await tester.tap(find.text('Keep shopping'));
      await _settle(tester);
      expect(find.byType(HomePage), findsOneWidget);
      expect(find.byType(PurchasePaymentPage), findsNothing);
    },
  );

  testWidgets('failed Result: View Order opens the order, Close goes Home', (
    tester,
  ) async {
    final f = _PaymentFixture(FakePaymentRepository());
    await f.open(tester);
    final http = FakeHttpClientAdapter()
      ..enqueue(orderReply(orderJson(id: testOrderId)));
    f.fixture.container.read(dioProvider).httpClientAdapter = http;
    final router = f.fixture.container.read(routerProvider);
    final result = PurchasePaymentResultRoute(
      orderId: testOrderId,
      $extra: false,
    );
    router.go(result.location, extra: result.$extra);
    await _settle(tester);
    expect(find.text('Keep shopping'), findsNothing);
    await tester.tap(find.text('View Order'));
    await _settle(tester);
    expect(find.byType(PurchaseOrderDetailPage), findsOneWidget);
    expect(f.fixture.toaster.messages, isEmpty);

    router.go(result.location, extra: result.$extra);
    await _settle(tester);
    await tester.tap(find.byTooltip('Close'));
    await _settle(tester);
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('a paid order refreshes the list and detail it was opened from', (
    tester,
  ) async {
    final f = _PaymentFixture(FakePaymentRepository());
    await f.open(tester);
    final container = f.fixture.container;
    final http = FakeHttpClientAdapter()
      ..enqueue(orderReply(orderJson(id: testOrderId)))
      ..enqueue(ordersPage([orderJson(id: testOrderId)]))
      ..enqueue(orderReply(orderJson(id: testOrderId)));
    container.read(dioProvider).httpClientAdapter = http;
    // The detail and the list were read before paying and are still alive.
    final detail = container.listen(
      purchaseOrderDetailProvider(testOrderId),
      (_, _) {},
    );
    const query = PurchaseOrderQuery();
    final list = container.listen(purchaseOrdersProvider(query), (_, _) {});
    addTearDown(detail.close);
    addTearDown(list.close);
    await _settle(tester);
    unawaited(
      container.read(purchaseOrdersProvider(query).notifier).fetchNextPage(),
    );
    await _settle(tester);
    expect(http.requests.map((r) => r.path), [
      '/api/purchase-orders/$testOrderId',
      '/api/purchase-orders',
    ]);
    expect(list.read().pages, hasLength(1));

    await _balance(tester, 'USD 258.40');
    await tester.tap(find.text('Confirm Payment'));
    await _settle(tester);
    expect(find.text('Your order is successfully placed'), findsOneWidget);
    // The detail was read again; the list restarts from page one.
    expect(http.requests, hasLength(3));
    expect(http.last.path, '/api/purchase-orders/$testOrderId');
    expect(list.read().pages, isEmpty);
    expect(list.read().hasNextPage, isTrue);
  });

  testWidgets(
    'a result URL lacking a server-confirmed outcome opens the cashier',
    (tester) async {
      final repository = FakePaymentRepository();
      final f = _PaymentFixture(
        repository,
        location: '/payment/result?id=$testOrderId',
      );
      await f.open(tester);
      expect(find.byType(PurchasePaymentPage), findsOneWidget);
      expect(find.byType(PurchasePaymentResultPage), findsNothing);
      expect(repository.orderReads, [testOrderId]);
    },
  );
}
