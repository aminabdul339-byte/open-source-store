import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:go_router/go_router.dart';
import 'package:jiyun_app_client/app/router.dart';
import 'package:jiyun_app_client/core/ui/external_actions.dart';
import 'package:jiyun_app_client/features/auth/data/security_config.dart';
import 'package:jiyun_app_client/features/auth/login_page.dart';
import 'package:jiyun_app_client/features/cart/cart_page.dart';
import 'package:jiyun_app_client/features/help_center/data/help_content.dart';
import 'package:jiyun_app_client/features/help_center/help_center_page.dart';
import 'package:jiyun_app_client/features/search/search_page.dart';

import '../home/home_test_support.dart';

Future<void> _reveal(WidgetTester tester, String text) async {
  await tester.scrollUntilVisible(
    find.text(text).hitTestable(),
    160,
    scrollable: find.byWidgetPredicate(
      (widget) =>
          widget is Scrollable &&
          axisDirectionToAxis(widget.axisDirection) == Axis.vertical,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapHtmlLink(WidgetTester tester, String text) {
  final link = find.text(text, findRichText: true);
  return tester.tapAt(tester.getTopLeft(link) + const Offset(12, 14));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  homeTestSetUp();

  late HelpContent bundledContent;
  setUpAll(() async => bundledContent = await HelpContent.load(rootBundle));

  Future<HomeFixture> open(
    WidgetTester tester,
    GoRouteData route, {
    List<Override> overrides = const [],
    HelpContent? content,
  }) async {
    usePhoneSurface(tester);
    tester.platformDispatcher.defaultRouteNameTestValue = route.location;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    final fixture = HomeFixture(
      extraOverrides: [
        securityConfigProvider.overrideWith(
          (_) async => const SecurityConfig(),
        ),
        helpContentProvider.overrideWith(
          (_) async => content ?? bundledContent,
        ),
        ...overrides,
      ],
    );
    await tester.pumpWidget(await fixture.app());
    await tester.pumpAndSettle();
    return fixture;
  }

  testWidgets('guest opens a curated question from the home page', (
    tester,
  ) async {
    await open(tester, const HelpCenterRoute());

    expect(find.byType(LoginPage), findsNothing);
    expect(find.text('Browse by topic'), findsOneWidget);
    expect(find.text('Getting started'), findsOneWidget);
    await _reveal(tester, 'Popular questions');
    expect(find.text('Returns & refunds'), findsOneWidget);
    expect(
      find.text('How to Contact Customer Service and Get Help Faster?'),
      findsNothing,
    );

    await _reveal(tester, 'What Fees Do I Need to Pay?');
    await tester.tap(find.text('What Fees Do I Need to Pay?'));
    await tester.pumpAndSettle();

    expect(find.text('💰 What Fees Do I Need to Pay?'), findsOneWidget);
    expect(find.byType(HtmlWidget), findsOneWidget);
    expect(find.text('🌟 Simple overview', findRichText: true), findsOneWidget);
  });

  testWidgets(
    'topic opens a category result and restores the same filter by URL',
    (tester) async {
      final fixture = await open(tester, const HelpCenterRoute());
      await _reveal(tester, 'Forwarding & shipping');
      await tester.tap(find.text('Forwarding & shipping'));
      await tester.pumpAndSettle();

      expect(find.text('Forwarding & shipping'), findsWidgets);
      expect(find.text('2 articles'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(
        find.text('How Is International Shipping Fee Calculated?'),
        findsOneWidget,
      );
      final router = fixture.container.read(routerProvider);
      router.go('/help-center/search?category_id=1142');
      await tester.pumpAndSettle();
      expect(find.text('1 article'), findsOneWidget);
      expect(
        find.text(
          'Returns, Refunds and After-Sales: What Should I Do If Something Goes Wrong?',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'keyword search, highlighting, clear, no matches, and browse topics',
    (tester) async {
      await open(tester, const HelpCenterRoute());

      await tester.enterText(find.byType(TextField), '  FeE  ');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('2 results for “FeE”'), findsOneWidget);
      expect(find.text('What Fees Do I Need to Pay?'), findsOneWidget);
      expect(
        find.text('How Is International Shipping Fee Calculated?'),
        findsOneWidget,
      );
      final title = tester.widget<Text>(
        find.text('What Fees Do I Need to Pay?'),
      );
      final highlight = (title.textSpan! as TextSpan).children![1] as TextSpan;
      expect(highlight.text, 'Fee');
      expect(highlight.style?.color, const Color(0xFFCF0C02));

      await tester.tap(find.bySemanticsLabel('Clear search'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '',
      );
      expect(find.text('2 results for “FeE”'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Service fee');
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(find.text('No articles found'), findsOneWidget);
      await tester.tap(find.text('Browse topics'));
      await tester.pumpAndSettle();
      expect(find.byType(HelpCenterPage), findsOneWidget);
    },
  );

  testWidgets('unknown slug displays a not-found state', (tester) async {
    await open(tester, const HelpArticleRoute(slug: 'unknown'));

    expect(find.text('Article not found'), findsOneWidget);
    expect(find.byType(HtmlWidget), findsNothing);
  });

  testWidgets('home shows no quick actions', (tester) async {
    await open(tester, const HelpCenterRoute());

    expect(find.text('Track my order'), findsNothing);
    expect(find.text('Request a refund'), findsNothing);
    expect(find.text('Change delivery address'), findsNothing);
  });

  testWidgets('support email uses the external handler; chat has no link yet', (
    tester,
  ) async {
    final opened = <Uri>[];
    final fixture = await open(
      tester,
      const HelpCenterRoute(),
      overrides: [
        externalUrlOpenerProvider.overrideWithValue((uri) async {
          opened.add(uri);
          return true;
        }),
      ],
    );
    await _reveal(tester, 'Email support');

    await tester.tap(find.text('Email support'));
    await tester.tap(find.text('Live chat'));
    expect(opened, [Uri.parse('mailto:support@example.com')]);
    // No chat link configured yet: the button does nothing.
    expect(fixture.toaster.messages, isEmpty);
  });

  testWidgets('article HTML links open native routes or the in-app browser', (
    tester,
  ) async {
    final fixture = await open(
      tester,
      const HelpArticleRoute(slug: 'fixture'),
      content: HelpContent(
        categories: const [],
        articles: const [
          HelpArticle(
            id: 1,
            slug: 'fixture',
            title: 'Fixture article',
            categoryId: 1,
            curated: false,
            html:
                '<p><a href="/search">Find products</a></p>'
                '<p><a href="/cart">Open cart</a></p>'
                '<p><a href="/member-center/wallet">Check wallet</a></p>'
                '<p><a href="https://example.org/guide">External guide</a></p>',
          ),
        ],
      ),
    );
    final router = fixture.container.read(routerProvider);

    await _tapHtmlLink(tester, 'External guide');
    expect(fixture.opened, [Uri.parse('https://example.org/guide')]);
    await _tapHtmlLink(tester, 'Find products');
    await tester.pumpAndSettle();
    expect(find.byType(SearchPage), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    await _tapHtmlLink(tester, 'Open cart');
    await tester.pumpAndSettle();
    expect(find.byType(CartPage), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    await _tapHtmlLink(tester, 'Check wallet');
    await tester.pumpAndSettle();
    expect(
      tester.widget<LoginPage>(find.byType(LoginPage)).from,
      const WalletTransactionsRoute().location,
    );
  });

  testWidgets('purchase order links open the list and the order', (
    tester,
  ) async {
    final fixture = await open(
      tester,
      const HelpArticleRoute(slug: 'fixture'),
      content: HelpContent(
        categories: const [],
        articles: const [
          HelpArticle(
            id: 1,
            slug: 'fixture',
            title: 'Fixture article',
            categoryId: 1,
            curated: false,
            html:
                '<p><a href="/member-center/purchase-orders">All orders</a></p>'
                '<p><a href="/member-center/purchase-orders/order-9">One order</a></p>'
                '<p><a href="/member-center/shipments">My parcels</a></p>',
          ),
        ],
      ),
    );
    final router = fixture.container.read(routerProvider);

    await _tapHtmlLink(tester, 'All orders');
    await tester.pumpAndSettle();
    // A guest signs in first and returns to the list.
    expect(
      tester.widget<LoginPage>(find.byType(LoginPage)).from,
      const PurchaseOrdersRoute().location,
    );
    router.pop();
    await tester.pumpAndSettle();

    await _tapHtmlLink(tester, 'One order');
    await tester.pumpAndSettle();
    expect(
      tester.widget<LoginPage>(find.byType(LoginPage)).from,
      const PurchaseOrderDetailRoute(id: 'order-9').location,
    );
    router.pop();
    await tester.pumpAndSettle();

    // The shipments list is the Parcel tabs of Forwarding, on ALL.
    await _tapHtmlLink(tester, 'My parcels');
    await tester.pumpAndSettle();
    expect(
      tester.widget<LoginPage>(find.byType(LoginPage)).from,
      const ForwardingRoute(tab: 'all').location,
    );
    expect(fixture.toaster.messages, isEmpty);
  });

  testWidgets('warehouse and shipments links open Forwarding', (tester) async {
    final fixture = await open(
      tester,
      const HelpArticleRoute(slug: 'fixture'),
      content: HelpContent(
        categories: const [],
        articles: const [
          HelpArticle(
            id: 1,
            slug: 'fixture',
            title: 'Fixture article',
            categoryId: 1,
            curated: false,
            html:
                '<p><a href="/member-center/warehouse">Warehouse link</a></p>'
                '<p><a href="/member-center/warehouse/pk-7">Parcel link</a></p>'
                '<p><a href="/member-center/shipments?status=3">Pending link</a></p>'
                '<p><a href="/member-center/shipments?status=9">Odd status</a></p>'
                '<p><a href="/member-center/shipments/s-1">One shipment</a></p>'
                '<p><a href="/member-center/shipments/new">Combine link</a></p>'
                '<p><a href="/member-center/shipments/checkout/c-1">Pay link</a></p>'
                '<p><a href="/member-center/profile">Account link</a></p>'
                '<p><a href="/member-center/profile?tab=1">Address link</a></p>',
          ),
        ],
      ),
    );
    final router = fixture.container.read(routerProvider);

    final expected = {
      'Warehouse link': const ForwardingRoute(tab: 'warehouse').location,
      'Parcel link': const WarehouseParcelRoute(id: 'pk-7').location,
      'Pending link': const ForwardingRoute(tab: '3').location,
      'Odd status': const ForwardingRoute(tab: 'all').location,
      'One shipment': const ShipmentDetailRoute(id: 's-1').location,
      'Combine link': const NewShipmentRoute().location,
      'Pay link': const ShipmentCheckoutRoute(id: 'c-1').location,
      'Account link': const AccountRoute().location,
      'Address link': const AddressesRoute().location,
    };
    for (final MapEntry(key: label, value: location) in expected.entries) {
      await _tapHtmlLink(tester, label);
      await tester.pumpAndSettle();
      // A guest signs in first and returns to the page.
      expect(
        tester.widget<LoginPage>(find.byType(LoginPage)).from,
        location,
        reason: label,
      );
      router.pop();
      await tester.pumpAndSettle();
    }
    expect(fixture.toaster.messages, isEmpty);
  });
}
