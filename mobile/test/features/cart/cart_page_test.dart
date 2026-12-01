import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/router.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/features/auth/login_page.dart';
import 'package:jiyun_app_client/features/cart/widgets/cart_footer.dart';
import 'package:jiyun_app_client/features/cart/widgets/cart_shop_card.dart';
import 'package:jiyun_app_client/shared/widgets/app_tab_bar.dart';
import 'package:jiyun_app_client/shared/widgets/empty_state.dart';
import 'package:jiyun_app_client/shared/widgets/error_state.dart';
import 'package:jiyun_app_client/shared/widgets/platform_logo.dart';
import 'package:jiyun_app_client/shared/widgets/primary_button.dart';
import 'package:mocktail/mocktail.dart';

import '../home/home_test_support.dart';
import 'cart_test_support.dart';

Future<HomeFixture> _open(
  WidgetTester tester,
  FakeCartRepository repository, {
  String? token = 'tok',
  Future<int> Function()? cartCountLoader,
}) async {
  final f = HomeFixture(
    token: token,
    cartCountLoader: cartCountLoader,
    extraOverrides: cartOverrides(repository),
  );
  startAtHome(tester);
  await tester.pumpWidget(await f.app());
  await tester.pumpAndSettle();
  await tester.tap(find.text('Cart'));
  await _settle(tester);
  return f;
}

/// Skeletons (also the image placeholders) animate forever, so
/// `pumpAndSettle` would time out.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

FakeCartRepository _repo() => FakeCartRepository([
  standardGroup([
    standardEntry('a', title: 'Running sneakers'),
    standardEntry('b', title: 'Wireless headphones', quantity: 2),
  ]),
  manualGroup([manualEntry('m1')]),
]);

Finder get _lineChecks => find.descendant(
  of: find.byType(CartShopCard),
  matching: find.byType(CartCheck),
);

void main() {
  homeTestSetUp();

  testWidgets('restoring the session leaves no space for a footer', (
    tester,
  ) async {
    final token = Completer<String?>();
    final repo = FakeCartRepository([]);
    final f = HomeFixture(extraOverrides: cartOverrides(repo));
    when(f.store.read).thenAnswer((_) => token.future);
    usePhoneSurface(tester);
    tester.view.padding = const FakeViewPadding(bottom: 34);
    tester.platformDispatcher.defaultRouteNameTestValue = '/cart';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await tester.pumpWidget(await f.app());
    await _settle(tester);

    final tabBar = find.byType(AppTabBar);
    final tabBarTop = tester.getTopLeft(tabBar).dy;
    final loadingBody = find.ancestor(
      of: find.byType(CartListSkeleton),
      matching: find.byType(SingleChildScrollView),
    );
    expect(find.byType(CartFooter), findsNothing);
    expect(tester.getBottomLeft(loadingBody).dy, tabBarTop);

    token.complete('tok');
    await _settle(tester);
    final emptyBody = find.byType(CustomScrollView);
    expect(find.byType(EmptyState), findsOneWidget);
    expect(tester.getTopLeft(tabBar).dy, tabBarTop);
    expect(tester.getBottomLeft(emptyBody).dy, tabBarTop);
  });

  testWidgets('first load shows the skeleton, then the shops', (tester) async {
    final repo = _repo()..gate = Completer<void>();
    await _open(tester, repo);
    expect(find.byType(CartListSkeleton), findsOneWidget);
    expect(find.byType(CartFooter), findsNothing);
    expect(find.textContaining('Checkout'), findsNothing);
    expect(find.text('Running sneakers'), findsNothing);

    repo.gate!.complete();
    await _settle(tester);
    expect(find.byType(CartListSkeleton), findsNothing);
    expect(find.byType(CartFooter), findsOneWidget);
    expect(find.text('Fleet Runner Store'), findsOneWidget);
    expect(find.text('Unknown Shop'), findsOneWidget);
    expect(find.text('Running sneakers'), findsOneWidget);
    expect(find.text('Wireless headphones'), findsOneWidget);
    expect(find.text('Speaker 0'), findsOneWidget);
    // Options joined as the website does; "-" never shows for these.
    expect(find.text('EU 42,White'), findsNWidgets(2));
    expect(find.text('Black'), findsOneWidget);
    // Header count: the three buyable lines.
    expect(find.text('(3)'), findsOneWidget);
    expect(
      find.text('Domestic shipping and service fee are shown at checkout.'),
      findsOneWidget,
    );
    // Nothing is selected by default.
    expect(find.text('Checkout (0)'), findsOneWidget);
    expect(find.text('Subtotal'), findsOneWidget);
  });

  testWidgets('shop logo: marketplace logo, store icon otherwise', (
    tester,
  ) async {
    await _open(tester, _repo());
    final logos = tester
        .widgetList<PlatformLogo>(find.byType(PlatformLogo))
        .map((logo) => logo.platform);
    expect(logos, ['taobao', 'jd']);
    // The taobao logo is the shared asset; JD gets no image asset.
    final taobao = find.descendant(
      of: find.byType(PlatformLogo).first,
      matching: find.byType(Image),
    );
    expect(taobao, findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(PlatformLogo).last,
        matching: find.byType(Image),
      ),
      findsNothing,
    );
  });

  testWidgets('empty cart: illustration and START SHOPPING goes Home', (
    tester,
  ) async {
    final f = await _open(tester, FakeCartRepository([]));
    expect(find.text('Your cart is empty!'), findsOneWidget);
    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.byType(CartFooter), findsNothing);
    expect(find.text('(0)'), findsOneWidget);
    expect(find.text('Edit'), findsNothing);

    await tester.tap(find.text('START SHOPPING'));
    await _settle(tester);
    expect(f.container.read(routerProvider).state.uri.path, '/');
  });

  testWidgets('a failed load shows the error with a retry', (tester) async {
    final repo = _repo()..loadError = const NetworkFailure();
    await _open(tester, repo);
    expect(find.byType(ErrorState), findsOneWidget);
    expect(find.byType(CartFooter), findsNothing);

    repo.loadError = null;
    await tester.tap(find.text('Try again'));
    await _settle(tester);
    expect(find.text('Running sneakers'), findsOneWidget);
    expect(repo.loads, 2);
  });

  testWidgets('signed out: Login button, and the cart loads after sign-in', (
    tester,
  ) async {
    final repo = _repo();
    await _open(tester, repo, token: null);
    expect(find.text('Your cart is empty!'), findsOneWidget);
    expect(repo.loads, 0);
    await tester.tap(find.text('Login'));
    await _settle(tester);
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('selecting lines updates the subtotal and Checkout (n)', (
    tester,
  ) async {
    await _open(tester, _repo());
    // a: 1 x 24.90 CNY, b: 2 x 24.90 CNY. Display currency USD (0.14).
    await tester.tap(_lineChecks.at(0));
    await tester.pump();
    expect(find.text('Checkout (1)'), findsOneWidget);
    expect(find.text(r'$3.49'), findsWidgets);

    await tester.tap(_lineChecks.at(1));
    await tester.pump();
    expect(find.text('Checkout (3)'), findsOneWidget);
    expect(find.text(r'$10.46'), findsOneWidget);

    // Selecting all, then none.
    await tester.tap(find.byType(CartCheck).last);
    await tester.pump();
    expect(find.text('Checkout (5)'), findsOneWidget);
    await tester.tap(find.byType(CartCheck).last);
    await tester.pump();
    expect(find.text('Checkout (0)'), findsOneWidget);
  });

  testWidgets('Checkout is disabled until a line is selected', (tester) async {
    final f = await _open(tester, _repo());
    await tester.tap(find.text('Checkout (0)'));
    await tester.pump();
    expect(f.toaster.messages, isEmpty);
  });

  testWidgets('a line without a price shows a dash and makes the total "—"', (
    tester,
  ) async {
    final repo = FakeCartRepository([
      standardGroup([standardEntry('a', unitPriceCents: null)]),
    ]);
    await _open(tester, repo);
    expect(find.text('—'), findsOneWidget);
    await tester.tap(_lineChecks.first);
    await tester.pump();
    expect(find.text('—'), findsNWidgets(2));
  });

  testWidgets('an unavailable line cannot be selected or changed', (
    tester,
  ) async {
    final repo = FakeCartRepository([
      standardGroup([standardEntry('a', stock: 0), standardEntry('b')]),
    ]);
    final f = await _open(tester, repo);
    // Header counts only the buyable line.
    expect(find.text('(1)'), findsOneWidget);
    await tester.tap(_lineChecks.at(0));
    await tester.tap(find.byKey(const ValueKey('cart-plus-a')));
    await tester.pump();
    expect(repo.calls, isEmpty);
    expect(f.toaster.messages, isEmpty);
    expect(find.text('Checkout (0)'), findsOneWidget);
    // "All" selects only what can be bought.
    await tester.tap(find.byType(CartCheck).last);
    await tester.pump();
    expect(find.text('Checkout (1)'), findsOneWidget);
  });

  group('quantity', () {
    testWidgets('+ and - change by one and refresh the cart badge', (
      tester,
    ) async {
      var counts = 0;
      final repo = _repo();
      await _open(tester, repo, cartCountLoader: () async => ++counts);
      final before = counts;
      await tester.tap(find.byKey(const ValueKey('cart-plus-a')));
      await _settle(tester);
      expect(repo.calls, ['patch a q=2 v=1']);
      expect(find.byKey(const ValueKey('cart-qty-a')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('cart-qty-a')),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
      expect(counts, greaterThan(before));

      // The next write carries the new version.
      await tester.tap(find.byKey(const ValueKey('cart-minus-a')));
      await _settle(tester);
      expect(repo.calls.last, 'patch a q=1 v=2');
      // "-" is disabled at 1.
      await tester.tap(find.byKey(const ValueKey('cart-minus-a')));
      await _settle(tester);
      expect(repo.calls, hasLength(2));
    });

    testWidgets('the quantity is capped by stock and by 999', (tester) async {
      final repo = FakeCartRepository([
        standardGroup([
          standardEntry('a', quantity: 3, stock: 3),
          standardEntry('b', quantity: 999, stock: null),
        ]),
      ]);
      await _open(tester, repo);
      await tester.tap(find.byKey(const ValueKey('cart-plus-a')));
      await tester.tap(find.byKey(const ValueKey('cart-plus-b')));
      await _settle(tester);
      expect(repo.calls, isEmpty);
    });

    testWidgets('a manual line updates through the manual endpoint', (
      tester,
    ) async {
      final repo = _repo();
      await _open(tester, repo);
      await tester.tap(find.byKey(const ValueKey('cart-plus-m1')));
      await _settle(tester);
      expect(repo.calls, ['put m1 q=3 v=3']);
    });

    testWidgets('a failure shows the server message; 409 reloads the cart', (
      tester,
    ) async {
      final repo = _repo()
        ..writeError = const ServerFailure(
          statusCode: 409,
          code: 'CONFLICT',
          serverMessage: 'Cart changed',
        );
      final f = await _open(tester, repo);
      await tester.tap(find.byKey(const ValueKey('cart-plus-a')));
      await _settle(tester);
      expect(f.toaster.messages, ['error: Cart changed']);
      expect(repo.loads, 2);
      // The old quantity is back.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('cart-qty-a')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
    });

    group('dialog', () {
      Future<void> openDialog(WidgetTester tester) async {
        await tester.tap(find.byKey(const ValueKey('cart-qty-a')));
        await _settle(tester);
      }

      PrimaryButton confirm(WidgetTester tester) => tester
          .widget<PrimaryButton>(find.widgetWithText(PrimaryButton, 'Confirm'));

      testWidgets('invalid input disables Confirm and shows the hint', (
        tester,
      ) async {
        await _open(tester, _repo());
        await openDialog(tester);
        expect(find.text('Quantity'), findsWidgets);
        expect(find.text('Enter a number from 1 to 10'), findsNothing);
        expect(confirm(tester).onPressed, isNotNull);

        await tester.enterText(find.byType(TextField), '0');
        await tester.pump();
        expect(confirm(tester).onPressed, isNull);
        expect(find.text('Enter a number from 1 to 10'), findsOneWidget);

        await tester.enterText(find.byType(TextField), '');
        await tester.pump();
        expect(confirm(tester).onPressed, isNull);

        // The limit is the line's stock (10 here; at most 999 like the
        // website): above it Confirm is disabled, and only two digits fit.
        await tester.enterText(find.byType(TextField), '11');
        await tester.pump();
        expect(confirm(tester).onPressed, isNull);
        expect(find.text('Enter a number from 1 to 10'), findsOneWidget);
        await tester.enterText(find.byType(TextField), '');
        await tester.enterText(find.byType(TextField), '100');
        await tester.pump();
        expect(find.text('10'), findsOneWidget);
        expect(confirm(tester).onPressed, isNotNull);
        expect(find.text('Enter a number from 1 to 10'), findsNothing);
      });

      testWidgets('Confirm sends the typed quantity', (tester) async {
        final repo = _repo();
        await _open(tester, repo);
        await openDialog(tester);
        await tester.enterText(find.byType(TextField), '7');
        await tester.pump();
        await tester.tap(find.text('Confirm'));
        await _settle(tester);
        expect(repo.calls, ['patch a q=7 v=1']);
        expect(find.byType(TextField), findsNothing);
      });

      testWidgets('Cancel sends nothing', (tester) async {
        final repo = _repo();
        await _open(tester, repo);
        await openDialog(tester);
        await tester.tap(find.text('Cancel'));
        await _settle(tester);
        expect(repo.calls, isEmpty);
        expect(find.byType(TextField), findsNothing);
      });
    });
  });

  group('edit mode', () {
    testWidgets('Edit hides the subtotal and Done brings it back', (
      tester,
    ) async {
      await _open(tester, _repo());
      final footer = find.byType(CartFooter);
      final height = tester.getSize(footer).height;
      final subtotal = find.descendant(
        of: footer,
        matching: find.text(r'$0.00'),
      );
      expect(find.text('Subtotal'), findsOneWidget);
      expect(subtotal, findsOneWidget);

      await tester.tap(find.text('Edit'));
      await tester.pump();
      expect(find.text('Done'), findsOneWidget);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Delete selected(0)'), findsOneWidget);
      expect(find.textContaining('Checkout'), findsNothing);
      expect(find.text('Subtotal'), findsNothing);
      expect(subtotal, findsNothing);
      expect(tester.getSize(footer).height, height);

      await tester.tap(find.text('Done'));
      await tester.pump();
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Checkout (0)'), findsOneWidget);
      expect(find.text('Subtotal'), findsOneWidget);
      expect(subtotal, findsOneWidget);
      expect(tester.getSize(footer).height, height);
    });

    testWidgets('Delete selected asks first, then deletes and leaves edit', (
      tester,
    ) async {
      var counts = 0;
      final repo = _repo();
      final f = await _open(
        tester,
        repo,
        cartCountLoader: () async => ++counts,
      );
      await tester.tap(find.text('Edit'));
      await tester.pump();

      // Nothing selected: disabled like the website, no dialog.
      await tester.tap(find.text('Delete selected(0)'));
      await tester.pump();
      expect(f.toaster.messages, isEmpty);
      expect(
        find.text('Are you sure you want to remove the items selected?'),
        findsNothing,
      );

      await tester.tap(_lineChecks.at(0));
      await tester.pump();
      await tester.tap(find.text('Delete selected(1)'));
      await _settle(tester);
      expect(
        find.text('Are you sure you want to remove the items selected?'),
        findsOneWidget,
      );

      // Cancel keeps everything.
      await tester.tap(find.text('Cancel'));
      await _settle(tester);
      expect(repo.calls, isEmpty);
      expect(find.text('Running sneakers'), findsOneWidget);

      final before = counts;
      await tester.tap(find.text('Delete selected(1)'));
      await _settle(tester);
      await tester.tap(find.widgetWithText(PrimaryButton, 'Delete'));
      await _settle(tester);
      expect(repo.calls, ['delete a']);
      expect(find.text('Running sneakers'), findsNothing);
      expect(find.text('Wireless headphones'), findsOneWidget);
      expect(find.text('Edit'), findsOneWidget);
      expect(counts, greaterThan(before));
    });

    testWidgets('a failed delete keeps edit mode and the line', (tester) async {
      final repo = _repo()
        ..writeError = const ServerFailure(
          statusCode: 500,
          code: 'X',
          serverMessage: 'Nope',
        );
      final f = await _open(tester, repo);
      await tester.tap(find.text('Edit'));
      await tester.tap(_lineChecks.at(0));
      await tester.pump();
      await tester.tap(find.text('Delete selected(1)'));
      await _settle(tester);
      await tester.tap(find.widgetWithText(PrimaryButton, 'Delete'));
      await _settle(tester);
      expect(f.toaster.messages, ['error: $serviceUnavailableKey']);
      expect(find.text('Running sneakers'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
    });

    testWidgets('deleting every shop leaves the empty cart', (tester) async {
      final repo = FakeCartRepository([
        standardGroup([standardEntry('a')]),
      ]);
      await _open(tester, repo);
      await tester.tap(find.text('Edit'));
      await tester.tap(find.byType(CartCheck).last);
      await tester.pump();
      await tester.tap(find.text('Delete selected(1)'));
      await _settle(tester);
      await tester.tap(find.widgetWithText(PrimaryButton, 'Delete'));
      await _settle(tester);
      expect(find.text('Your cart is empty!'), findsOneWidget);
    });
  });
}
