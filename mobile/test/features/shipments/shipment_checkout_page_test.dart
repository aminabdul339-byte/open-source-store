import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/me/data/me_summary.dart';
import 'package:jiyun_app_client/app/router.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/features/forwarding/forwarding_page.dart';
import 'package:jiyun_app_client/features/me/widgets/top_up_sheet.dart';
import 'package:jiyun_app_client/features/shipments/data/shipment_models.dart';
import 'package:jiyun_app_client/features/shipments/shipment_checkout_page.dart';
import 'package:jiyun_app_client/features/shipments/shipment_detail_page.dart';
import 'package:jiyun_app_client/features/shipments/widgets/shipment_pay_widgets.dart';
import 'package:jiyun_app_client/features/wallet/top_up/top_up_method_page.dart';
import 'package:jiyun_app_client/shared/widgets/error_state.dart';
import 'package:jiyun_app_client/shared/widgets/payment_skeleton.dart';

import '../home/home_test_support.dart';
import 'shipments_test_support.dart';

const _id = 'checkout-1';

Future<ShipmentsFixture> _open(
  WidgetTester tester,
  FakeShipmentsRepository repository, {
  String location = '/member-center/shipments/checkout/$_id',
}) async {
  final f = ShipmentsFixture(repository, location: location);
  await f.open(tester);
  return f;
}

Future<void> _balance(WidgetTester tester) async {
  await tester.tap(find.text('Balance USD 30.00'));
  await tester.pump();
}

Future<void> _stripe(WidgetTester tester) async {
  await tester.tap(find.text('Stripe'));
  await tester.pump();
  await tester.tap(find.text('Confirm Payment'));
  await settle(tester);
}

Future<void> _returnFromBrowser(WidgetTester tester) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await settle(tester);
}

Future<void> _tick(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 2));
  await tester.pump(const Duration(milliseconds: 100));
}

Future<ShipmentCheckout> _rich() async => testCheckout(balance: 12050);

void main() {
  homeTestSetUp();

  testWidgets('loading skeleton, then the amount and both methods', (
    tester,
  ) async {
    final pending = Completer<ShipmentCheckout>();
    final repository = FakeShipmentsRepository()
      ..checkoutLoader = () => pending.future;
    tester.view.padding = const FakeViewPadding(bottom: 34);
    addTearDown(tester.view.resetPadding);
    await _open(tester, repository);
    expect(find.byType(ShipmentCheckoutPage), findsOneWidget);
    expect(find.text('Pay shipping'), findsOneWidget);
    final skeleton = find.byType(PaymentSkeleton);
    expect(skeleton, findsOneWidget);
    expect(find.byType(ShipmentPayFooter), findsNothing);
    expect(find.text('Confirm Payment'), findsNothing);
    expect(
      tester.getBottomLeft(skeleton).dy,
      tester.view.physicalSize.height - 34,
    );
    expect(repository.optionReads, 0);

    pending.complete(testCheckout());
    await settle(tester);
    expect(find.text('USD 48.60'), findsNWidgets(2));
    expect(find.text('Order Number:'), findsOneWidget);
    expect(find.text('SHP-20261122-0087'), findsOneWidget);
    expect(find.text('Order Amount:'), findsOneWidget);
    expect(find.text('Pay with Balance'), findsOneWidget);
    expect(find.text('Online Payment'), findsOneWidget);
    expect(find.text('Balance USD 30.00'), findsOneWidget);
    final red = tester.widget<Text>(
      find.text('Your wallet balance is USD 18.60 short'),
    );
    expect(red.style!.color, const Color(0xFFCF1322));
    expect(find.text('Stripe'), findsOneWidget);
    expect(skeleton, findsNothing);
    expect(find.byType(ShipmentPayFooter), findsOneWidget);
    expect(find.text('Confirm Payment'), findsOneWidget);
  });

  testWidgets('Stripe is hidden when disabled', (tester) async {
    final repository = FakeShipmentsRepository()..stripeAvailable = false;
    await _open(tester, repository);
    expect(find.text('Stripe'), findsNothing);
    expect(find.text('Online Payment'), findsNothing);
  });

  testWidgets('not found, and a read failure that retries', (tester) async {
    final repository = FakeShipmentsRepository()
      ..checkoutLoader = () async => throw const ServerFailure(
        statusCode: 404,
        code: 'NOT_FOUND',
        serverMessage: 'Checkout not found.',
      );
    await _open(tester, repository);
    expect(find.text('Order not found.'), findsOneWidget);
    expect(find.byType(ShipmentPayFooter), findsNothing);
    expect(find.text('Confirm Payment'), findsNothing);
  });

  testWidgets('a failed read shows the message and Try again', (tester) async {
    final repository = FakeShipmentsRepository()
      ..checkoutLoader = () async => throw const ServerFailure(
        statusCode: 503,
        code: 'UNAVAILABLE',
        serverMessage: 'Retry later',
      );
    await _open(tester, repository);
    expect(find.byType(ErrorState), findsOneWidget);
    expect(find.text(serviceUnavailableKey), findsOneWidget);
    expect(find.byType(ShipmentPayFooter), findsNothing);
    repository.checkoutLoader = null;
    await tester.tap(find.text('Try again'));
    await settle(tester);
    expect(find.text('Confirm Payment'), findsOneWidget);
  });

  testWidgets('no method and a short balance only toast', (tester) async {
    final repository = FakeShipmentsRepository();
    final f = await _open(tester, repository);
    await tester.tap(find.text('Confirm Payment'));
    await settle(tester);
    expect(f.fixture.toaster.messages, [
      'error: Please select a payment method',
    ]);

    await _balance(tester);
    await tester.tap(find.text('Confirm Payment'));
    await settle(tester);
    expect(
      f.fixture.toaster.messages.last,
      'error: Your wallet balance is USD 18.60 short',
    );
    expect(repository.walletPayments, isEmpty);
    expect(repository.stripeStarts, isEmpty);
  });

  testWidgets(
    'Top Up is prefilled with the shortfall and opens the top-up flow',
    (tester) async {
      final repository = FakeShipmentsRepository();
      await _open(tester, repository);
      await tester.tap(find.text('Top Up'));
      await settle(tester);
      expect(find.byType(TopUpSheet), findsOneWidget);
      expect(
        find.text('Still needed for this order: USD 18.60'),
        findsOneWidget,
      );
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, '18.60');
      await tester.tap(find.text('Recharge'));
      await settle(tester);
      final page = tester.widget<TopUpMethodPage>(find.byType(TopUpMethodPage));
      expect(page.amount, '18.6');
      expect(page.checkout, _id);
      expect(page.purchase, isNull);
    },
  );

  testWidgets(
    'leaving the top-up flow returns to the checkout and reads it again',
    (tester) async {
      final repository = FakeShipmentsRepository();
      final f = await _open(tester, repository);
      await tester.tap(find.text('Top Up'));
      await settle(tester);
      await tester.tap(find.text('Recharge'));
      await settle(tester);
      expect(find.byType(TopUpMethodPage), findsOneWidget);
      final reads = repository.checkoutReads.length;

      f.fixture.container.read(routerProvider).pop(true);
      await settle(tester);
      expect(find.byType(TopUpMethodPage), findsNothing);
      expect(find.byType(ShipmentCheckoutPage), findsOneWidget);
      expect(repository.checkoutReads.length, greaterThan(reads));
    },
  );

  testWidgets('a top-up opened by link goes back to the checkout', (
    tester,
  ) async {
    final repository = FakeShipmentsRepository();
    await _open(
      tester,
      repository,
      location: const TopUpMethodRoute(amount: '5', checkout: _id).location,
    );
    expect(find.byType(TopUpMethodPage), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Back'));
    await settle(tester);
    expect(find.byType(ShipmentCheckoutPage), findsOneWidget);
    expect(find.byType(TopUpMethodPage), findsNothing);
  });

  testWidgets('wallet payment is sent once, then leaves for the parcel list', (
    tester,
  ) async {
    final pending = Completer<ShipmentCheckout>();
    final repository = FakeShipmentsRepository()
      ..checkoutLoader = _rich
      ..payer = (_) => pending.future;
    final f = await _open(tester, repository);
    final container = f.fixture.container;
    final walletSub = container.listen(meWalletProvider, (_, _) {});
    final navSub = container.listen(meNavCountsProvider, (_, _) {});
    addTearDown(walletSub.close);
    addTearDown(navSub.close);
    await settle(tester);
    final reads = (f.walletReads, f.navReads);

    await tester.tap(find.text('Balance USD 120.50'));
    await tester.pump();
    final confirm = tester.getCenter(find.text('Confirm Payment'));
    await tester.tapAt(confirm);
    await tester.pump();
    await tester.tapAt(confirm);
    await settle(tester);
    expect(repository.walletPayments, hasLength(1));
    expect(repository.walletPayments.single.id, _id);
    expect(repository.walletPayments.single.key, isNotEmpty);

    pending.complete(testCheckout(status: 'PAID', balance: 7190));
    await settle(tester);
    expect(f.fixture.toaster.messages, ['success: Payment successful']);
    expect(find.byType(ShipmentCheckoutPage), findsNothing);
    expect(find.byType(ForwardingPage), findsOneWidget);
    expect(f.walletReads, greaterThan(reads.$1));
    expect(f.navReads, greaterThan(reads.$2));

    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(ShipmentCheckoutPage), findsNothing);
  });

  testWidgets('a lost wallet response re-reads and the retry reuses the key', (
    tester,
  ) async {
    var payments = 0;
    final repository = FakeShipmentsRepository()
      ..checkoutLoader = _rich
      ..payer = (_) async {
        payments++;
        if (payments == 1) throw const TimeoutFailure();
        return testCheckout(status: 'PAID', balance: 7190);
      };
    final f = await _open(tester, repository);
    await tester.tap(find.text('Balance USD 120.50'));
    await tester.pump();
    await tester.tap(find.text('Confirm Payment'));
    await settle(tester);
    expect(f.fixture.toaster.messages, [
      'error: The request timed out, please try again',
    ]);
    // The checkout was read again before another confirmation.
    expect(repository.checkoutReads, hasLength(2));
    expect(find.byType(ShipmentCheckoutPage), findsOneWidget);

    await tester.tap(find.text('Balance USD 120.50'));
    await tester.pump();
    await tester.tap(find.text('Confirm Payment'));
    await settle(tester);
    expect(repository.walletPayments, hasLength(2));
    expect(repository.walletPayments[1].key, repository.walletPayments[0].key);
    expect(find.byType(ForwardingPage), findsOneWidget);
  });

  testWidgets('a debit whose response was lost is found paid on the re-read', (
    tester,
  ) async {
    var reads = 0;
    final repository = FakeShipmentsRepository()
      ..checkoutLoader = () async {
        reads++;
        return reads == 1
            ? testCheckout(balance: 12050)
            : testCheckout(status: 'PAID', balance: 7190);
      }
      ..payer = (_) async => throw const NetworkFailure();
    final f = await _open(tester, repository);
    await tester.tap(find.text('Balance USD 120.50'));
    await tester.pump();
    await tester.tap(find.text('Confirm Payment'));
    await settle(tester);
    expect(repository.walletPayments, hasLength(1));
    expect(find.byType(ForwardingPage), findsOneWidget);
    expect(f.fixture.toaster.messages.last, 'success: Payment successful');
  });

  testWidgets(
    'Stripe opens the card page, then polls until the checkout is paid',
    (tester) async {
      var reads = 0;
      final repository = FakeShipmentsRepository()
        ..checkoutLoader = () async {
          reads++;
          return reads >= 4
              ? testCheckout(status: 'PAID', balance: 3000)
              : testCheckout();
        };
      final f = await _open(tester, repository);
      await _stripe(tester);
      expect(repository.stripeStarts, [_id]);
      expect(f.browserUrls.single.host, 'checkout.stripe.com');
      expect(find.text('Processing'), findsOneWidget);
      // Reading starts only after the customer is back in the app.
      expect(reads, 1);

      await _returnFromBrowser(tester);
      expect(reads, 2);
      await _tick(tester);
      expect(reads, 3);
      expect(find.byType(ForwardingPage), findsNothing);
      await _tick(tester);
      await settle(tester);
      expect(find.byType(ForwardingPage), findsOneWidget);
      expect(f.fixture.toaster.messages, ['success: Payment successful']);
    },
  );

  testWidgets('a card payment that never confirms asks to try again', (
    tester,
  ) async {
    final repository = FakeShipmentsRepository();
    await _open(tester, repository);
    await _stripe(tester);
    await _returnFromBrowser(tester);
    for (var i = 0; i < 15; i++) {
      await _tick(tester);
    }
    expect(find.text('Card payment is awaiting confirmation'), findsOneWidget);
    final reads = repository.checkoutReads.length;
    await tester.tap(find.text('Try again'));
    await settle(tester);
    expect(repository.checkoutReads.length, greaterThan(reads));
    expect(find.text('Processing'), findsOneWidget);
  });

  testWidgets('a checkout that closes during the card payment is a failure', (
    tester,
  ) async {
    var reads = 0;
    final repository = FakeShipmentsRepository()
      ..checkoutLoader = () async {
        reads++;
        return reads >= 2 ? testCheckout(status: 'EXPIRED') : testCheckout();
      };
    final f = await _open(tester, repository);
    await _stripe(tester);
    await _returnFromBrowser(tester);
    expect(f.fixture.toaster.messages, ['error: Payment failed']);
    expect(find.text('Checkout expired'), findsOneWidget);
    expect(find.byType(ShipmentPayFooter), findsNothing);
    expect(find.text('Confirm Payment'), findsNothing);
  });

  testWidgets('a server refusal to start Stripe is a toast', (tester) async {
    final repository = FakeShipmentsRepository()
      ..stripeStarter = () async => throw const ServerFailure(
        statusCode: 409,
        code: 'CHECKOUT_CLOSED',
        serverMessage: 'This checkout is no longer payable.',
      );
    final f = await _open(tester, repository);
    await _stripe(tester);
    expect(f.fixture.toaster.messages, [
      'error: This checkout is no longer payable.',
    ]);
    expect(f.browserUrls, isEmpty);
  });

  testWidgets('an unsafe Stripe URL is not opened', (tester) async {
    final repository = FakeShipmentsRepository()
      ..stripeStarter = () async => 'http://evil.example/pay';
    final f = await _open(tester, repository);
    await _stripe(tester);
    expect(f.fixture.toaster.messages, ['error: Payment failed']);
    expect(f.browserUrls, isEmpty);
  });

  testWidgets('an expired checkout is refused before paying', (tester) async {
    final repository = FakeShipmentsRepository()
      ..checkoutLoader = () async => testCheckout(
        balance: 12050,
        expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
      );
    final f = await _open(tester, repository);
    await tester.tap(find.text('Balance USD 120.50'));
    await tester.pump();
    await tester.tap(find.text('Confirm Payment'));
    await settle(tester);
    expect(f.fixture.toaster.messages, ['error: Checkout expired']);
    expect(repository.walletPayments, isEmpty);
    expect(repository.checkoutReads, hasLength(2));
  });

  testWidgets('an already paid checkout offers View Order and no methods', (
    tester,
  ) async {
    final repository = FakeShipmentsRepository()
      ..checkoutLoader = () async => testCheckout(status: 'PAID');
    await _open(tester, repository);
    expect(find.text('Payment successful'), findsOneWidget);
    expect(find.text('Confirm Payment'), findsNothing);
    expect(find.text('Pay with Balance'), findsNothing);
    expect(repository.optionReads, 0);
    await tester.tap(find.text('View Order'));
    await settle(tester);
    expect(find.byType(ShipmentDetailPage), findsOneWidget);
  });

  testWidgets('Back is blocked while a payment is being sent', (tester) async {
    final pending = Completer<ShipmentCheckout>();
    final repository = FakeShipmentsRepository()
      ..checkoutLoader = _rich
      ..payer = (_) => pending.future;
    await _open(tester, repository);
    await tester.tap(find.text('Balance USD 120.50'));
    await tester.pump();
    await tester.tap(find.text('Confirm Payment'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Back'));
    await settle(tester);
    expect(find.byType(ShipmentCheckoutPage), findsOneWidget);
    pending.complete(testCheckout(status: 'PAID'));
    await settle(tester);
  });
}
