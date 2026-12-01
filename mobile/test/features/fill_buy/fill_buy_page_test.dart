import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/app/router.dart';
import 'package:jiyun_app_client/core/session/session_provider.dart';
import 'package:jiyun_app_client/features/auth/login_page.dart';
import 'package:jiyun_app_client/features/cart/cart_badge_provider.dart';
import 'package:jiyun_app_client/features/checkout/checkout_page.dart';
import 'package:jiyun_app_client/features/checkout/data/checkout_draft.dart';
import 'package:jiyun_app_client/features/checkout/data/checkout_repository.dart';
import 'package:jiyun_app_client/features/checkout/widgets/checkout_footer.dart';
import 'package:jiyun_app_client/features/fill_buy/data/fill_buy_repository.dart';
import 'package:jiyun_app_client/features/fill_buy/fill_buy_page.dart';
import 'package:jiyun_app_client/features/payment/data/purchase_payment_repository.dart';
import 'package:jiyun_app_client/features/payment/purchase_payment_page.dart';
import 'package:jiyun_app_client/features/search/data/search_image.dart';

import '../checkout/checkout_test_support.dart';
import '../home/home_test_support.dart';
import '../payment/payment_test_support.dart';
import '../search/search_test_support.dart';
import 'fill_buy_test_support.dart';

class _Ctx {
  _Ctx(this.f, this.repo, this.checkout, this.cartCounts);
  final HomeFixture f;
  final FakeFillBuyRepository repo;
  final FakeCheckoutRepository checkout;
  final List<int> cartCounts;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<_Ctx> _open(
  WidgetTester tester, {
  String? token = 'tok',
  String route = '/fill-and-buy',
  Future<String?> Function()? pick,
  FakeCompressor? compressor,
}) async {
  usePhoneSurface(tester);
  tester.view.physicalSize = const Size(390, 2600);
  tester.platformDispatcher.defaultRouteNameTestValue = route;
  addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
  final repo = FakeFillBuyRepository();
  final checkout = FakeCheckoutRepository();
  final counts = <int>[];
  final f = HomeFixture(
    token: token,
    cartCountLoader: () async {
      counts.add(counts.length);
      return counts.length;
    },
    extraOverrides: [
      fillBuyRepositoryProvider.overrideWithValue(repo),
      checkoutRepositoryProvider.overrideWithValue(checkout),
      purchasePaymentRepositoryProvider.overrideWithValue(
        FakePaymentRepository()..loadOrder = () async => testPaidOrder,
      ),
      fillBuyImagePickerProvider.overrideWithValue(
        pick ?? () async => '/tmp/photo.jpg',
      ),
      searchImageCompressorProvider.overrideWithValue(
        compressor ?? FakeCompressor(),
      ),
    ],
  );
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
  await tester.pumpWidget(await f.app());
  await _settle(tester);
  return _Ctx(f, repo, checkout, counts);
}

// TextFields in page order: link, name, seller, spec name, spec value, notes,
// price, shipping (one spec row).
const _link = 0, _name = 1, _seller = 2, _notes = 5, _price = 6, _ship = 7;

Future<void> _type(WidgetTester tester, int index, String text) async {
  await tester.enterText(find.byType(TextField).at(index), text);
  await tester.pump();
}

Future<void> _fill(WidgetTester tester, {String? link, String? ship}) async {
  await _type(tester, _link, link ?? 'https://item.jd.com/100012043978.html');
  await _type(tester, _name, 'Wireless earbuds');
  await _type(tester, _seller, 'JD Self-operated Store');
  await _type(tester, _price, '199.00');
  await _type(tester, _ship, ship ?? '8');
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).last);
  await _settle(tester);
}

Future<void> _agree(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel('I have read and accepted'));
  await tester.pump();
}

void main() {
  homeTestSetUp();

  group('render', () {
    testWidgets('empty form: steps, sections and a zero total', (tester) async {
      await _open(tester);
      expect(find.byType(FillBuyPage), findsOneWidget);
      expect(find.text('Fill&buy'), findsOneWidget);
      expect(find.text('How it works'), findsOneWidget);
      expect(find.text('5 steps'), findsNothing);
      for (final step in [
        'Submit Order',
        'Storage & Inspection',
        'Submit Parcel',
        'Pay International Shipping',
        'Wait for Delivery',
      ]) {
        expect(find.text(step), findsOneWidget, reason: step);
      }
      expect(find.text('PRODUCT DETAILS'), findsOneWidget);
      expect(find.text('FEE'), findsOneWidget);
      expect(find.text('Please select'), findsOneWidget);
      expect(find.text('CNY 0.00'), findsOneWidget);
      expect(find.text('Fee Statement'), findsOneWidget);
      expect(find.textContaining('We can only help you contact'), findsOne);
      expect(find.text('Add to Cart'), findsOneWidget);
      expect(find.text('Submit'), findsOneWidget);
    });

    testWidgets('filled form shows the total from price, quantity, shipping', (
      tester,
    ) async {
      await _open(tester);
      await _fill(tester);
      await tester.tap(find.bySemanticsLabel('Increase quantity'));
      await tester.pump();
      expect(find.text('CNY 406.00'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Decrease quantity'));
      await tester.tap(find.bySemanticsLabel('Decrease quantity'));
      await tester.pump();
      expect(find.text('CNY 207.00'), findsOneWidget);
    });
  });

  group('platform', () {
    for (final (link, label) in [
      ('https://item.jd.com/1.html', 'JD'),
      ('https://mobile.yangkeduo.com/goods.html?id=1', 'Pinduoduo'),
      ('https://www.pinduoduo.com/x', 'Pinduoduo'),
      ('https://m.dewu.com/a', 'Dewu (POIZON)'),
      ('https://www.poizon.com/a', 'Dewu (POIZON)'),
    ]) {
      testWidgets('$link is read from the link', (tester) async {
        await _open(tester);
        await _type(tester, _link, link);
        expect(find.text(label), findsOneWidget);
        expect(find.text('· from the link'), findsOneWidget);
        expect(find.text('Please select'), findsNothing);
      });
    }

    testWidgets('an unknown domain asks through the picker sheet', (
      tester,
    ) async {
      await _open(tester);
      await _type(tester, _link, 'https://m.example-shop.cn/item/88231');
      expect(find.text('· from the link'), findsNothing);
      await _tap(tester, 'Please select');
      expect(find.text('Platform'), findsWidgets);
      for (final label in ['JD', 'Pinduoduo', 'Dewu (POIZON)']) {
        expect(find.text(label), findsOneWidget);
      }
      await _tap(tester, 'Pinduoduo');
      expect(find.text('Pinduoduo'), findsOneWidget);
      expect(find.text('Please select'), findsNothing);
      // Editing the link forgets the pick, as on the site.
      await _type(tester, _link, 'https://m.example-shop.cn/item/1');
      expect(find.text('Please select'), findsOneWidget);
    });
  });

  group('validation (the site\'s order)', () {
    testWidgets('each message in turn; nothing is sent', (tester) async {
      final c = await _open(tester);
      Future<String> toast() async {
        await tester.tap(find.text('Add to Cart'));
        await tester.pump();
        return c.f.toaster.messages.removeLast();
      }

      expect(await toast(), 'error: Please enter the product link');
      await _type(tester, _link, 'http://item.jd.com/1');
      expect(await toast(), 'error: Enter a valid HTTPS product link');
      await _type(tester, _link, 'https://m.example-shop.cn/1');
      expect(await toast(), 'error: Please select the product platform');
      await _type(tester, _link, 'https://item.jd.com/1');
      expect(await toast(), 'error: Please enter the product name');
      await _type(tester, _name, 'Earbuds');
      expect(await toast(), 'error: Please enter the seller name');
      await _type(tester, _seller, 'Store');
      expect(await toast(), 'error: Please enter a valid unit price');
      await _type(tester, _price, '0');
      expect(await toast(), 'error: Please enter a valid unit price');
      await _type(tester, _price, '10.5');
      await _type(tester, _ship, '1.234');
      expect(
        await toast(),
        'error: Please enter a valid domestic shipping amount',
      );
      await _type(tester, _ship, '');
      await tester.tap(find.text('Add to Cart'));
      await _settle(tester);
      expect(c.repo.carts, hasLength(1));
      expect(c.repo.carts.single.domesticShippingCents, 0);
    });

    testWidgets('the agreement gates Submit only, with a shake and a toast', (
      tester,
    ) async {
      final c = await _open(tester);
      await _fill(tester);
      await tester.tap(find.text('Submit'));
      await tester.pump();
      expect(c.f.toaster.messages, ['error: Please agree to the terms']);
      expect(find.byType(CheckoutPage), findsNothing);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(CheckoutPage), findsNothing);
      // Add to Cart does not ask for it.
      await tester.tap(find.text('Add to Cart'));
      await _settle(tester);
      expect(c.repo.carts, hasLength(1));
      expect(c.f.toaster.messages.last, 'success: Added to cart');
    });

    testWidgets('specifications over 500 characters are refused', (
      tester,
    ) async {
      final c = await _open(tester);
      await _fill(tester);
      await _type(tester, 3, 'k' * 250);
      await _type(tester, 4, 'v' * 260);
      await tester.tap(find.text('Add to Cart'));
      await tester.pump();
      expect(c.f.toaster.messages, [
        'error: Specifications must be 500 characters or fewer',
      ]);
      expect(c.repo.carts, isEmpty);
    });
  });

  group('specifications', () {
    testWidgets('rows are added, deleted and joined as "k: v; …"', (
      tester,
    ) async {
      final c = await _open(tester);
      await _fill(tester);
      await _type(tester, 3, 'color');
      await _type(tester, 4, 'white');
      await tester.tap(find.text('Add specification'));
      await tester.pump();
      expect(find.byType(TextField), findsNWidgets(10));
      await tester.enterText(find.byType(TextField).at(5), 'size');
      await tester.enterText(find.byType(TextField).at(6), 'M');
      await tester.tap(find.bySemanticsLabel('delete').first);
      await tester.pump();
      expect(find.byType(TextField), findsNWidgets(8));
      await tester.tap(find.text('Add to Cart'));
      await _settle(tester);
      expect(c.repo.carts.single.items.single.specification, 'size: M');
    });

    testWidgets('no text sends "—"; the last row is cleared, not removed', (
      tester,
    ) async {
      final c = await _open(tester);
      await _fill(tester);
      await _type(tester, 3, 'color');
      await tester.tap(find.bySemanticsLabel('delete'));
      await tester.pump();
      expect(find.byType(TextField), findsNWidgets(8));
      await tester.tap(find.text('Add to Cart'));
      await _settle(tester);
      expect(c.repo.carts.single.items.single.specification, '—');
    });
  });

  group('product image', () {
    testWidgets('uploads, shows a thumbnail and can be removed', (
      tester,
    ) async {
      final c = await _open(tester);
      await _fill(tester);
      await tester.tap(find.bySemanticsLabel('Add photo'));
      await _settle(tester);
      expect(c.repo.uploads, hasLength(1));
      expect(c.f.toaster.messages, ['success: Upload successful']);
      expect(find.bySemanticsLabel('Remove image'), findsOneWidget);
      await tester.tap(find.text('Add to Cart'));
      await _settle(tester);
      expect(
        c.repo.carts.single.items.single.imageUrl,
        'https://shop.example/api/uploads/images/'
        '20261127T140000000Z_12345678-1234-4234-8234-000000000001.jpg',
      );
      await tester.tap(find.bySemanticsLabel('Remove image'));
      await tester.pump();
      expect(find.bySemanticsLabel('Add photo'), findsOneWidget);
      await tester.tap(find.text('Add to Cart'));
      await _settle(tester);
      expect(c.repo.carts.last.items.single.imageUrl, isNull);
    });

    testWidgets('a failed upload toasts and leaves the slot empty', (
      tester,
    ) async {
      final c = await _open(tester);
      c.repo.uploadError = const NetworkFailure();
      await tester.tap(find.bySemanticsLabel('Add photo'));
      await _settle(tester);
      expect(c.f.toaster.messages, ['error: Upload failed']);
      expect(find.bySemanticsLabel('Add photo'), findsOneWidget);
    });

    testWidgets('a cancelled pick uploads nothing', (tester) async {
      final c = await _open(tester, pick: () async => null);
      await tester.tap(find.bySemanticsLabel('Add photo'));
      await _settle(tester);
      expect(c.repo.uploads, isEmpty);
      expect(c.f.toaster.messages, isEmpty);
    });
  });

  group('Add to Cart', () {
    testWidgets('sends the form, toasts and refreshes the cart', (
      tester,
    ) async {
      final c = await _open(tester);
      await _fill(tester);
      await _type(tester, _notes, '  gift wrap ');
      await c.f.container.read(cartItemCountProvider.future);
      final loadsBefore = c.cartCounts.length;
      await tester.tap(find.text('Add to Cart'));
      await _settle(tester);
      final form = c.repo.carts.single;
      expect(form.sourcePlatform, 'jd');
      expect(form.sellerName, 'JD Self-operated Store');
      expect(form.domesticShippingCents, 800);
      expect(form.remark, 'gift wrap');
      final item = form.items.single;
      expect(item.productUrl, 'https://item.jd.com/100012043978.html');
      expect(item.name, 'Wireless earbuds');
      expect(item.unitPriceCents, 19900);
      expect(item.quantity, 1);
      expect(item.specification, '—');
      expect(c.f.toaster.messages, ['success: Added to cart']);
      await c.f.container.read(cartItemCountProvider.future);
      expect(c.cartCounts.length, greaterThan(loadsBefore));
    });

    testWidgets('a retry of the same body keeps its idempotency ID', (
      tester,
    ) async {
      final c = await _open(tester);
      await _fill(tester);
      c.repo.cartError = const ServerFailure(
        statusCode: 500,
        code: 'X',
        serverMessage: 'Cart is busy',
      );
      await tester.tap(find.text('Add to Cart'));
      await _settle(tester);
      expect(c.f.toaster.messages, ['error: $serviceUnavailableKey']);
      c.repo.cartError = null;
      await tester.tap(find.text('Add to Cart'));
      await _settle(tester);
      expect(c.repo.carts, hasLength(2));
      expect(c.repo.carts[1].id, c.repo.carts[0].id);
      // A changed body is a new action.
      await _type(tester, _name, 'Another');
      await tester.tap(find.text('Add to Cart'));
      await _settle(tester);
      expect(c.repo.carts[2].id, isNot(c.repo.carts[0].id));
      // A success clears the attempt: the same body again is new.
      await tester.tap(find.text('Add to Cart'));
      await _settle(tester);
      expect(c.repo.carts[3].id, isNot(c.repo.carts[2].id));
    });

    testWidgets('a business rejection without a message uses the site text', (
      tester,
    ) async {
      final c = await _open(tester);
      await _fill(tester);
      c.repo.cartError = const ServerFailure(statusCode: 422, code: 'X');
      await tester.tap(find.text('Add to Cart'));
      await _settle(tester);
      expect(c.f.toaster.messages, [
        'error: Failed to add to cart. Please try again',
      ]);
    });

    testWidgets('a second tap while busy sends nothing', (tester) async {
      final c = await _open(tester);
      await _fill(tester);
      c.repo.gate = Completer<void>();
      await tester.tap(find.text('Add to Cart'));
      await tester.pump();
      // Both buttons are disabled while the request is open.
      await tester.tap(find.text('Submit'), warnIfMissed: false);
      await tester.pump();
      expect(c.repo.carts, hasLength(1));
      expect(find.byType(CheckoutPage), findsNothing);
      c.repo.gate!.complete();
      await _settle(tester);
      expect(c.f.toaster.messages, ['success: Added to cart']);
    });
  });

  group('signed out', () {
    testWidgets('guests open the form; Add to Cart and Submit go to sign in', (
      tester,
    ) async {
      final c = await _open(tester, token: null);
      expect(find.byType(FillBuyPage), findsOneWidget);
      await _fill(tester);
      await tester.tap(find.text('Add to Cart'));
      await _settle(tester);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(
        tester.widget<LoginPage>(find.byType(LoginPage)).from,
        '/fill-and-buy',
      );
      expect(c.repo.carts, isEmpty);
    });

    testWidgets('a 401 from the server also goes to sign in', (tester) async {
      final c = await _open(tester);
      await _fill(tester);
      c.repo.cartError = const UnauthorizedFailure();
      // The auth interceptor ends the session on a 401.
      c.repo.onCart = () =>
          c.f.container.read(sessionProvider.notifier).signOut();
      await tester.tap(find.text('Add to Cart'));
      await _settle(tester);
      expect(find.byType(LoginPage), findsOneWidget);
    });
  });

  testWidgets('the notice flag toasts "Unable to recognize this product"', (
    tester,
  ) async {
    final c = await _open(
      tester,
      route: '/fill-and-buy?notice=unrecognized-product',
    );
    expect(c.f.toaster.messages, ['error: Unable to recognize this product']);
    // Other notices say nothing.
  });

  group('Submit → Checkout', () {
    testWidgets('opens the checkout with the manual entry, then Payment', (
      tester,
    ) async {
      final c = await _open(tester);
      await _fill(tester);
      await _type(tester, 3, 'color');
      await _type(tester, 4, 'white');
      await _type(tester, _notes, 'gift wrap');
      await _agree(tester);
      await tester.tap(find.text('Submit'));
      await _settle(tester);
      expect(find.byType(CheckoutPage), findsOneWidget);
      // The declared amounts in CNY, the seller as the shop, no service fee.
      expect(find.text('JD Self-operated Store'), findsOneWidget);
      expect(find.text('Wireless earbuds'), findsOneWidget);
      expect(find.text('color: white'), findsOneWidget);
      expect(find.text('CNY 207.00'), findsWidgets);
      expect(find.text('gift wrap'), findsOneWidget);
      expect(c.checkout.manualSubmissions, isEmpty);

      await tester.tap(
        find.bySemanticsLabel('I agree to the purchasing agent terms'),
      );
      await tester.pump();
      await tester.tap(
        find.descendant(
          of: find.byType(CheckoutFooter),
          matching: find.text('Submit Order'),
        ),
      );
      await _settle(tester);
      final form = c.checkout.manualSubmissions.single.manual!;
      expect(form.sourcePlatform, 'jd');
      expect(form.sellerName, 'JD Self-operated Store');
      expect(form.domesticShippingCents, 800);
      expect(form.remark, 'gift wrap');
      expect(form.items.single.remark, '');
      expect(form.items.single.specification, 'color: white');
      expect(form.items.single.unitPriceCents, 19900);
      expect(find.byType(PurchasePaymentPage), findsOneWidget);
      expect(
        tester
            .widget<PurchasePaymentPage>(find.byType(PurchasePaymentPage))
            .orderId,
        'manual-order',
      );
    });

    testWidgets('amounts show no service fee; notes carry text only', (
      tester,
    ) async {
      final c = await _open(tester);
      await _fill(tester);
      await _agree(tester);
      await tester.tap(find.text('Submit'));
      await _settle(tester);
      await tester.tap(find.text('Order Amount'));
      await tester.pump();
      expect(find.text('CNY 199.00'), findsWidgets);
      expect(find.text('CNY 8.00'), findsOneWidget);
      expect(find.text('—'), findsWidgets);
      await tester.tap(find.text('Product Notes'));
      await _settle(tester);
      expect(find.bySemanticsLabel('Add photo'), findsNothing);
      expect(find.text('Up to 5 photos per item, 20 per order.'), findsNothing);
      await tester.enterText(find.byType(TextField).last, 'Black please');
      await tester.tap(find.text('Confirm'));
      await _settle(tester);
      expect(
        c.f.container
            .read(checkoutDraftStoreProvider)!
            .manual!
            .items
            .single
            .remark,
        'Black please',
      );
    });

    testWidgets('the same form keeps its ID, a changed one gets a new one', (
      tester,
    ) async {
      final c = await _open(tester);
      await _fill(tester);
      await _agree(tester);
      await tester.tap(find.text('Submit'));
      await _settle(tester);
      final first = c.f.container.read(checkoutDraftStoreProvider)!;
      expect(first.manual, isNotNull);
      expect(first.id, first.manual!.id);
      c.f.container.read(routerProvider).pop();
      await _settle(tester);
      await tester.tap(find.text('Submit'));
      await _settle(tester);
      expect(c.f.container.read(checkoutDraftStoreProvider), same(first));
      c.f.container.read(routerProvider).pop();
      await _settle(tester);
      await _type(tester, _name, 'Another');
      await tester.tap(find.text('Submit'));
      await _settle(tester);
      final changed = c.f.container.read(checkoutDraftStoreProvider)!;
      expect(changed.id, isNot(first.id));
    });
  });
}
