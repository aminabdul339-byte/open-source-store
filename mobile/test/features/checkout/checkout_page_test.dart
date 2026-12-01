import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/router.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/core/api/dio_provider.dart';
import 'package:jiyun_app_client/features/agreements/agreement_page.dart';
import 'package:jiyun_app_client/features/cart/cart_page.dart';
import 'package:jiyun_app_client/features/cart/data/cart_repository.dart';
import 'package:jiyun_app_client/features/cart/widgets/cart_shop_card.dart';
import 'package:jiyun_app_client/features/checkout/checkout_page.dart';
import 'package:jiyun_app_client/features/checkout/data/checkout_draft.dart';
import 'package:jiyun_app_client/features/checkout/data/checkout_repository.dart';
import 'package:jiyun_app_client/features/checkout/widgets/checkout_footer.dart';
import 'package:jiyun_app_client/features/checkout/widgets/checkout_shop_card.dart';
import 'package:jiyun_app_client/features/checkout/widgets/product_remark_sheet.dart';
import 'package:jiyun_app_client/features/payment/purchase_payment_page.dart';
import 'package:jiyun_app_client/features/payment/data/purchase_payment_repository.dart';
import 'package:jiyun_app_client/features/purchase_orders/purchase_orders_page.dart';
import 'package:jiyun_app_client/features/search/data/search_image.dart';
import 'package:jiyun_app_client/shared/widgets/error_state.dart';

import '../../support/fake_adapter.dart';
import '../cart/cart_test_support.dart';
import '../home/home_test_support.dart';
import '../payment/payment_test_support.dart';
import '../purchase_orders/purchase_order_test_support.dart' show ordersPage;
import '../search/search_test_support.dart';
import 'checkout_test_support.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<HomeFixture> _open(
  WidgetTester tester,
  FakeCheckoutRepository repository, {
  CheckoutDraft? draft,
  FakeCartRepository? cart,
  Future<int> Function()? cartCountLoader,
  Future<List<String>> Function()? pick,
}) async {
  startAtHome(tester);
  tester.platformDispatcher.defaultRouteNameTestValue = '/cart';
  final cartRepository = cart ?? FakeCartRepository([]);
  final f = HomeFixture(
    token: 'token',
    cartCountLoader: cartCountLoader,
    extraOverrides: [
      cartRepositoryProvider.overrideWithValue(cartRepository),
      checkoutRepositoryProvider.overrideWithValue(repository),
      purchasePaymentRepositoryProvider.overrideWithValue(
        FakePaymentRepository()..loadOrder = () async => testPaidOrder,
      ),
      if (pick != null) ...[
        checkoutPhotoPickerProvider.overrideWithValue(pick),
        searchImageCompressorProvider.overrideWithValue(FakeCompressor()),
      ],
    ],
  );
  final app = await f.app();
  await tester.pumpWidget(app);
  await _settle(tester);
  if (draft != null) {
    f.container.read(checkoutDraftStoreProvider.notifier).save(draft);
    unawaited(
      f.container
          .read(routerProvider)
          .push<void>(CheckoutRoute(draft: draft.id).location),
    );
  }
  return f;
}

Future<void> _agree(WidgetTester tester) async {
  await tester.tap(
    find.bySemanticsLabel('I agree to the purchasing agent terms'),
  );
  await tester.pump();
}

Future<void> _tapAgreementLink(WidgetTester tester, String label) async {
  final paragraph = tester.renderObject<RenderParagraph>(
    find.byWidgetPredicate(
      (widget) =>
          widget is RichText && widget.text.toPlainText().contains(label),
    ),
  );
  final start = paragraph.text.toPlainText().indexOf(label);
  final firstCharacter = paragraph
      .getBoxesForSelection(
        TextSelection(baseOffset: start, extentOffset: start + 1),
      )
      .single;
  await tester.tapAt(paragraph.localToGlobal(firstCharacter.toRect().center));
}

String _paymentId(WidgetTester tester) => tester
    .widget<PurchasePaymentPage>(find.byType(PurchasePaymentPage))
    .orderId;

void main() {
  homeTestSetUp();

  testWidgets(
    'Cart previews a standard line and each selected manual form only once',
    (tester) async {
      final repository = FakeCheckoutRepository();
      final cart = FakeCartRepository([
        standardGroup([standardEntry('standard', version: 4)]),
        manualGroup([
          manualEntry('manual', version: 7, quantities: [2, 3]),
        ]),
      ]);
      await _open(tester, repository, cart: cart);
      await tester.tap(find.text('Checkout (0)'));
      expect(repository.cartSelections, isEmpty);
      await tester.tap(find.text('All'));
      await tester.pump();
      await tester.tap(find.text('Checkout (6)'));
      await _settle(tester);
      final selection = repository.cartSelections.single;
      expect(selection.map((entry) => (entry.id, entry.version)), [
        ('standard', 4),
        ('manual', 7),
      ]);
      expect(find.byType(CheckoutPage), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Cart preview version conflict shows the server message and reloads',
    (tester) async {
      final repository = FakeCheckoutRepository()
        ..cartPreview = () async => throw const ServerFailure(
          statusCode: 409,
          code: 'CART_CHANGED',
          serverMessage: 'Refresh the cart first',
        );
      final cart = FakeCartRepository([
        standardGroup([standardEntry('standard')]),
      ]);
      final f = await _open(tester, repository, cart: cart);
      final initialLoads = cart.loads;
      await tester.tap(
        find.descendant(
          of: find.byType(CartShopCard),
          matching: find.byType(CartCheck),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Checkout (1)'));
      await _settle(tester);
      expect(f.toaster.messages, ['error: Refresh the cart first']);
      expect(cart.loads, greaterThan(initialLoads));
      expect(find.byType(CheckoutPage), findsNothing);
    },
  );

  testWidgets(
    'loading, server error, then retry shows quote and detailed amounts',
    (tester) async {
      final pending = Completer<List<String>?>();
      final repository = FakeCheckoutRepository()
        ..recovery = () => pending.future;
      final draft = checkoutDraft()..attempted = true;
      await _open(tester, repository, draft: draft);
      await _settle(tester);
      expect(find.byType(CheckoutSkeleton), findsOneWidget);
      expect(find.byType(CheckoutFooterSkeleton), findsOneWidget);

      pending.completeError(
        const ServerFailure(
          statusCode: 503,
          code: 'UNAVAILABLE',
          serverMessage: 'Please check the quote again',
        ),
      );
      await _settle(tester);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text(serviceUnavailableKey), findsOneWidget);

      repository.recovery = () async => null;
      await tester.tap(find.text('Try again'));
      await _settle(tester);
      expect(find.text('Fleet Runner Store'), findsOneWidget);
      expect(find.text('Quoted sneakers 1'), findsOneWidget);
      expect(find.text('USD 12.46'), findsOneWidget);
      expect(find.text('USD 28.91'), findsNWidgets(2));
      expect(find.text('Total Product Price'), findsNothing);
      await tester.tap(find.text('Order Amount'));
      await _settle(tester);
      expect(find.text('Total Product Price'), findsOneWidget);
      expect(find.text('USD 24.91'), findsOneWidget);
      expect(find.text('USD 1.00'), findsOneWidget);
      expect(find.text('USD 3.00'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('unchecked agreement shows the toast and blocks creation', (
    tester,
  ) async {
    final repository = FakeCheckoutRepository();
    final f = await _open(tester, repository, draft: checkoutDraft());
    await _settle(tester);
    await tester.tap(find.text('Submit Order'));
    await _settle(tester);
    expect(f.toaster.messages, [
      'error: Please read and agree to the purchasing agent terms',
    ]);
    expect(repository.cartSubmissions, isEmpty);
    expect(
      tester.widget<CheckoutFooter>(find.byType(CheckoutFooter)).attention,
      1,
    );
    await _agree(tester);
    expect(
      tester.widget<CheckoutFooter>(find.byType(CheckoutFooter)).attention,
      0,
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'agreement links open their existing reader without toggling consent',
    (tester) async {
      await _open(tester, FakeCheckoutRepository(), draft: checkoutDraft());
      await _settle(tester);
      await _tapAgreementLink(tester, '《Purchasing Agent Disclaimer》');
      await _settle(tester);
      expect(
        tester.widget<AgreementPage>(find.byType(AgreementPage)).slug,
        'purchasing-agent-disclaimer',
      );
      await tester.tap(find.bySemanticsLabel('Back'));
      await _settle(tester);
      await _tapAgreementLink(tester, '《Prohibited Items》');
      await _settle(tester);
      expect(
        tester.widget<AgreementPage>(find.byType(AgreementPage)).slug,
        'prohibited-items',
      );
      await tester.tap(find.bySemanticsLabel('Back'));
      await _settle(tester);
      expect(
        tester.widget<CheckoutFooter>(find.byType(CheckoutFooter)).agreed,
        isFalse,
      );
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'limits notes to 1000 characters and uploads no more than five photos',
    (tester) async {
      final repository = FakeCheckoutRepository();
      var pickCount = 6;
      final draft = checkoutDraft();
      final f = await _open(
        tester,
        repository,
        draft: draft,
        pick: () async => List.filled(pickCount, 'photo.jpg'),
      );
      await _settle(tester);
      await tester.tap(find.text('Product Notes'));
      await _settle(tester);
      expect(find.byType(ProductRemarkSheet), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'a' * 1001);
      await tester.pump();
      expect(find.text('1000/1000'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Add photo'));
      await _settle(tester);
      expect(repository.uploads, isEmpty);
      expect(f.toaster.messages, ['error: Cannot upload more than 5 files.']);

      pickCount = 5;
      await tester.tap(find.bySemanticsLabel('Add photo'));
      await _settle(tester);
      expect(repository.uploads, hasLength(5));
      expect(find.bySemanticsLabel('Add photo'), findsNothing);
      await tester.tap(find.text('Confirm'));
      await _settle(tester);
      expect(draft.remarks.values.single.text, 'a' * 1000);
      expect(draft.remarks.values.single.photoIds, repository.uploads);
      expect(find.text('a' * 1000), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('quote expires back to Cart and reloads the cart', (
    tester,
  ) async {
    final cart = FakeCartRepository([]);
    final draft = checkoutDraft(
      quote: checkoutQuote(
        expiresAt: DateTime.now().add(const Duration(seconds: 4)),
      ),
    );
    await _open(tester, FakeCheckoutRepository(), cart: cart, draft: draft);
    await _settle(tester);
    final initialLoads = cart.loads;
    expect(find.byType(CheckoutPage), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await _settle(tester);
    expect(find.byType(CheckoutPage), findsNothing);
    expect(find.byType(CartPage), findsOneWidget);
    expect(cart.loads, greaterThan(initialLoads));
  });

  testWidgets('one order goes to Payment and refreshes Cart and its badge', (
    tester,
  ) async {
    final repository = FakeCheckoutRepository();
    final cart = FakeCartRepository([]);
    final draft = checkoutDraft();
    var badgeLoads = 0;
    await _open(
      tester,
      repository,
      draft: draft,
      cart: cart,
      cartCountLoader: () async => ++badgeLoads,
    );
    await _settle(tester);
    final initialLoads = cart.loads;
    final initialBadgeLoads = badgeLoads;
    await _agree(tester);
    await tester.tap(find.text('Submit Order'));
    await _settle(tester);
    expect(_paymentId(tester), 'order-1');
    expect(repository.cartSubmissions, [draft.id]);
    expect(find.byType(CheckoutPage), findsNothing);

    await tester.tap(find.bySemanticsLabel('Back'));
    await _settle(tester);
    expect(find.byType(CartPage), findsOneWidget);
    expect(cart.loads, greaterThan(initialLoads));
    expect(badgeLoads, greaterThan(initialBadgeLoads));
  });

  testWidgets('several orders open the pending payment list', (tester) async {
    final repository = FakeCheckoutRepository()
      ..cartSubmit = () async => ['order-1', 'order-2'];
    final f = await _open(tester, repository, draft: checkoutDraft());
    final http = FakeHttpClientAdapter()
      ..enqueue(ordersPage([]))
      ..enqueue(ordersPage([]));
    f.container.read(dioProvider).httpClientAdapter = http;
    await _settle(tester);
    await _agree(tester);
    await tester.tap(find.text('Submit Order'));
    await _settle(tester);
    expect(find.byType(PurchaseOrdersPage), findsOneWidget);
    expect(find.byType(PurchasePaymentPage), findsNothing);
    expect(find.byType(CheckoutPage), findsNothing);
    expect(
      http.requests.map((r) => r.queryParameters['status']),
      contains('awaiting_payment'),
    );
    expect(f.toaster.messages, isEmpty);
  });

  testWidgets('cart tries recovery before retrying with the original id', (
    tester,
  ) async {
    final repository = FakeCheckoutRepository()
      ..cartSubmit = () async => throw const TimeoutFailure();
    final draft = checkoutDraft();
    draft.remarks[draft.quote.shops.single.lines.single] = (
      text: 'Check the stitching',
      photoIds: [photoId(1)],
    );
    final f = await _open(tester, repository, draft: draft);
    await _settle(tester);
    await _agree(tester);
    await tester.tap(find.text('Submit Order'));
    await _settle(tester);
    expect(repository.recoveries, [draft.id]);
    expect(f.toaster.messages.single, contains('timed out'));
    await tester.tap(find.text('Product Notes'));
    await _settle(tester);
    expect(tester.widget<TextField>(find.byType(TextField)).readOnly, isTrue);
    await tester.tap(find.text('Cancel'));
    await _settle(tester);
    repository.cartSubmit = null;
    await tester.tap(find.text('Submit Order'));
    await _settle(tester);
    expect(repository.cartSubmissions, [draft.id, draft.id]);
    expect(
      repository.cartRemarks.last.single.toJson(),
      repository.cartRemarks.first.single.toJson(),
    );
    expect(_paymentId(tester), 'order-1');
  });

  testWidgets(
    'Buy Now order uses remark items and retries with identical options',
    (tester) async {
      final repository = FakeCheckoutRepository()
        ..productSubmit = () async => throw const TimeoutFailure();
      final draft = checkoutDraft(grouped: false);
      final line = draft.quote.shops.single.lines.single;
      draft.remarks[line] = (
        text: ' Please check the stitching ',
        photoIds: [photoId(1)],
      );
      await _open(tester, repository, draft: draft);
      await _settle(tester);
      await _agree(tester);
      await tester.tap(find.text('Submit Order'));
      await _settle(tester);
      expect(repository.recoveries, [draft.id]);
      final first = repository.productSubmissions.single;
      expect(first.items.single.toJson(), {
        'productId': 'product-1',
        'skuId': 'sku-1',
        'remark': 'Please check the stitching',
        'attachmentUploadIds': [photoId(1)],
      });
      repository.productSubmit = null;
      await tester.tap(find.text('Submit Order'));
      await _settle(tester);
      expect(repository.productSubmissions, hasLength(2));
      expect(repository.productSubmissions.last.id, first.id);
      expect(repository.productSubmissions.last.items, first.items);
      expect(repository.cartSubmissions, isEmpty);
      expect(_paymentId(tester), 'product-order');
    },
  );

  testWidgets('Buy Now recovers a committed order without a second create', (
    tester,
  ) async {
    final repository = FakeCheckoutRepository();
    repository.productSubmit = () async => throw const NetworkFailure();
    repository.recovery = () async => ['recovered-order'];
    await _open(tester, repository, draft: checkoutDraft(grouped: false));
    await _settle(tester);
    await _agree(tester);
    await tester.tap(find.text('Submit Order'));
    await _settle(tester);
    expect(repository.productSubmissions, hasLength(1));
    expect(repository.recoveries, [repository.productSubmissions.single.id]);
    expect(_paymentId(tester), 'recovered-order');
  });

  testWidgets(
    'grouped checkout rejects more than 20 photos in one standard order',
    (tester) async {
      final repository = FakeCheckoutRepository();
      final lines = [for (var i = 0; i < 5; i++) checkoutLine(i, 'cart-$i')];
      final draft = checkoutDraft(quote: checkoutQuote(lines: lines));
      for (final line in lines) {
        draft.remarks[line] = (
          text: '',
          photoIds: [for (var i = 0; i < 5; i++) photoId(i)],
        );
      }
      final f = await _open(tester, repository, draft: draft);
      await _settle(tester);
      await _agree(tester);
      await tester.tap(find.text('Submit Order'));
      await _settle(tester);
      expect(f.toaster.messages, [
        'error: You can attach up to 20 images in one order',
      ]);
      expect(repository.cartSubmissions, isEmpty);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Buy Now rejects a draft with more than 20 photos', (
    tester,
  ) async {
    final repository = FakeCheckoutRepository();
    final lines = [for (var i = 0; i < 5; i++) checkoutLine(i)];
    final draft = checkoutDraft(
      grouped: false,
      quote: checkoutQuote(lines: lines),
    );
    for (final line in lines) {
      draft.remarks[line] = (
        text: '',
        photoIds: [for (var i = 0; i < 5; i++) photoId(i)],
      );
    }
    final f = await _open(tester, repository, draft: draft);
    await _settle(tester);
    await _agree(tester);
    await tester.tap(find.text('Submit Order'));
    await _settle(tester);
    expect(f.toaster.messages, [
      'error: You can attach up to 20 images in one order',
    ]);
    expect(repository.productSubmissions, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });
}
