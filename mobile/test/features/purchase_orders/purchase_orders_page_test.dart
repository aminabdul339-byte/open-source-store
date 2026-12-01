import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/router.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/features/auth/login_page.dart';
import 'package:jiyun_app_client/features/payment/purchase_payment_page.dart';
import 'package:jiyun_app_client/features/purchase_orders/data/purchase_order_status.dart';
import 'package:jiyun_app_client/features/purchase_orders/purchase_order_detail_page.dart';
import 'package:jiyun_app_client/features/purchase_orders/purchase_orders_page.dart';
import 'package:jiyun_app_client/features/purchase_orders/widgets/order_actions.dart';
import 'package:jiyun_app_client/shared/widgets/empty_state.dart';
import 'package:jiyun_app_client/shared/widgets/error_state.dart';
import 'package:jiyun_app_client/shared/widgets/skeleton_box.dart';

import '../home/home_test_support.dart';
import 'purchase_order_test_support.dart';

const _list = '/member-center/purchase-orders';

Map<String, Object?> _order(
  int n, {
  String stage = 'awaiting_payment',
  String billStatus = 'issued',
  bool bill = true,
}) => orderJson(
  id: 'order-$n',
  number: 'PO-$n',
  stage: stage,
  items: [orderItemJson(id: 'item-$n', name: 'Product $n', variant: 'Blue $n')],
  bills: bill ? [billJson(id: 'bill-$n', status: billStatus)] : [],
);

Color _tabColor(WidgetTester tester, String label) => tester
    .widget<Text>(
      find.descendant(
        of: find.byType(SingleChildScrollView).first,
        matching: find.text(label),
      ),
    )
    .style!
    .color!;

Future<void> _pullToRefresh(WidgetTester tester) async {
  await tester.drag(find.byType(CustomScrollView), const Offset(0, 350));
  await tester.pumpAndSettle();
}

void main() {
  homeTestSetUp();

  testWidgets('skeleton cards, then a server error, retry and the empty list', (
    tester,
  ) async {
    final f = OrdersFixture();
    f.http
      ..enqueue(
        orderFailure('Orders unavailable', delay: const Duration(seconds: 1)),
      )
      ..enqueue(ordersPage([]));
    await f.open(tester, _list);
    expect(find.byType(PurchaseOrdersPage), findsOneWidget);
    expect(find.text('Purchase Order'), findsOneWidget);
    expect(find.byType(SkeletonBox), findsWidgets);

    await tester.pumpAndSettle();
    expect(find.byType(ErrorState), findsOneWidget);
    expect(find.text(serviceUnavailableKey), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(f.orderRequests, hasLength(2));
    expect(find.text('No purchase orders'), findsOneWidget);
    expect(
      tester.widget<EmptyState>(find.byType(EmptyState)).illustration,
      EmptyIllustration.orders,
    );
    expect(find.text('No more'), findsNothing);
  });

  testWidgets('ALL asks page one without a status; cards show the order', (
    tester,
  ) async {
    final f = OrdersFixture();
    f.http.enqueue(
      ordersPage([
        _order(1),
        _order(2, stage: 'shipped', billStatus: 'paid'),
        _order(3, bill: false),
      ]),
    );
    await f.open(tester, _list);
    await tester.pumpAndSettle();
    final query = f.orderRequests.single.queryParameters;
    expect(query['page'], 1);
    expect(query['pageSize'], 10);
    expect(query.containsKey('status'), isFalse);
    expect(query.containsKey('q'), isFalse);

    expect(find.text('PO-1'), findsOneWidget);
    expect(find.text('Product 1'), findsOneWidget);
    expect(find.text('Blue 1'), findsOneWidget);
    expect(find.text('x2'), findsNWidgets(3));
    expect(find.text(formatOrderTime(orderCreatedAt)), findsNWidgets(3));
    // The list says Paid for any paid bill, whatever the stage.
    expect(find.text('Pending Payment'), findsNWidgets(2)); // tab + card
    expect(find.text('Paid'), findsOneWidget);
    // Totals come from the bill; a missing bill is a dash.
    expect(find.text('USD 106.36'), findsNWidgets(2));
    expect(find.text('—'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('No more'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Filter'), findsOneWidget);
  });

  testWidgets('tab badges: red count on Pending Payment, pill on Returns', (
    tester,
  ) async {
    final f = OrdersFixture(awaitingPayment: 120, after: 5);
    f.http.enqueue(ordersPage([]));
    await f.open(tester, _list);
    await tester.pumpAndSettle();
    expect(find.text('99+'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
  });

  testWidgets('every tab asks its own status; Filter is on ALL only', (
    tester,
  ) async {
    final f = OrdersFixture();
    f.http
      ..enqueue(ordersPage([_order(1)]))
      ..enqueue(ordersPage([_order(2)]))
      ..enqueue(ordersPage([_order(3, stage: 'stocked', billStatus: 'paid')]))
      ..enqueue(ordersPage([]))
      ..enqueue(ordersPage([]))
      ..enqueue(ordersPage([_order(5)]));
    await f.open(tester, _list);
    await tester.pumpAndSettle();
    expect(find.text('Filter'), findsOneWidget);
    expect(_tabColor(tester, 'ALL'), const Color(0xFFCF0C02));

    await tester.tap(
      find.descendant(
        of: find.byType(SingleChildScrollView).first,
        matching: find.text('Pending Payment'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('PO-2'), findsOneWidget);
    expect(find.text('Filter'), findsNothing);

    for (final label in ['Stored', 'Awaiting receipt', 'Returns and Refunds']) {
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(find.text('Filter'), findsNothing, reason: label);
    }
    expect(_tabColor(tester, 'Returns and Refunds'), const Color(0xFFCF0C02));
    expect(_tabColor(tester, 'ALL'), isNot(const Color(0xFFCF0C02)));

    await tester.ensureVisible(find.text('ALL'));
    await tester.tap(find.text('ALL'));
    await tester.pumpAndSettle();
    expect(find.text('Filter'), findsOneWidget);
    expect(f.statuses, [
      null,
      'awaiting_payment',
      'stocked',
      'awaiting_receipt',
      'after',
      null,
    ]);
  });

  testWidgets('the status query opens its tab or the Filter on ALL', (
    tester,
  ) async {
    final f = OrdersFixture();
    f.http.enqueue(ordersPage([]));
    await f.open(tester, '$_list?status=stocked');
    await tester.pumpAndSettle();
    expect(f.statuses, ['stocked']);
    expect(_tabColor(tester, 'Stored'), const Color(0xFFCF0C02));
    expect(find.text('Filter'), findsNothing);
    expect(
      const PurchaseOrdersRoute(status: 'awaiting_payment').location,
      '$_list?status=awaiting_payment',
    );
    expect(const PurchaseOrdersRoute().location, _list);
  });

  testWidgets('a Filter status asks it on ALL and a tab switch clears it', (
    tester,
  ) async {
    final f = OrdersFixture();
    f.http
      ..enqueue(ordersPage([]))
      ..enqueue(ordersPage([_order(7, stage: 'buying', billStatus: 'paid')]))
      ..enqueue(ordersPage([]))
      ..enqueue(ordersPage([]));
    await f.open(tester, _list);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();
    // All and the twelve statuses; the panel scrolls.
    final panel = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    );
    for (final label in ['All', 'Pending processing', 'Purchasing']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    await tester.scrollUntilVisible(
      find.text('Cancelled'),
      100,
      scrollable: panel,
    );
    for (final label in [
      'Merchant Shipped',
      'Partially received',
      'Packaged',
      'Shipped',
      'Exceptions',
    ]) {
      expect(
        find.text(label, skipOffstage: false),
        findsOneWidget,
        reason: label,
      );
    }
    await tester.drag(panel, const Offset(0, 1000));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Purchasing'));
    await tester.pumpAndSettle();
    expect(find.text('Pending processing'), findsNothing);
    expect(find.text('PO-7'), findsOneWidget);
    expect(f.statuses, [null, 'buying']);

    await tester.tap(find.text('Stored'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ALL'));
    await tester.pumpAndSettle();
    expect(f.statuses, [null, 'buying', 'stocked', null]);

    // The panel closes when the backdrop is tapped.
    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();
    expect(find.text('Pending processing'), findsOneWidget);
    await tester.tapAt(const Offset(20, 700));
    await tester.pumpAndSettle();
    expect(find.text('Pending processing'), findsNothing);
  });

  testWidgets('the search sends the order number and keeps it across tabs', (
    tester,
  ) async {
    final f = OrdersFixture();
    f.http
      ..enqueue(ordersPage([_order(1), _order(2)]))
      ..enqueue(ordersPage([_order(2)]))
      ..enqueue(ordersPage([_order(2)]))
      ..enqueue(ordersPage([_order(1), _order(2)]));
    await f.open(tester, _list);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '  PO-2 ');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(f.orderRequests.last.queryParameters['q'], 'PO-2');
    expect(find.text('PO-1'), findsNothing);

    await tester.tap(find.text('Stored'));
    await tester.pumpAndSettle();
    expect(f.orderRequests.last.queryParameters['q'], 'PO-2');
    expect(f.orderRequests.last.queryParameters['status'], 'stocked');

    await tester.enterText(find.byType(TextField), '');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(f.orderRequests.last.queryParameters.containsKey('q'), isFalse);
  });

  testWidgets('scrolling loads page two and ends with No more', (tester) async {
    final f = OrdersFixture();
    f.http
      ..enqueue(
        ordersPage([for (var i = 1; i <= 10; i++) _order(i)], total: 11),
      )
      ..enqueue(ordersPage([_order(11)], page: 2, total: 11));
    await f.open(tester, _list);
    await tester.pumpAndSettle();
    expect(f.orderRequests, hasLength(1));
    expect(find.text('No more'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('No more'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(f.orderRequests.map((r) => r.queryParameters['page']), [1, 2]);
    expect(find.text('PO-11'), findsOneWidget);
  });

  testWidgets('a failed next page can be retried', (tester) async {
    final f = OrdersFixture();
    f.http
      ..enqueue(
        ordersPage([for (var i = 1; i <= 10; i++) _order(i)], total: 11),
      )
      ..enqueue(orderFailure('Next page unavailable'))
      ..enqueue(ordersPage([_order(11)], page: 2, total: 11));
    await f.open(tester, _list);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(serviceUnavailableKey),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('No more'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(f.orderRequests.map((r) => r.queryParameters['page']), [1, 2, 2]);
  });

  testWidgets('pull to refresh replaces the list and reads the counts', (
    tester,
  ) async {
    final f = OrdersFixture();
    f.http
      ..enqueue(ordersPage([_order(1)]))
      ..enqueue(ordersPage([_order(2)]));
    await f.open(tester, _list);
    await tester.pumpAndSettle();
    final counts = f.countReads;
    expect(find.text('PO-1'), findsOneWidget);

    await _pullToRefresh(tester);
    expect(f.orderRequests, hasLength(2));
    expect(find.text('PO-1'), findsNothing);
    expect(find.text('PO-2'), findsOneWidget);
    expect(f.countReads, counts + 1);
  });

  testWidgets('a failed refresh keeps the rows and says why', (tester) async {
    final f = OrdersFixture();
    f.http
      ..enqueue(ordersPage([_order(1)]))
      ..enqueue(orderFailure('Still down'));
    await f.open(tester, _list);
    await tester.pumpAndSettle();
    await _pullToRefresh(tester);
    expect(find.text('PO-1'), findsOneWidget);
    expect(f.app.toaster.messages, ['error: $serviceUnavailableKey']);
  });

  testWidgets('the copy button copies the order number', (tester) async {
    final copied = recordClipboard(tester);
    final f = OrdersFixture();
    f.http.enqueue(ordersPage([_order(1)]));
    await f.open(tester, _list);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Copy order number'));
    await tester.pumpAndSettle();
    expect(copied, ['PO-1']);
    expect(f.app.toaster.messages, [
      'success: Successfully copied to clipboard',
    ]);
    // The card was not opened.
    expect(find.byType(PurchaseOrderDetailPage), findsNothing);
  });

  testWidgets('Order Total expands to the bill breakdown and folds again', (
    tester,
  ) async {
    final f = OrdersFixture();
    f.http.enqueue(ordersPage([_order(1)]));
    await f.open(tester, _list);
    await tester.pumpAndSettle();
    expect(find.text('Total price'), findsNothing);

    await tester.tap(find.text('Order Total:'));
    await tester.pumpAndSettle();
    expect(find.text('Total price'), findsOneWidget);
    expect(find.text('USD 91.20'), findsOneWidget);
    expect(find.text('Freight (Warehouse)'), findsOneWidget);
    expect(find.text('USD 8.00'), findsOneWidget);
    expect(find.text('Value-added Fees'), findsOneWidget);
    expect(find.text('USD 7.16'), findsOneWidget);

    await tester.tap(find.text('Order Total:'));
    await tester.pumpAndSettle();
    expect(find.text('Total price'), findsNothing);
  });

  testWidgets('a bill-less order has nothing to expand', (tester) async {
    final f = OrdersFixture();
    f.http.enqueue(ordersPage([_order(1, bill: false)]));
    await f.open(tester, _list);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Order Total:'));
    await tester.pumpAndSettle();
    expect(find.text('Total price'), findsNothing);
  });

  testWidgets('Pay now only for awaiting payment with an issued bill', (
    tester,
  ) async {
    final f = OrdersFixture();
    f.http.enqueue(
      ordersPage([
        _order(1),
        _order(2, billStatus: 'paid'),
        _order(3, stage: 'buying'),
        _order(4, bill: false),
      ]),
    );
    await f.open(tester, _list);
    await tester.pumpAndSettle();
    expect(find.text('Pay now'), findsOneWidget);
    expect(find.text('Order details', skipOffstage: false), findsNWidgets(4));
  });

  testWidgets('Pay now opens the cashier and the list refreshes on return', (
    tester,
  ) async {
    final f = OrdersFixture();
    f.http
      ..enqueue(ordersPage([_order(1)]))
      ..enqueue(ordersPage([_order(1, billStatus: 'paid')]));
    await f.open(tester, _list);
    await tester.pumpAndSettle();
    final counts = f.countReads;

    await tester.tap(find.text('Pay now'));
    await tester.pumpAndSettle();
    expect(find.byType(PurchasePaymentPage), findsOneWidget);
    expect(f.payments.orderReads, ['order-1']);
    expect(f.orderRequests, hasLength(1));

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(PurchaseOrdersPage), findsOneWidget);
    expect(f.orderRequests, hasLength(2));
    expect(f.countReads, counts + 1);
    expect(find.text('Pay now'), findsNothing);
    expect(find.text('Paid'), findsOneWidget);
  });

  testWidgets('Order details and the card open the order', (tester) async {
    final f = OrdersFixture();
    f.http
      ..enqueue(ordersPage([_order(1)]))
      ..enqueue(orderReply(_order(1)))
      ..enqueue(orderReply(_order(1)));
    await f.open(tester, _list);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Order details'));
    await tester.pumpAndSettle();
    expect(find.byType(PurchaseOrderDetailPage), findsOneWidget);
    expect(f.http.last.path, '/api/purchase-orders/order-1');

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(PurchaseOrdersPage), findsOneWidget);

    await tester.tap(find.text('Product 1'));
    await tester.pumpAndSettle();
    // An item opens its product, not the order.
    expect(find.byType(PurchaseOrderDetailPage), findsNothing);
  });

  testWidgets('a guest is sent to sign in and returns to the list', (
    tester,
  ) async {
    final f = OrdersFixture(token: null);
    await f.open(tester, '$_list?status=stocked');
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(
      tester.widget<LoginPage>(find.byType(LoginPage)).from,
      '$_list?status=stocked',
    );
    expect(f.orderRequests, isEmpty);
  });

  test('the detail route carries the internal id', () {
    expect(const PurchaseOrderDetailRoute(id: 'a b').location, '$_list/a%20b');
    expect(PurchaseOrderTab.values, hasLength(5));
  });
}
